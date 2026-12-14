import 'platform_interface.dart';

/// Prelude anti-fraud signals and silent verification, outside any
/// auth flow.
///
/// `PreludeAuthClient` already dispatches signals inside its own
/// login calls. Use [dispatch] when the OTP is sent by your own
/// backend instead: send the returned Dispatch ID with that request
/// so Prelude can match the phone number to this device's signals.
abstract final class PreludeSignals {
  /// Collect and send this device's signals to Prelude, and return
  /// the Dispatch ID (a UUID).
  ///
  /// Returns `null` when no signals SDK key is configured. The key
  /// comes from [signalsKeyOverride] when non-empty, otherwise from
  /// the platform manifest: `PreludeSDKKey` in `Info.plist` on iOS,
  /// `<meta-data android:name="so.prelude.sdk_key">` on Android.
  ///
  /// Throws a `PreludeAuthException` when the dispatch fails.
  static Future<String?> dispatch({String? signalsKeyOverride}) {
    return PreludeAuthClientPlatform.instance.dispatchSignals(
      signalsKeyOverride: signalsKeyOverride,
    );
  }

  /// Run Prelude silent verification: open [requestUrl] over the
  /// cellular network and return the code to check on your backend.
  ///
  /// [requestUrl] is `silent.request_url` from a Prelude verification
  /// your backend created with this device's Dispatch ID. Silent
  /// verification only works on cellular data, and only for some
  /// carriers; on failure, have your backend send the code by SMS.
  ///
  /// Throws a `NoCellularNetworkException` right away when the device
  /// has no mobile data, and a `PreludeAuthException` when the check
  /// fails or no signals SDK key is configured.
  static Future<String> verifySilent(
    String requestUrl, {
    String? signalsKeyOverride,
    Duration timeout = const Duration(seconds: 20),
  }) {
    return PreludeAuthClientPlatform.instance.verifySilent(
      requestUrl: requestUrl,
      signalsKeyOverride: signalsKeyOverride,
      timeout: timeout,
    );
  }
}
