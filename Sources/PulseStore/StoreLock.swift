//
//  StoreLock.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 27/12/2026.
//

import Darwin
import Foundation

/// Exclusive lock over a store directory, shared by every process writing to it.
public enum StoreLock {
    /// Creates `directory` if needed, opens `directory/store.lock` (`O_CREAT|O_RDWR`, 0o644), waits for
    /// `flock` `LOCK_EX`, runs `body`, then unlocks and closes. Not reentrant: nesting it deadlocks.
    public static func withExclusiveLock<T>(in directory: URL, _ body: () throws -> T) throws -> T {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let path = directory.appending(path: "store.lock").path(percentEncoded: false)

        let descriptor = open(path, O_CREAT | O_RDWR, 0o644)
        guard descriptor >= 0 else {
            throw StoreError.lockFailed(path: path, errno: errno)
        }
        defer { close(descriptor) }

        guard flock(descriptor, LOCK_EX) == 0 else {
            throw StoreError.lockFailed(path: path, errno: errno)
        }
        defer { flock(descriptor, LOCK_UN) }

        return try body()
    }
}
