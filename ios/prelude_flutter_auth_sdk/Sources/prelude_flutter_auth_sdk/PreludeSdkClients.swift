import Foundation

// SPM builds apple-sdk as its own `Prelude` module; CocoaPods compiles it into this one.
#if SWIFT_PACKAGE
import Prelude
#endif

/// The signals SDK key: the Dart override when set, else `PreludeSDKKey`
/// in the app's Info.plist. `nil` when neither is set.
func resolveSignalsSDKKey(keyOverride: String?) -> String? {
    if let keyOverride, !keyOverride.isEmpty { return keyOverride }
    let plistValue = Bundle.main.object(forInfoDictionaryKey: "PreludeSDKKey") as? String
    return (plistValue?.isEmpty == false) ? plistValue : nil
}

/// Native `Prelude` clients keyed by SDK key, for the
/// `dispatchSignals` and `verifySilent` method-channel calls.
///
/// Each client declares silent verification as implemented, so
/// Prelude may answer a verification created with this device's
/// Dispatch ID with `method: "silent"`.
final class PreludeSdkClients: @unchecked Sendable {
    private var clients: [String: Prelude] = [:]
    private let queue = DispatchQueue(label: "so.prelude.flutterauthsdk.sdk-clients")

    func client(for sdkKey: String) -> Prelude {
        queue.sync {
            if let existing = clients[sdkKey] {
                return existing
            }
            let created = Prelude(
                Configuration(sdkKey: sdkKey, implementedFeatures: [.silentVerification])
            )
            clients[sdkKey] = created
            return created
        }
    }

    func dispatchSignals(sdkKey: String) async throws -> String {
        try await client(for: sdkKey).dispatchSignals()
    }

    func verifySilent(sdkKey: String, url: URL, timeout: TimeInterval) async throws -> String {
        try await client(for: sdkKey).verifySilent(url: url, timeout: timeout)
    }
}
