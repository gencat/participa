# Design

## Context

See [the proposal](proposal.md) for motivation and the specifications for [browser sessions](specs/browser-session-management/spec.md) and [notifications](specs/sign-in-notifications/spec.md) for behavior.

- Devise Security, its initializer, English/Spanish messages, and the migration adding `decidim_users.unique_session_id` already exist.
- The project loads decorators through `config.to_prepare` in `config/application.rb`. Existing decorators expose `self.decorate`, extend the upstream class with `class_eval`, and invoke their decoration method.
- Devise Security rotates its session identifier on authentication or explicit user assignment, but not on session fetch. It rejects a mismatched session on the next fetch.
- Decidim also has `session_token`, incorporated into its authentication salt. It is not the same mechanism as `unique_session_id`.
- Warden exposes an `:authentication` event for both password and rememberable strategies. Decidim's OAuth registration/sign-in controller explicitly uses `event: :authentication` on successful sign-in, covering idCAT Mobil.
- Production already uses Active Job with `delayed_job`. Existing application mailers use Decidim organization context and the `decidim/mailer` layout.

## Goals / Non-Goals

**Goals:**

- Reuse existing session enforcement and queue infrastructure rather than building replacements.
- Keep browser recognition stateless on the server and independent of authentication.
- Capture authentication context once and pass only the data required by the asynchronous mailer.
- Make reload behavior, cookie expiry, and failure handling explicit and testable.

**Non-Goals:**

- No browser-history or notification-record tables, new job backend, GeoIP dependency, location detection, or exactly-once delivery protocol.
- No modification of rememberable cookie duration, issuance, extension, or logout invalidation policy.
- No rotation of Decidim's global `session_token` as part of ordinary session replacement.
- No physical-device fingerprinting or management UI for recognized browsers.

## Decisions

### 1. Enable the existing session module through a user decorator

Add a `Decidim::User` decorator following the existing `self.decorate`/`class_eval` pattern and enable only `devise :session_limitable`. Reuse the existing migration and leave other security initializer options inactive.

Use the gem's existing hooks for identifier replacement and mismatch rejection. Do not copy upstream models, duplicate the hooks, or call `invalidate_all_sessions!`, which would affect authentication salts and rememberable cookies.

Exercise session rejection and logout with two independent browser sessions. A rejected browser must not clear the current browser's `unique_session_id`. Existing Devise logout behavior can invalidate rememberable cookies globally; preserving that pre-existing behavior is different from revoking cookies on every new authentication.

**Alternative rejected:** a custom session-token mechanism duplicates existing functionality and risks invalidating the newly authenticated session.

### 2. Use a signed, account-bound recognition cookie with a 90-day lifetime

Use Rails' signed cookie jar, with a versioned cookie name scoped to the participant account and organization. Derive the account-specific suffix from those identifiers rather than including an email address. A separate cookie per account permits recognizing multiple accounts in one browser without a growing list inside one cookie.

The signed payload contains only a version, account/organization binding, and expiry. It is recognition evidence, not an authentication credential; no password hash, Devise token, IP address, or browser fingerprint belongs in it. Validate the payload shape, binding, signature, and expiry on every qualifying authentication. Missing, malformed, tampered, or expired evidence means an unfamiliar browser.

Set `HttpOnly`, `SameSite=Lax`, path `/`, and `Secure` under the application's HTTPS policy. Keep it host-only, without broadening the cookie domain. Use a signed expiry as well as browser expiry so replaying an expired value cannot renew trust.

Renew it to 90 days from each successful real authentication, including rememberable authentication. Do not renew on session fetch or ordinary requests. Keep it on normal logout so a subsequent explicit sign-in in the same browser remains recognizable. This does not retain authenticated access.

For an unfamiliar browser, write recognition only after the notification has been successfully scheduled. Never let a queue failure silently mark that browser as already notified.

**Alternatives rejected:** `remember_created_at` is account-wide and cannot recognize a browser; User-Agent equality is not reliable identity; a browser-history table adds persistence that is unnecessary for the agreed behavior.

### 3. Observe successful authentication centrally in Warden

Register one notification hook for Warden's `:authentication` event, after the existing authentication/security hooks are registered. Register it once at application initialization, not inside a reloadable decorator. Resolve the reloadable application service by its constant at invocation time.

Filter to stored, authenticated `:user` scope records belonging to `Decidim::User`. Do not use a generic `after_set_user` callback for all events: `:fetch` is ordinary restoration, and manual `:set_user` can occur during non-login account operations.

The existing OAuth success path explicitly emits `:authentication`; therefore a second controller-specific notification sender is unnecessary. Verify this path with idCAT Mobil integration tests. Decidim impersonation substitutes a managed `current_user` while retaining the real Warden user; never use that substituted controller user as the notification recipient.

