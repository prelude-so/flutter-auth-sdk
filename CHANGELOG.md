# Changelog

Notable changes to the Prelude Flutter Auth SDK.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- `PreludeSignals.dispatch({signalsKeyOverride})` sends the device signals outside any auth flow and returns the Dispatch ID, or `null` when no signals SDK key is configured. Use it when your own backend sends the OTP: forward the ID with that request.
- `PreludeSignals.verifySilent(requestUrl, {signalsKeyOverride, timeout})` runs Prelude silent verification over cellular and returns the code to check on your backend. Signals dispatched by `PreludeSignals.dispatch` declare silent verification as implemented, so Prelude can pick it for the verification.
- `verifySilent` fails at once with `NoCellularNetworkException` (`no_cellular`) when the device has no mobile data, instead of waiting for its timeout: iOS checks for a cellular path, Android for a ready SIM with mobile data on.

### Changed
- Android: the plugin compiles against the signals SDK (`so.prelude.android:sdk` 0.6.2, the version auth-sdk 0.10.2 brings at runtime).
- iOS: the Swift package declares `apple-sdk` 0.6.1 (the version `apple-auth-sdk` 0.10.1 resolves) so the plugin can call `Prelude` directly.

## [0.8.1] - 2026-12-11

### Fixed
- iOS: apps that use Swift Package Manager instead of CocoaPods now
  build. The plugin's `Package.swift` declares the Apple Auth SDK
  (0.10.1).

## [0.8.0] - 2026-12-10

### Added
- Device key. Sign-in and step-up now send a proof signed by a
  hardware-backed key of the app install (Secure Enclave on iOS,
  Android Keystore on Android), with no app code change. Your backend
  gets its ID as `device_key_id`. Declare "Device ID" in your App
  Store privacy label and "Device or other IDs" in your Google Play
  Data safety form.
- `client.resetDeviceKey()` deletes the device key, so the next
  sign-in creates a new one. `logout()` keeps the key.
- `InvalidDeviceProofException` (`invalid_device_proof`): a step-up on
  a session that was signed in with a deleted or lost device key. Sign
  the user in again.
- `CryptoFailureException` (`crypto_failure`): a failure of the
  Android Keystore. It was a `PreludeAuthGenericException` before.
  A `switch` over `PreludeAuthException` with no default needs a case
  for it and for `InvalidDeviceProofException`.

### Changed
- On Android, the SDK offers the post-quantum TLS key exchange
  `X25519MLKEM768` when the phone's system TLS module supports it.
- Signals at login go through the native SDKs' signals adapters on
  both platforms. The separate Android signals SDK pin is removed, and
  iOS includes the Prelude signals SDK 0.6.1.
- Pins the Apple Auth SDK to 0.10.1 and the Android Auth SDK to
  0.10.2. Android gains `androidx.lifecycle:lifecycle-process` as a
  runtime dependency.

### Fixed
- `registerPasskey` and `deletePasskey` no longer throw when the
  change succeeded on the server but the follow-up session refresh
  failed.
- Concurrent 401s on protected calls cost one session refresh instead
  of several.

## [0.7.0] - 2026-09-25

### Added
- Passkey login: `loginWithPasskey([PasskeyLoginOptions])` signs a user in with the platform authenticator — no password, no OTP. `PasskeyLoginOptions.autofill` offers credentials through the keyboard's AutoFill row on iOS.
- Passkey registration: `registerPasskey(RegisterPasskeyOptions)` for a session holding `prld:passkey:write`, returning a `PasskeyRegistrationResult` whose `alreadyRegistered` flag marks an idempotent repeat.
- Passkey management: `listPasskeys()`, `renamePasskey(credentialID, nickname)` and `deletePasskey(credentialID)`, returning `PreludePasskeyCredential` values.
- `continueStepUpWithPasskey(StepUpChallenge)` advances a step-up whose `currentStep` is `verify_passkey`, with the same next-challenge-or-`null` contract as `submitStepUpOTP`.
- `PasskeyNotSupportedException` (`passkey_not_supported`) and `PasskeyAlreadyRegisteredException` (`passkey_already_registered`, reported by Android; iOS surfaces a generic registration failure until the native SDK distinguishes it). `PasskeyNotConfiguredException`, `PasskeyRegistrationFailedException`, `PasskeyStepUnavailableException` and `PasswordNotSetException` were already mapped by the bridge but not exported from the library — they are now.
- `NoLoginConfigException` (`no_login_config`), returned when starting an OTP login
  while the app has no login configuration accepting the
  identifier's channel. Create one via the Auth Management API.

### Changed
- Bumps the iOS dependency to `PreludeAuth` `0.7.0` and the Android dependency to `so.prelude.android:auth-sdk:0.7.1`, the native releases that add passkey support. On Android, a deactivated user's login now maps to a forbidden error instead of a generic one.
- The Android plugin is now `ActivityAware`: passkey ceremonies present a system sheet, which the application context can't launch. Calls made while the engine is attached to no Activity throw `InvalidConfigurationException`.
- Passkey integrators on Android add `androidx.credentials` themselves (plus `credentials-play-services-auth` below API 34); the native SDK ships it `compileOnly` so apps that skip passkeys pull no extra dependency.

## [0.6.0] - 2026-07-01

