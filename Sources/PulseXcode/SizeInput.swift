//
//  SizeInput.swift
//  xcpulse
//

import Foundation
import PulseSystem

/// The things whose size can be measured: an `.app`, an `.ipa` or an `.xcarchive`.
public enum SizeInput {
    /// Resolves the .app for `url` and calls body with it; temporary files (ipa) are removed afterwards.
    ///
    /// The URL passed to `body` is only valid until `body` returns.
    /// Throws `XcodeError` if `url` has another extension, does not contain exactly one app,
    /// or is an `.ipa` that cannot be unzipped.
    public static func withApp<T>(
        at url: URL,
        runner: some CommandRunning = ProcessRunner(),
        _ body: (URL) throws -> T
    ) throws -> T {
        switch url.pathExtension.lowercased() {
        case "app":
            return try body(url)
        case "xcarchive":
            let applications = url.appending(
                path: "Products/Applications", directoryHint: .isDirectory)
            return try body(singleApp(in: applications, input: url))
        case "ipa":
            let unzipped = FileManager.default.temporaryDirectory
                .appending(path: "xcpulse-\(UUID().uuidString)", directoryHint: .isDirectory)
            defer { try? FileManager.default.removeItem(at: unzipped) }

            let result = try runner.run(
                "/usr/bin/ditto",
                ["-x", "-k", url.path(percentEncoded: false), unzipped.path(percentEncoded: false)]
            )
            guard result.status == 0 else {
                throw XcodeError.unzipFailed(
                    path: url.path(percentEncoded: false),
                    reason: result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
            let payload = unzipped.appending(path: "Payload", directoryHint: .isDirectory)
            return try body(singleApp(in: payload, input: url))
        default:
            throw XcodeError.unsupportedInput(path: url.path(percentEncoded: false))
        }
    }

    /// The only `.app` in `directory`; errors name `input`, the path the user gave.
    private static func singleApp(in directory: URL, input: URL) throws -> URL {
        let inputPath = input.path(percentEncoded: false)
        let directoryPath = directory.path(percentEncoded: false)
        guard FileManager.default.fileExists(atPath: directoryPath) else {
            throw XcodeError.appNotFound(path: inputPath)
        }

        let apps = try FileManager.default.contentsOfDirectory(atPath: directoryPath)
            .filter { $0.hasSuffix(".app") }
        guard let app = apps.first else { throw XcodeError.appNotFound(path: inputPath) }
        guard apps.count == 1 else { throw XcodeError.multipleApps(path: inputPath) }
        return directory.appending(path: app, directoryHint: .isDirectory)
    }
}