Delegate recognition and notification scheduling to a small application service. Mark the participant/scope as processed in the request environment after successful processing, so repeated callbacks within the same authentication flow cannot schedule another job. This marker is request-local, not a session flag or a global deduplication guarantee.

**Alternatives rejected:** a login-form callback misses rememberable and external authentication; an ordinary controller request callback would evaluate session activity instead of actual sign-ins.

### 4. Capture email context at authentication and use the existing queue

For an unfamiliar browser, capture:

- The authenticated participant and organization.
- Authentication time in UTC, formatted with timezone information when rendered.
- A short browser/operating-system description using the existing `browser` dependency, with localized unknown-browser text when the header cannot identify it.
- The client IP from Rails' `request.remote_ip`, using the application's trusted-proxy configuration rather than reading forwarding headers directly.

Schedule an application mailer with `deliver_later`. Pass the participant reference and scalar context, never the request, session, raw cookies, or tokens. The job payload necessarily retains the IP while waiting or retrying; do not create an additional IP/history store or add IP logging. Escape browser/IP values in HTML output.

Use the existing application mailer conventions, organization context, and Decidim layout. Render under `I18n.with_locale` using the participant's supported preferred locale, with the application's existing fallback behavior. Supply subject/body translations for the application's main Catalan, Spanish, and English locales; retain the existing Occitan fallback. Include sign-in time, browser, IP, and existing account-recovery/support links for an unrecognized access. Do not add location information.

Let SMTP failures raise in the worker so the existing queue records the error and retries. Do not rescue them into successful delivery or roll back an already completed login. Queue insertion failures must also surface through application error handling; do not claim successful scheduling or issue new recognition after an unsuccessful enqueue.

**Alternatives rejected:** synchronous SMTP slows and couples sign-in to delivery; a separate notification registry duplicates queue state without guaranteeing exactly-once SMTP delivery.

### 5. Translate the existing security catalog without activating its modules

Create the Catalan locale as a complete translation of the existing English file. Preserve key structure, interpolation variables, and plural categories, including messages for inactive security modules. Translating those messages does not enable the modules.

Document the user decorator, the authentication hook, the recognition lifetime, and the accepted rememberable-session interaction in the directly related project documentation.

## Risks / Trade-offs

- **A copied recognition cookie suppresses unfamiliar-browser detection for that account** -> treat it only as recognition, never authentication; use signing, host-only scope, HTTPS, and HttpOnly. This is not a physical-device guarantee.
- **Cleared cookies, expiry, or signing-key rotation produce another alert** -> document this expected behavior; do not infer recognition from IP or User-Agent.
- **Several accounts create several small cookies** -> keep each payload minimal and account-scoped; no unbounded list is stored in a single cookie.
- **Concurrent separate authentications without recognition can each send an alert** -> accept this limitation; only repeated scheduling within the same flow is prevented.
- **SMTP acceptance followed by a worker crash can lead to a duplicate on retry** -> retain standard delayed_job semantics and do not promise exactly-once email delivery.
- **Queue insertion can fail after authentication succeeds** -> surface the error and leave unfamiliar-browser recognition unissued; do not silently suppress future alerts.
- **An older valid rememberable cookie can replace a newer session** -> preserve and test the explicitly accepted behavior; do not represent this feature as permanent device revocation.
- **Proxy misconfiguration can show an incorrect client IP** -> validate trusted proxies in the deployment and test forwarded-IP handling without accepting arbitrary spoofed headers.
- **First post-deployment sign-ins have no recognition cookie** -> expect an initial alert per account/browser; no background migration or inference from historical tracking data.

## Migration Plan

1. Verify and apply the existing `unique_session_id` migration through the normal deployment process. No additional database tables or columns are required for recognition or notifications.
2. Deploy the decorator, one-time Warden hook, service, mailer/templates, and translations together; restart application processes and workers so hooks and job classes match.
3. Keep the existing session and rememberable settings. Existing sessions with no stored unique identifier can continue until replacement; sessions with an identifier mismatch must be rejected. Confirm this transition in request tests before release.
4. Run focused RSpec coverage for competing sessions, concurrent replacement, stale-cookie authentication, rejection/logout isolation, recognition expiry and tampering, password/idCAT Mobil notifications, duplicate callbacks, IP capture, locale rendering, and asynchronous delivery failures. Validate security translation parity and decorator/hook reload behavior.
5. In staging, verify a real queued alert and the two-browser flows. Confirm recovery/support URLs and trusted-proxy behavior. Monitor the existing application errors and delayed_job failure/retry mechanism.
6. To roll back, stop new producers by deploying the previous application version and coordinate draining/removing only this mailer's queued jobs before removing its class. Do not purge unrelated jobs or rotate global authentication salts. The additive session-ID column can remain; recognition cookies become inert when the feature is absent.
