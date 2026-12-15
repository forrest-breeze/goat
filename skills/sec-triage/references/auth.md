# auth: authentication and access control

Scanners are weakest here. They can spot a JWT verified with `none`; they cannot tell
that an endpoint forgot to check who owns the record. Most of this pass is manual.

## Method

1. List the entry points in scope (routes, callable functions, triggers, queue
   handlers). A grep for the router or handler registration is enough.
2. For each one, answer three questions from the code, not from naming:
   - **Who can call it?** Which middleware or guard runs, and is it applied to this
     route, or only to its siblings?
   - **Which record does it touch?** Where does the ID come from: the verified
     token/session, or the request body, path, or query?
   - **Is the record tied to the caller?** Is there a check that the record belongs to
     the caller's user, account, or tenant before it is read or written?
3. An entry point that takes an ID from the request and never compares it to the
   caller's identity is the classic finding (IDOR / broken object-level authorization).

## Checklist

Authentication
- Every entry point has an auth guard, or is public on purpose. Look for routes
  registered before the middleware, and for an allowlist that is broader than intended.
- Tokens are verified, not just decoded: signature, algorithm pinned, expiry, audience
  and issuer.
- API keys and tokens are compared in constant time and stored hashed where possible.
- Session and token lifetime, revocation on logout and password change.
- Login, reset, and OTP flows: rate limits, no user enumeration through differing
  responses, reset tokens single-use and short-lived.

Authorization
- Object-level: the tenant or owner ID used in the query comes from the verified
  identity, not from request input.
- Function-level: admin or internal operations check role, not just "is logged in".
- Environment separation (test vs live mode, sandbox vs production) is enforced on
  the server for every read and write.
- Checks happen on the server. A hidden button in the UI is not a control.
- Mass assignment: the request body cannot set fields such as role, owner, tenant,
  status, or balance by being spread into an update.
- List and search endpoints filter by caller scope; filters supplied by the client
  cannot widen it.
- Database or storage rules (for example Firestore rules, bucket policies, row-level
  security) agree with what the application code assumes.

Trust boundaries
- Webhooks and callbacks verify a signature before acting, using the raw body.
- Internal-only endpoints are unreachable from outside, not just unadvertised.
- Service-to-service calls carry and check identity; a header such as `x-user-id` is
  not trusted when it can be set by the caller.
- Impersonation and support-access features are logged and scoped.
