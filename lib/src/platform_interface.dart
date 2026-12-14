import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'method_channel.dart';
import 'types/endpoint.dart';
import 'types/migrate.dart';
import 'types/oauth.dart';
import 'types/otp.dart';
import 'types/passkey.dart';
import 'types/password.dart';
import 'types/profile.dart';
import 'types/redacted_string.dart';
import 'types/sessions.dart';
import 'types/step_up.dart';
import 'types/user.dart';

/// Platform interface for [PreludeAuthClient].
///
/// Concrete implementations extend this class. Tests substitute a
/// mock by assigning to [instance]; `verifyToken` keeps rogue
/// subclasses out.
///
/// Every method takes the calling client's `handle` plus its config
/// snapshot; the native plugin keeps one client per handle.
abstract class PreludeAuthClientPlatform extends PlatformInterface {
  PreludeAuthClientPlatform() : super(token: _token);

  static final Object _token = Object();

  static PreludeAuthClientPlatform _instance =
      MethodChannelPreludeAuthClient();

  static PreludeAuthClientPlatform get instance => _instance;

  static set instance(PreludeAuthClientPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Native SDK platform version. Smoke-test for the channel.
  Future<String?> getPlatformVersion();

  // ------------------------------------------------------------
  // Lifecycle
  // ------------------------------------------------------------

  /// Release native state owned by [handle]. After this returns
  /// any further call with [handle] re-creates the native client
  /// from scratch.
  Future<void> dispose({required String handle});

  // ------------------------------------------------------------
  // OTP
  // ------------------------------------------------------------

  Future<void> startOTPLogin({
    required String handle,
    required ClientConfig config,
    required StartOTPLoginOptions options,
  });

  Future<void> resendOTP({
    required String handle,
    required ClientConfig config,
  });

  Future<PreludeUser> checkOTP({
    required String handle,
    required ClientConfig config,
    required String code,
  });

  // ------------------------------------------------------------
  // Password
  // ------------------------------------------------------------

  Future<PreludeUser> loginWithPassword({
    required String handle,
    required ClientConfig config,
    required LoginWithPasswordOptions options,
  });

  Future<PreludePasswordCompliancy> passwordCompliancy({
    required String handle,
    required ClientConfig config,
  });

  // No `validatePassword` here: classification runs in Dart via
  // [PreludeAuthClient.validate].

  Future<void> changePassword({
    required String handle,
    required ClientConfig config,
    required RedactedString newPassword,
  });

  Future<bool> canChangePassword({
    required String handle,
    required ClientConfig config,
  });

  // ------------------------------------------------------------
  // Migration
  // ------------------------------------------------------------

  Future<PreludeUser> migrate({
    required String handle,
    required ClientConfig config,
    required MigrateOptions options,
  });

  // ------------------------------------------------------------
  // Social / OAuth login
  // ------------------------------------------------------------

  Future<FinalizeOAuthLoginResult> loginWithOAuth({
    required String handle,
    required ClientConfig config,
    required OAuthLoginOptions options,
  });

  Future<Uri> initiateOAuthLogin({
    required String handle,
    required ClientConfig config,
    required InitiateOAuthLoginOptions options,
  });

  Future<FinalizeOAuthLoginResult> finalizeOAuthLogin({
    required String handle,
    required ClientConfig config,
    required String challengeToken,
  });

  Future<PreludeUser> checkOAuthEmailOTP({
    required String handle,
    required ClientConfig config,
    required OAuthEmailChallenge challenge,
    required String code,
  });

  // ------------------------------------------------------------
  // Refresh / logout / invalidate
  // ------------------------------------------------------------

  Future<PreludeUser> refresh({
    required String handle,
    required ClientConfig config,
  });

  Future<void> logout({required String handle, required ClientConfig config});

  Future<void> invalidateSession({
    required String handle,
    required ClientConfig config,
  });

  Future<void> resetDeviceKey({
    required String handle,
    required ClientConfig config,
  });

  // ------------------------------------------------------------
  // Manage sessions (list / revoke)
  // ------------------------------------------------------------

  Future<PreludeListSessionsResponse> listSessions({
    required String handle,
    required ClientConfig config,
    required PreludeListSessionsOptions options,
  });

  Future<void> revokeSessions({
    required String handle,
    required ClientConfig config,
    required PreludeRevokeTarget target,
  });

  // ------------------------------------------------------------
  // Step-up
  // ------------------------------------------------------------

  Future<StepUpChallenge> requestStepUp({
    required String handle,
    required ClientConfig config,
    required String scope,
    Map<String, String>? metadata,
  });

  Future<void> sendStepUpOTP({
    required String handle,
    required ClientConfig config,
    required StepUpChallenge challenge,
  });

  Future<StepUpChallenge?> submitStepUpOTP({
    required String handle,
    required ClientConfig config,
    required StepUpChallenge challenge,
    required String code,
  });

  Future<StepUpChallenge?> getActiveStepUp({
    required String handle,
    required ClientConfig config,
  });

  Future<StepUpChallenge?> continueStepUpWithPasskey({
    required String handle,
    required ClientConfig config,
    required StepUpChallenge challenge,
  });

  // ------------------------------------------------------------
  // Passkey
  // ------------------------------------------------------------

  Future<PasskeyRegistrationResult> registerPasskey({
    required String handle,
    required ClientConfig config,
    required RegisterPasskeyOptions options,
  });

  Future<PreludeUser> loginWithPasskey({
    required String handle,
    required ClientConfig config,
    required PasskeyLoginOptions options,
  });

  Future<List<PreludePasskeyCredential>> listPasskeys({
    required String handle,
    required ClientConfig config,
  });

  Future<void> renamePasskey({
    required String handle,
    required ClientConfig config,
    required String credentialID,
    required String nickname,
  });

  Future<void> deletePasskey({
    required String handle,
    required ClientConfig config,
    required String credentialID,
  });

  // ------------------------------------------------------------
  // Cached session readers
  // ------------------------------------------------------------

  Future<PreludeProfile?> getProfile({
    required String handle,
    required ClientConfig config,
  });

  Future<String?> getSessionID({
    required String handle,
    required ClientConfig config,
  });

  Future<String?> getAccessToken({
    required String handle,
    required ClientConfig config,
  });

  Future<DateTime?> getAccessTokenExpiresAt({
    required String handle,
    required ClientConfig config,
  });

  // ------------------------------------------------------------
  // Signals
  // ------------------------------------------------------------

  /// Dispatch the device signals to Prelude and return the
  /// Dispatch ID, or `null` when no signals SDK key is configured.
  /// Needs no client handle: signals are per app, not per session.
  ///
  /// Not abstract so existing subclasses keep compiling.
  Future<String?> dispatchSignals({String? signalsKeyOverride}) {
    throw UnimplementedError('dispatchSignals() has not been implemented.');
  }

  /// Run Prelude silent verification against [requestUrl] and return
  /// the code to check on the backend.
  ///
  /// Not abstract so existing subclasses keep compiling.
  Future<String> verifySilent({
    required String requestUrl,
    String? signalsKeyOverride,
    Duration timeout = const Duration(seconds: 20),
  }) {
    throw UnimplementedError('verifySilent() has not been implemented.');
  }
}

/// Snapshot of the [PreludeAuthClient] constructor args, sent with every
/// call so the native plugin can construct the client on first use.
class ClientConfig {
  const ClientConfig({
    required this.endpoint,
    required this.hostOverride,
    required this.timeoutSeconds,
    required this.allowInsecureTLS,
    this.signalsKeyOverride,
  });

  final Endpoint endpoint;
  final String? hostOverride;
  final double timeoutSeconds;
  final bool allowInsecureTLS;

  /// Optional Prelude signals SDK key. When non-null, the native
  /// plugin uses this in place of the platform-manifest entry
  /// (`PreludeSDKKey` on iOS, `so.prelude.sdk_key` on Android).
  final String? signalsKeyOverride;

  Map<String, Object?> toJson() => {
    'endpoint': endpoint.toJson(),
    'hostOverride': hostOverride,
    'timeoutSeconds': timeoutSeconds,
    'allowInsecureTLS': allowInsecureTLS,
    'signalsKeyOverride': signalsKeyOverride,
  };
}
