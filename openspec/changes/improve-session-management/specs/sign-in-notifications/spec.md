# Spec Delta

## Purpose

Alert participants to successful sign-ins from unfamiliar browsers without repeated alerts for recognized browsers or changes to rememberable authentication.

## ADDED Requirements

### Requirement: Browser recognition is independent of remembered authentication
The system SHALL recognize browsers separately for each participant account and independently of the rememberable authentication cookie. Browser descriptions alone SHALL NOT establish recognition, and browser recognition SHALL NOT grant authenticated access.

#### Scenario: Another account uses the same browser
- **GIVEN** a browser is known for participant A but not participant B
- **WHEN** participant B successfully signs in using that browser
- **THEN** the browser is treated as unfamiliar for participant B

#### Scenario: Cookies are cleared or private browsing is used
- **WHEN** a participant successfully signs in without a valid browser-recognition cookie, including after clearing cookies or starting private browsing
- **THEN** the browser is treated as unfamiliar even if its browser description matches a previous sign-in

#### Scenario: Recognition does not authenticate
- **GIVEN** a browser holds recognition information but no valid authentication credentials
- **WHEN** it requests an authenticated resource
- **THEN** recognition alone does not grant access

### Requirement: Browser recognition lasts 90 days
The system SHALL recognize a browser for 90 days from its latest successful authentication for that participant account. Ordinary authenticated requests SHALL NOT renew recognition. Expired or tampered recognition information SHALL be treated as unfamiliar without modifying rememberable authentication.

#### Scenario: Successful authentication renews recognition
- **GIVEN** a browser has valid recognition information for a participant
- **WHEN** that participant successfully authenticates again
- **THEN** the browser is recognized for another 90 days from that authentication

#### Scenario: Recognition expires despite ordinary activity
- **GIVEN** 90 days have elapsed since the browser's last successful authentication
- **WHEN** the participant authenticates again, even if ordinary requests occurred in the meantime
- **THEN** the browser is treated as unfamiliar and a notification is scheduled

#### Scenario: Invalid recognition does not reject valid credentials
- **GIVEN** a browser supplies tampered recognition information
- **WHEN** a participant successfully authenticates with valid credentials
- **THEN** the browser is treated as unfamiliar
- **AND** authentication succeeds under the existing authentication policy

### Requirement: Unfamiliar browsers trigger a sign-in notification
The system SHALL notify a participant after successful authentication from an unfamiliar browser. Selecting remember me SHALL NOT suppress this notification. This rule SHALL also apply to automatic rememberable authentication when browser recognition is absent or invalid.

#### Scenario: New browser with remember me selected
- **WHEN** a participant successfully signs in from an unfamiliar browser and selects remember me
- **THEN** a sign-in notification is scheduled for that participant

#### Scenario: New browser without remember me selected
- **WHEN** a participant successfully signs in from an unfamiliar browser without selecting remember me
- **THEN** a sign-in notification is scheduled for that participant

#### Scenario: Automatic authentication without browser recognition
- **WHEN** a valid rememberable cookie authenticates a participant whose browser-recognition information is absent or invalid
- **THEN** an unfamiliar-browser notification is scheduled

### Requirement: Notification detection covers real successful sign-ins only
The system SHALL apply the same browser-recognition rules to password and idCAT Mobil authentication. It SHALL NOT schedule sign-in notifications for failed authentication, ordinary authenticated requests, administrative impersonation, or restoration of an existing session without a new authentication.

#### Scenario: idCAT Mobil sign-in
- **WHEN** a participant successfully signs in through idCAT Mobil from an unfamiliar browser
- **THEN** a sign-in notification is scheduled under the same policy as password authentication

#### Scenario: Unchanged remembered return
- **GIVEN** the browser is recognized
- **WHEN** the participant authenticates automatically with a valid rememberable cookie
- **THEN** no sign-in notification is scheduled

#### Scenario: Known browser signs in explicitly
- **GIVEN** a browser is recognized
- **WHEN** a participant successfully signs in explicitly
- **THEN** no sign-in notification is scheduled

#### Scenario: Non-sign-in activity
- **WHEN** an existing session is restored, an ordinary authenticated request is made, an administrator impersonates a participant, or an authentication attempt fails
- **THEN** that activity does not schedule a sign-in notification

### Requirement: Alerts are localized and describe the sign-in
The system SHALL send notifications asynchronously to the participant's account email address in their preferred language. Each notification SHALL describe the authentication time, browser, client IP address, and actions to take if the participant does not recognize the sign-in. It SHALL NOT include authentication or recognition tokens.

#### Scenario: Localized sign-in alert
- **GIVEN** a participant's preferred language is Catalan
- **WHEN** a qualifying sign-in notification is delivered
- **THEN** its subject and body are in Catalan and describe the sign-in and the response to an unrecognized access
- **AND** the message includes the client IP address associated with the authentication
- **AND** no authentication or recognition token is included

### Requirement: Repeated callbacks do not schedule repeated alerts within an authentication flow
The system SHALL schedule at most one notification within the same successful authentication flow, even if its integration callback is invoked repeatedly. Delivery errors and retries SHALL use the existing background queue without a separate notification registry. This requirement SHALL NOT guarantee exactly-once email delivery or introduce a user-visible notification history.

#### Scenario: The authentication callback is invoked repeatedly
- **WHEN** the notification callback is invoked more than once within the same qualifying authentication flow
- **THEN** only one notification job is scheduled within that flow

#### Scenario: Email delivery fails
- **WHEN** delivery of a scheduled notification fails
- **THEN** the failure is visible through the background-delivery error mechanism and can be retried
- **AND** the failure is not reported as successful delivery
- **AND** the successful authentication is not rolled back because email delivery failed

### Requirement: Location does not affect notification eligibility
The system SHALL NOT perform geolocation for sign-in notifications. Changes of IP address, country, or region SHALL NOT by themselves trigger a notification, and notifications SHALL NOT include a location.

#### Scenario: A recognized browser signs in from another country
- **GIVEN** a browser is recognized
- **WHEN** it successfully authenticates from a different country or IP address
- **THEN** no sign-in notification is scheduled solely because of that change

#### Scenario: An unfamiliar-browser alert has no location
- **WHEN** an unfamiliar-browser notification is delivered
- **THEN** the message includes the authentication time, browser information, client IP address, and response guidance without location information
