import Foundation
import Network

/// Whether a cellular interface can carry traffic, checked before
/// silent verification. Prelude's `verifySilent` pins its request to
/// cellular, so without it (Wi-Fi-only device, mobile data off, the
/// simulator) the request only fails once its timeout expires.
enum CellularAvailability {
    /// Resolves from the first path update. When none arrives within
    /// `timeout`, answers `true` so the caller still tries.
    static func isAvailable(timeout: TimeInterval = 1.0) async -> Bool {
        await withCheckedContinuation { continuation in
            let queue = DispatchQueue(label: "so.prelude.flutterauthsdk.cellular-check")
            let monitor = NWPathMonitor(requiredInterfaceType: .cellular)
            var resumed = false // only touched on `queue`
            let finish: (Bool) -> Void = { available in
                guard !resumed else { return }
                resumed = true
                monitor.cancel()
                continuation.resume(returning: available)
            }
            monitor.pathUpdateHandler = { path in finish(path.status == .satisfied) }
            monitor.start(queue: queue)
            queue.asyncAfter(deadline: .now() + timeout) { finish(true) }
        }
    }
}
