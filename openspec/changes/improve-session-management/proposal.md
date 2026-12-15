# Proposal

## Why

The Devise Security installation is partly complete, but session limiting is not yet activated and its messages lack Catalan translations. Users also need notifications of unfamiliar sign-ins without repeated alerts for ordinary session activity or unchanged automatic returns through "remember me".

## What Changes

- Enable only `devise :session_limitable` on `Decidim::User` through the project's existing decorator pattern, without copying the upstream model or enabling other security modules.
- Apply "latest authentication wins" to browser sessions: a subsequent authentication replaces the valid session identifier, and the previous session is rejected on its next authenticated request. Cover password and idCAT Mobil authentication.
- Preserve the existing rememberable behavior. Explicitly accept that an older, still-valid rememberable cookie can authenticate again and displace the newer session; this change does not add revocation of previous rememberable cookies.
- Translate every key in `config/locales/devise.security_extension.en.yml` into a new `config/locales/devise.security_extension.ca.yml`, preserving interpolation and pluralization.
- Notify users of successful sign-ins from an unfamiliar browser:
  - Notify on explicit sign-in from an unfamiliar browser even when "remember me" is selected.
  - Do not notify on authentication from a recognized browser, including automatic rememberable authentication.
  - Do not notify on ordinary requests within an existing session.
- Recognize browsers for 90 days through a signed cookie bound to the participant account, separately from authentication cookies; clearing cookies or using private browsing can make a browser unfamiliar. Renew recognition only after a successful authentication, not on ordinary requests. Do not modify rememberable behavior to implement recognition.
- Cover password and idCAT Mobil sign-ins while excluding administrative impersonation and non-login session restoration. Schedule at most one notification within the same authentication flow and use the existing background queue for delivery, error visibility, and retries. Include time, browser, IP address, and guidance for an unrecognized sign-in in the user's language. Do not add a separate notification-record table or a user-visible notification history, and do not promise exactly-once email delivery.

## Capabilities

### New Capabilities

- `browser-session-management`: Latest-authentication session limiting for `Decidim::User`, localized session-rejection feedback, and the explicitly accepted interaction with rememberable authentication.
- `sign-in-notifications`: Browser recognition, notification eligibility across authentication methods, and localized asynchronous alerts with protection against repeated scheduling within the same authentication flow.

### Modified Capabilities

None. The project currently has no existing OpenSpec capability specifications.

## Impact

- Builds on the already-added `devise-security` dependency, initializer, English/Spanish translations, and `unique_session_id` migration; do not repeat or replace this installation work.
- Affects user decorators, authentication integration, Catalan translations, signed browser-recognition cookies, mailers/jobs, and related documentation. Recognition does not require a browser-history table; email delivery and retries use the existing delayed_job infrastructure without an additional notification registry.
- Requires focused tests for competing sessions, rememberable reauthentication, logout interactions, password/idCAT Mobil paths, unfamiliar and recognized browsers, recognition expiry, concurrent session replacement, and repeated notification scheduling within an authentication flow.
- Does not extend session limiting to separate system-administrator accounts or revoke OAuth/JWT API tokens. Does not change the normal session timeout or claim that browser-session limiting permanently excludes previously remembered browsers.
