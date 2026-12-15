# Tasks

## 1. Enable and verify participant session limiting

- [x] 1.1 Add only `:session_limitable` to `Decidim::User` through the project's user decorator, reusing the existing `unique_session_id` migration and schema; verify the decorator loads and no other Devise Security modules are enabled.
- [ ] 1.2 Add focused authentication tests for password and idCAT Mobil session replacement, failed sign-in, and simultaneous sign-ins; verify only the latest committed participant browser session remains authenticated and the existing session-timeout behavior is unchanged.
- [x] 1.3 Add the Catalan Devise Security locale with every key, interpolation placeholder, and plural form from the English locale; verify catalog key/placeholder parity and Catalan session-limited feedback.
- [x] 1.4 Document the user decorator and single-session behavior in `docs/decorators_and_overrides.md`; verify the documented integration matches the loaded decorator and passing session tests.

## 2. Add browser recognition and sign-in notifications

- [ ] 2.1 Implement the account- and organization-bound signed browser-recognition cookie with a 90-day signed expiry, secure cookie attributes, and renewal only after successful authentication; verify expiry, tamper rejection, account isolation, logout retention, and no renewal on ordinary requests, without changing `rememberable`.
- [ ] 2.2 Add one reload-safe Warden `:authentication` integration and a small notification service that handles password, rememberable, and idCAT Mobil authentication, ignores fetches and impersonation, and prevents repeated scheduling within one authentication flow; verify all paths with focused tests and assert an older valid rememberable cookie can still replace the newer session.
- [ ] 2.3 Add the localized asynchronous sign-in mailer and templates for Catalan, Spanish, and English with existing Occitan fallback; include time, escaped browser description, client IP from `request.remote_ip`, and unrecognized-access guidance, and verify content, locale, missing browser data, queue failure visibility, and normal delayed-job retries without a separate notification registry.
- [x] 2.4 Document recognition-cookie behavior, notification triggers, IP use, and the unchanged rememberable interaction in directly related project documentation; verify the documentation makes clear that recognition is not authentication and is not physical-device identification.

## 3. Verify integrated behavior

- [x] 3.1 Add and run end-to-end coverage with two independent browser sessions; verify the superseded session is rejected without its request or logout invalidating the current session, while the agreed rememberable reauthentication behavior remains intact.
- [ ] 3.2 Run the focused RSpec suites for the decorator, authentication integration, mailer, and browser flows, then run `npx openspec validate improve-session-management --strict`; verify all tests and validation pass before deployment.
