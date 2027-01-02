//
//  DerivedDataWatcher.swift
//  xcpulse
//

import CoreServices
import Foundation
import PulseXcode

/// Watches DerivedData with FSEvents for builds that Xcode finishes.
enum DerivedDataWatcher {
    private final class Listener {
        let continuation: AsyncStream<Void>.Continuation

        init(_ continuation: AsyncStream<Void>.Continuation) {
            self.continuation = continuation
        }
    }

    /// Yields when a build manifest under `root` changes. Changes within `latency` seconds of
    /// each other arrive as one element, as do those not consumed yet.
    static func changes(root: URL, latency: TimeInterval = 1) -> AsyncStream<Void> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            // The stream owns the listener and releases it with itself.
            var context = FSEventStreamContext(
                version: 0,
                info: Unmanaged.passRetained(Listener(continuation)).toOpaque(),
                retain: nil,
                release: { info in
                    if let info { Unmanaged<Listener>.fromOpaque(info).release() }
                },
                copyDescription: nil)

            let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
                guard let info else { return }
                let paths = Unmanaged<CFArray>.fromOpaque(paths).takeUnretainedValue()
                let changed = (paths as? [String]) ?? []
                // After dropping events FSEvents cannot tell what changed.
                let dropped = (0..<count).contains {
                    flags[$0] & UInt32(kFSEventStreamEventFlagMustScanSubDirs) != 0
                }
                if dropped || changed.contains(where: DerivedDataScanner.isBuildManifest) {
                    Unmanaged<Listener>.fromOpaque(info).takeUnretainedValue().continuation.yield()
                }
            }

            guard
                let stream = FSEventStreamCreate(
                    nil, callback, &context,
                    [root.path(percentEncoded: false)] as CFArray,
                    FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
                    latency,
                    FSEventStreamCreateFlags(
                        kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes))
            else {
                continuation.finish()
                return
            }
            FSEventStreamSetDispatchQueue(stream, DispatchQueue(label: "xcpulse.derived-data"))
            FSEventStreamStart(stream)

            // Only used again here, once, to tear the stream down.
            nonisolated(unsafe) let running = stream
            continuation.onTermination = { _ in
                FSEventStreamStop(running)
                FSEventStreamInvalidate(running)
                FSEventStreamRelease(running)
            }
        }
    }
}