### Added
- Social login. `loginWithOAuth(OAuthLoginOptions)` presents the provider page in a system web session and establishes a session; `initiateOAuthLogin` / `finalizeOAuthLogin` back it for apps that present the page themselves. Unverified provider emails surface as `OAuthOtpRequired`. New types: `OAuthProvider`, `OAuthLoginOptions`, `InitiateOAuthLoginOptions`, `FinalizeOAuthLoginResult` (`OAuthLoggedIn` / `OAuthOtpRequired`), and `CancelledException` for a dismissed page.
- `checkOAuthEmailOTP(OAuthEmailChallenge, String)` completes an OAuth login when the provider's email must be verified (e.g. Microsoft). `OAuthOtpRequired` now carries an `OAuthEmailChallenge` handle; redeem it with the code the user receives. The verification token stays in the native plugin's per-handle cache, so concurrent logins stay isolated and the bearer credential never crosses the channel.
- On Android, social login opens a Chrome Custom Tab: apps add `androidx.browser` and declare `OAuthRedirectActivity` with their redirect scheme. On iOS no extra config is needed.

### Changed
- Bumps the iOS dependency to `PreludeAuth` `0.6.0` and the Android dependency to `so.prelude.android:auth-sdk:0.6.0`, the native releases that add social login and OAuth email-link completion.

## [0.5.0] - 2026-06-12

### Added
- `migrate(MigrateOptions)` — exchange a legacy bearer token for a Prelude session via PKCE-bound `/migration` ⇒ `/login/finalize`. Idempotent (a cached session short-circuits) and single-flight (concurrent callers share one exchange), so the legacy token is spent at most once. The token is wrapped in a `RedactedString` so the options object never leaks it through `toString`.
- `canChangePassword()` — returns `true` when the current session already carries `prld:pwd:write`, so a UI can skip step-up before `changePassword`.

### Changed
- Bumps the iOS dependency to `PreludeAuth` `0.4.0` and the Android dependency to `so.prelude.android:auth-sdk:0.5.0`. The native `0.4.0` release also brings per-domain DPoP clock-skew correction, best-effort (non-blocking) signals dispatch, and race-safe cached-session accessors.

## [0.4.0] - 2026-05-18

First release under the new package name. Continues the history of
[`prelude_flutter_session_sdk`](https://pub.dev/packages/prelude_flutter_session_sdk);
versions ≤ `0.3.0` below are listed for migration context.

### Changed
- **Renamed**: package `prelude_flutter_session_sdk` → `prelude_flutter_auth_sdk`; `PreludeSessionClient` → `PreludeAuthClient`; `PreludeSessionException` → `PreludeAuthException`. Native dependencies follow: `PreludeAuth` on iOS and `so.prelude.android:auth-sdk` on Android.
- Bumps the iOS dependency to `PreludeAuth` `0.3.0` and the Android dependency to `so.prelude.android:auth-sdk:0.3.0` (the renamed native auth SDKs; behavior-equivalent to the matching `0.3.0` session-SDK releases).
- Bumps the Android signals SDK pin to `so.prelude.android:sdk:0.5.2` (was `0.5.0`).

## [0.3.0] - 2026-05-10

### Added
- `listSessions(options)` and `revokeSessions(target)` for managing the user's active sessions, with `PreludeRevokeTarget.all`, `.others`, `.mine`, and `.session(id)`. Revoking the current session also wipes local credentials.
- `sendStepUpOTP(challenge)` — caller-driven OTP delivery for step-up flows.
- `requestStepUp(scope, metadata)` accepts an optional `Map<String, String>` forwarded to the server's step-up audit hook (server caps: 5 keys, 12-char keys, 32-char values).
- `getActiveStepUp()` — read-only accessor for the most recent in-flight challenge so a UI can resume a step-up flow without threading the handle through its state.
- Anti-fraud signals: unauthenticated logins (start OTP, login with password, request step-up) now stamp a `dispatch_id` on the request body when an SDK key is configured. Keys live in the native manifest (`PreludeSDKKey` in `Info.plist`, `<meta-data android:name="so.prelude.sdk_key">` in `AndroidManifest.xml`); an optional `signalsKeyOverride` constructor argument covers runtime-fetched configuration. Absent configuration is a permissive no-op — `dispatch_id` is omitted and the rest of the flow is unchanged.
- New types: `PreludeSessionView`, `PreludeDeviceType`, `PreludeListSessionsOptions`, `PreludeListSessionsResponse`, `PreludeRevokeTarget`.

### Changed
- **Behavior change:** `requestStepUp` and `submitStepUpOTP` no longer auto-fire `POST /otp`. Callers must invoke `sendStepUpOTP(challenge)` explicitly when the next step is an OTP-delivery step.
- Bumps the iOS dependency to `PreludeAuth` `0.2.0` and the Android dependency to `so.prelude.android:auth-sdk:0.2.0`.

## [0.2.0] - 2026-04-30

### Added
- Android bridge: the full Dart API now works on Android alongside iOS.
- `PreludeFlutterAuthSdkPlugin` (Android) with per-handle native client cache and in-memory step-up challenge cache; the bearer challenge token never crosses the channel.

### Requirements
- Android API 26+
- iOS 15.1+

## [0.1.0] - 2026-04-30

Initial release. iOS-only; the Android bridge was wired up in `0.2.0`.

### Added
- Email OTP login: `startOTPLogin`, `resendOTP`, `checkOTP`.
- Email and password login: `loginWithPassword`.
- Password validation: `passwordCompliancy`, `validatePassword`.
- Session lifecycle: `refresh`, `logout`, `dispose`.
- Cached session readers: `getProfile`, `getAccessToken`.
- Typed errors for every documented failure case (invalid OTP, unauthorized, rate-limited, network, …).
