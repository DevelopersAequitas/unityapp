# Peers Global Unity · Sign-out API

**Status** — Proposed backend contract, implemented in the Flutter client. Deployment and server-side revocation are unverified.

## Request

Register `POST /auth/logout` under the active environment's `/api/v1` prefix. Use the same bearer credential issued at login, including social login. The request has no body, query parameters, user ID or device ID.

```http
POST /api/v1/auth/logout HTTP/1.1
Host: devunity.peersglobal.com
Authorization: Bearer <access_token>
Accept: application/json
Content-Length: 0
```

Default hosts are `devunity.peersglobal.com` and `unity.peersglobal.com` over HTTPS. Serve the route directly because Flutter disables redirects.

## Server behavior

1. Authenticate the bearer credential and resolve its specific login session. Each independent login needs a unique session identifier or token.
2. Atomically revoke that session and its refresh credentials, if issued. Prevent a concurrent refresh from restoring access. Keep other sessions, including a newer login on the same device, active.
3. Enforce revocation on every protected request, including session validation. For opaque tokens, invalidate the stored token or session. For signed JWTs, check session revocation or a shared denylist on each request until the token expires. Invalidate any cached authorization decisions before acknowledging success.
4. Redact bearer credentials from logs. If recording an audit event, record the session identifier and outcome without storing the raw token.

## Responses

| Status | Meaning |
| --- | --- |
| `204 No Content` | Revocation is committed, or the session is already revoked and recognizable. Return an empty body. |
| `401 Unauthorized` | Credential is missing, invalid, expired or no longer recognized. Flutter treats the credential as unusable. |
| `5xx` | Revocation could not be committed. Return the standard API error response. |

Repeated requests must be safe. An unavailable revocation store must produce a server error.

## Flutter behavior

After confirmation, Flutter captures the current token and API host and starts one background POST. Local cleanup runs immediately. Welcome opens after the local sign-out handler finishes. Cancellation, automatic session expiry and missing or blank tokens send no POST.

Connection, send and receive timeouts are each 10 seconds. Flutter does not retry or queue the token. Offline use, app termination, a timeout or an unexpected response can leave the server session active until expiry. The Welcome screen and client activity log indicate local sign-out only.

## Backend acceptance checks

1. Sign in twice as the same user to obtain sessions A and B. Verify both can access a protected route.
2. Sign out A and expect an empty `204`. Immediately replay A against a protected route and session validation. Expect `401` on every server instance. Verify refresh for A fails if supported.
3. Repeat sign-out for A. Expect `204` or `401`. Verify B and a fresh login still work.
4. Verify missing and malformed credentials return `401`. Simulate a storage failure and verify the server returns `5xx`.
