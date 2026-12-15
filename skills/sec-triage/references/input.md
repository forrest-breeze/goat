# input: validation and injection

## Method

Trace from source to sink. Find where untrusted data enters the scope (request body,
query, path, headers, webhook payloads, queue messages, files, third-party API
responses), then follow it to anything that interprets it. Validation that happens
after the sink, or on a different copy of the value, does not count.

## Checklist

Validation
- Input is validated against a schema at the boundary, and the validated value is the
  one used afterwards (not the raw request object).
- Types are enforced: a string where a number is expected, an array or object where a
  scalar is expected (`?id[]=`, `{"$gt": ""}`).
- Sizes are bounded: string length, array length, nesting depth, pagination limits,
  body size.
- Numeric input: negative values, zero, overflow, precision. Amounts are integers in
  minor units or a decimal type, not floats.
- Enumerations are checked against an allowlist, not a denylist.

Sinks
- SQL and NoSQL: parameterized queries; no string concatenation or template literals;
  no user-controlled operators, field names, or sort keys.
- Shell: no `exec` or `spawn` with a shell and interpolated input; arguments passed as
  an array.
- File paths: user input never reaches `fs` or storage paths without normalization
  and a prefix check (path traversal).
- Outbound requests: user-supplied URLs are restricted by scheme and host, and
  internal addresses and cloud metadata endpoints are blocked (SSRF). Redirects are
  not followed blindly.
- HTML and templates: output is encoded for its context; `dangerouslySetInnerHTML`,
  `innerHTML`, and unescaped template helpers take only sanitized input.
- Redirects: targets are relative or allowlisted (open redirect).
- Deserialization and dynamic code: no `eval`, `Function`, `vm`, or unsafe YAML/pickle
  loaders on untrusted data. Object merges cannot be used for prototype pollution.
- Regular expressions built from input, or with nested quantifiers on user input
  (ReDoS).
- Logs: untrusted input cannot forge log lines, and sensitive fields are not logged.

Responses
- Errors do not return stack traces, queries, or internal identifiers.
- Responses return only the fields the caller is entitled to, not the whole record.
