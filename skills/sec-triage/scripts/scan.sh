#!/usr/bin/env bash
# sec-triage scanner wrapper.
#
# Runs the cheap, deterministic scanners for ONE area over ONE scope and
# writes a compact, normalized findings file so the model reads a few KB of
# findings instead of raw scanner output or the whole repo.
#
# Usage: scan.sh <area> <path> [more paths...]
#   area: auth | input | uploads | deps | secrets
#
# Env:
#   SEC_TRIAGE_OUT     output dir (default: $TMPDIR/sec-triage/<timestamp>)
#   SEMGREP_CONFIG     space-separated semgrep configs, overrides the area default
#
# Never installs anything. A missing scanner is reported and skipped.
# Secret values are never written to the normalized output.

set -uo pipefail

usage() { sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

[ $# -ge 2 ] || usage
AREA="$1"; shift
case "$AREA" in auth|input|uploads|deps|secrets) ;; *) echo "unknown area: $AREA" >&2; usage ;; esac

PATHS=()
for p in "$@"; do
  [ -e "$p" ] || { echo "path not found: $p" >&2; exit 2; }
  PATHS+=("$p")
done

command -v jq >/dev/null || { echo "jq is required (brew install jq)" >&2; exit 2; }

OUT="${SEC_TRIAGE_OUT:-${TMPDIR:-/tmp}/sec-triage/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$OUT/raw"
FINDINGS="$OUT/findings.jsonl"
: > "$FINDINGS"
RAN=(); SKIPPED=(); FAILED=()

have() { command -v "$1" >/dev/null 2>&1; }

# Walk up from a path to the nearest directory containing one of the given files.
nearest_with() {
  local dir="$1"; shift
  [ -d "$dir" ] || dir="$(dirname "$dir")"
  dir="$(cd "$dir" && pwd)"
  while [ "$dir" != "/" ]; do
    for f in "$@"; do [ -e "$dir/$f" ] && { echo "$dir"; return 0; }; done
    dir="$(dirname "$dir")"
  done
  return 1
}

