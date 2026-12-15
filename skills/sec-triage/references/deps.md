# deps: dependency usage

An audit tool reports that a vulnerable version is installed. It does not report
whether this codebase can be hurt by it. Answering that is the value this pass adds;
restating the audit output is not.

## Method

1. Start from the scan summary. Take Critical and High first, and direct dependencies
   before transitive ones.
2. For each package worth a look, read the advisory title (and the advisory page if
   the title is not enough) to learn which function or feature is vulnerable and what
   input triggers it.
3. Grep the scope for imports of the package, then for the vulnerable function. For a
   transitive dependency, find which direct dependency pulls it in (`via_packages` in
   the finding, or `npm ls <pkg>`) and whether that parent's vulnerable feature is used.
4. Place each one:
   - **Reachable**: the vulnerable code runs with input an attacker can influence.
     This is a real finding; say where.
   - **Present but not reachable**: installed, but the vulnerable path is not called,
     or only with trusted input. Upgrade when convenient; say why it is not urgent.
   - **Dev or build only**: test runners, linters, bundlers. Matters only if it runs
     on untrusted input or in CI with secrets.
   - **Cannot tell**: say what would settle it.
5. For the fix, name the version. Flag a major bump, because that is a migration and
   not a patch. If no fix exists, suggest the mitigation (input restriction, replacing
   the package, removing the feature).

Do not run `npm audit fix` or change lockfiles unless asked.

## Beyond the audit

These are not in any advisory database and are cheap to check from the manifest:

- Packages that are unmaintained, deprecated, or have a single-digit download count
  and a name close to a popular one (typosquatting).
- Dependencies installed from git URLs, tarballs, or unpinned ranges where the
  lockfile is not committed.
- `postinstall` and other lifecycle scripts in direct dependencies.
- Crypto, auth, and parsing done by a small unknown package where a standard library
  or well-known one exists.
- Packages in `dependencies` that are only used in tests, and so ship to production
  for no reason.
- Local patches (`patches/`, `patch-package`) that pin a package to an old version.
