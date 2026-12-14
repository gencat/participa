# Spec Delta

## Purpose

Define browser-session limiting for participant accounts, including localized feedback and the accepted ability of a valid rememberable cookie to authenticate again.

## ADDED Requirements

### Requirement: Latest authentication replaces the previous browser session
The system SHALL accept the latest successful authentication for a participant account and reject any superseded browser session on its next authenticated request. This behavior SHALL cover password and idCAT Mobil authentication, including participant accounts with organization-administrator roles.

#### Scenario: Password authentication in another browser
- **GIVEN** a participant has an authenticated session in browser A
- **WHEN** the participant successfully signs in with a password in browser B
- **THEN** browser B can make authenticated requests
- **AND** browser A is rejected on its next authenticated request

#### Scenario: External authentication replaces an existing session
- **GIVEN** an organization administrator has a participant session in browser A
- **WHEN** the same account successfully signs in through idCAT Mobil in browser B
- **THEN** browser B becomes the valid authenticated session
- **AND** browser A is rejected on its next authenticated request

#### Scenario: Failed authentication does not replace a session
- **GIVEN** a participant has an authenticated session in browser A
- **WHEN** authentication for that account fails in browser B
- **THEN** browser A remains authenticated

#### Scenario: Concurrent successful authentications
- **WHEN** two browsers successfully authenticate the same participant concurrently
- **THEN** after both authentications complete only the session associated with the last committed authentication is accepted
- **AND** the superseded session is rejected on its next authenticated request

### Requirement: Rememberable authentication can replace a newer session
The system SHALL preserve existing rememberable authentication semantics. A still-valid rememberable cookie SHALL be allowed to authenticate again and replace the currently valid browser session. Session replacement SHALL NOT introduce automatic revocation of previous rememberable cookies.

#### Scenario: An older remembered browser returns
- **GIVEN** browser A holds a valid rememberable cookie
- **AND** browser B currently has the valid session for the same participant
- **WHEN** browser A authenticates automatically using that cookie
- **THEN** browser A becomes the valid authenticated session
- **AND** browser B is rejected on its next authenticated request

#### Scenario: An invalid cookie cannot recover access
- **GIVEN** browser B has the valid participant session
- **WHEN** browser A attempts automatic authentication with an expired or invalid rememberable cookie
- **THEN** browser A does not gain authenticated access
- **AND** browser B remains authenticated

### Requirement: Rejection of an old session preserves the current session
The system SHALL NOT invalidate the current browser session merely because a superseded browser makes a request or logs out. This requirement SHALL NOT prevent a new successful authentication from replacing that current session.

#### Scenario: Superseded browser is rejected and signs out
- **GIVEN** browser B has replaced browser A's session
- **WHEN** browser A makes a request that is rejected and subsequently signs out
- **THEN** browser B can continue making authenticated requests without signing in again

### Requirement: Catalan security messages are available
The system SHALL provide Catalan translations for every message in the existing English Devise Security locale, preserving interpolation placeholders and plural forms. A participant using Catalan SHALL receive the Catalan session-replacement message when their session is rejected.

#### Scenario: Catalan session-replacement feedback
- **GIVEN** a participant uses the Catalan interface
- **WHEN** their superseded session is rejected
- **THEN** the interface explains in Catalan that the account was used in another browser and asks them to sign in again

#### Scenario: Complete Catalan message catalog
- **WHEN** the Catalan security message catalog is compared with the English catalog
- **THEN** every English message key has a Catalan translation
- **AND** corresponding messages retain the same interpolation placeholders and plural-form keys

### Requirement: Session limiting remains scoped to participant browser sessions
The system SHALL leave normal session-timeout settings, separate system-administrator authentication, OAuth/JWT token validity, and unrelated account-security policies unchanged by this change.

#### Scenario: API credentials are outside browser-session replacement
- **GIVEN** a participant has a valid API token
- **WHEN** another browser authentication replaces their participant browser session
- **THEN** that replacement does not itself revoke the API token

#### Scenario: Separate system administrator is unaffected
- **GIVEN** a separate system-administrator account has an authenticated session
- **WHEN** a participant's browser session is replaced
- **THEN** the system-administrator session is unaffected

#### Scenario: Ordinary sessions retain the configured inactivity timeout
- **GIVEN** a participant has not selected remember me
- **WHEN** the configured inactivity timeout elapses
- **THEN** the ordinary session expires according to the existing timeout policy