run_semgrep() {
  if ! have semgrep; then SKIPPED+=("semgrep (not installed: brew install semgrep)"); return; fi
  local configs cfg_args=()
  if [ -n "${SEMGREP_CONFIG:-}" ]; then configs="$SEMGREP_CONFIG"
  else
    case "$AREA" in
      auth)    configs="p/default p/jwt" ;;
      input)   configs="p/default p/owasp-top-ten p/xss p/sql-injection p/command-injection" ;;
      uploads) configs="p/default p/owasp-top-ten" ;;
    esac
  fi
  for c in $configs; do cfg_args+=(--config "$c"); done
  # --metrics=off: rules are downloaded, nothing about the code is sent out.
  if semgrep scan "${cfg_args[@]}" --metrics=off --quiet --json \
       --output "$OUT/raw/semgrep.json" "${PATHS[@]}" 2> "$OUT/raw/semgrep.stderr"; then
    jq -c '.results[]? | {
        tool: "semgrep",
        rule: .check_id,
        severity: (.extra.severity // "UNKNOWN"),
        confidence: (.extra.metadata.confidence // null),
        cwe: (.extra.metadata.cwe // null),
        file: .path,
        line: .start.line,
        end_line: .end.line,
        message: (.extra.message // "" | gsub("\\s+"; " ") | .[0:300])
      }' "$OUT/raw/semgrep.json" >> "$FINDINGS"
    RAN+=("semgrep [$configs]")
  else
    FAILED+=("semgrep: $(tail -n 3 "$OUT/raw/semgrep.stderr" | tr '\n' ' ')")
  fi
}

run_gitleaks() {
  if ! have gitleaks; then SKIPPED+=("gitleaks (not installed: brew install gitleaks)"); return; fi
  local i=0 ok=1
  for p in "${PATHS[@]}"; do
    i=$((i+1))
    local report="$OUT/raw/gitleaks-$i.json"
    # Exit code 1 means "leaks found", which is a successful scan.
    if gitleaks dir "$p" --redact --no-banner --exit-code 0 \
         --report-format json --report-path "$report" 2> "$OUT/raw/gitleaks.stderr" \
       || gitleaks detect --no-git --source "$p" --redact --no-banner --exit-code 0 \
            --report-format json --report-path "$report" 2>> "$OUT/raw/gitleaks.stderr"; then
      # Deliberately drop .Secret and .Match: the value must not reach the model.
      jq -c '.[]? | {
          tool: "gitleaks",
          rule: .RuleID,
          severity: "HIGH",
          file: .File,
          line: .StartLine,
          message: (.Description // "possible secret")
        }' "$report" >> "$FINDINGS"
    else ok=0; fi
  done
  if [ $ok -eq 1 ]; then RAN+=("gitleaks"); else
    FAILED+=("gitleaks: $(tail -n 3 "$OUT/raw/gitleaks.stderr" | tr '\n' ' ')"); fi
}

run_npm_audit() {
  local root="$1"
  if ! have npm; then SKIPPED+=("npm audit (npm not installed)"); return; fi
  # npm audit exits non-zero when vulnerabilities exist; judge by the JSON instead.
  (cd "$root" && npm audit --json > "$OUT/raw/npm-audit.json" 2> "$OUT/raw/npm-audit.stderr")
  if jq -e '.vulnerabilities' "$OUT/raw/npm-audit.json" >/dev/null 2>&1; then
    jq -c --arg root "$root" '.vulnerabilities | to_entries[] | .value | {
        tool: "npm-audit",
        package: .name,
        severity: (.severity | ascii_upcase),
        direct: .isDirect,
        range: .range,
        file: ($root + "/package.json"),
        advisories: [.via[] | objects | {title, url}] | unique,
        via_packages: [.via[] | strings],
        fix: (if (.fixAvailable | type) == "object"
              then "\(.fixAvailable.name)@\(.fixAvailable.version)" +
                   (if .fixAvailable.isSemVerMajor then " (major bump)" else "" end)
              elif .fixAvailable then "npm audit fix" else "none available" end)
      }' "$OUT/raw/npm-audit.json" >> "$FINDINGS"
    RAN+=("npm audit ($root)")
  else
    FAILED+=("npm audit: $(jq -r '.error.summary // .message // empty' "$OUT/raw/npm-audit.json" 2>/dev/null | head -c 300) $(tail -n 2 "$OUT/raw/npm-audit.stderr" | tr '\n' ' ')")
  fi
}

run_pip_audit() {
  local root="$1" req
  if ! have pip-audit; then SKIPPED+=("pip-audit (not installed: pipx install pip-audit)"); return; fi
  req="$root/requirements.txt"
  local args=()
  [ -f "$req" ] && args=(-r "$req")
  (cd "$root" && pip-audit "${args[@]}" --format json --output "$OUT/raw/pip-audit.json" \
     2> "$OUT/raw/pip-audit.stderr")
  if jq -e '.dependencies' "$OUT/raw/pip-audit.json" >/dev/null 2>&1; then
    jq -c --arg root "$root" '.dependencies[] | select((.vulns // []) | length > 0) | . as $d | .vulns[] | {
        tool: "pip-audit",
        package: $d.name,
        version: $d.version,
        severity: "UNKNOWN",
        file: $root,
        advisories: [{title: (.description // "" | .[0:200]), url: .id}],
        fix: ((.fix_versions // []) | if length > 0 then "upgrade to " + join(" or ") else "none available" end)
      }' "$OUT/raw/pip-audit.json" >> "$FINDINGS"
    RAN+=("pip-audit ($root)")
  else
    FAILED+=("pip-audit: $(tail -n 3 "$OUT/raw/pip-audit.stderr" | tr '\n' ' ')")
  fi
}

run_deps() {
  local seen="" found=0 root
  for p in "${PATHS[@]}"; do
    if root="$(nearest_with "$p" package-lock.json npm-shrinkwrap.json)"; then
      case " $seen " in *" npm:$root "*) ;; *) seen="$seen npm:$root"; found=1; run_npm_audit "$root" ;; esac
    fi
    if root="$(nearest_with "$p" requirements.txt pyproject.toml)"; then
      case " $seen " in *" pip:$root "*) ;; *) seen="$seen pip:$root"; found=1; run_pip_audit "$root" ;; esac
    fi
  done
  [ $found -eq 1 ] || SKIPPED+=("dependency audit (no package-lock.json, requirements.txt or pyproject.toml at or above the scope)")
}

case "$AREA" in
  auth|input|uploads) run_semgrep ;;
  secrets)            run_gitleaks ;;
  deps)               run_deps ;;
esac

# ---- summary: this is all the model needs to read first ----
TOTAL=$(wc -l < "$FINDINGS" | tr -d ' ')
echo "area: $AREA"
echo "scope: ${PATHS[*]}"
echo "findings: $TOTAL  ->  $FINDINGS"
if [ ${#RAN[@]} -gt 0 ];     then printf 'ran: %s\n'     "${RAN[@]}"; fi
if [ ${#SKIPPED[@]} -gt 0 ]; then printf 'skipped: %s\n' "${SKIPPED[@]}"; fi
if [ ${#FAILED[@]} -gt 0 ];  then printf 'FAILED: %s\n'  "${FAILED[@]}"; fi
if [ "$TOTAL" -gt 0 ]; then
  echo "--- by severity"
  jq -r '.severity' "$FINDINGS" | sort | uniq -c | sort -rn
  echo "--- critical/high (first 20)"
  jq -r 'select(.severity == "CRITICAL" or .severity == "HIGH" or .severity == "ERROR")
         | "\(.severity)  \(.rule // .package)  \(.file)\(if .line then ":\(.line)" else "" end)\(if .direct == true then "  [direct dep]" else "" end)"' \
    "$FINDINGS" | sort | head -20
  echo "--- by rule/package (top 25)"
  jq -r '.rule // .package' "$FINDINGS" | sort | uniq -c | sort -rn | head -25
  echo "--- by file (top 25)"
  jq -r '.file' "$FINDINGS" | sort | uniq -c | sort -rn | head -25
fi
