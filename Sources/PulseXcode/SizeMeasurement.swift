//
//  SizeMeasurement.swift
//  xcpulse
//

import Foundation
import PulseModel

/// Sizes of the apps written by a set of builds.
public struct SizeMeasurement: Sendable, Equatable {
    /// One snapshot per measured app, in the order of the builds.
    public var snapshots: [SizeSnapshot]
    /// Apps or products folders that could not be read, as "path: error".
    public var warnings: [String]
}

extension ProductsLocator {
    /// Measures the apps written by the comparable builds among `builds`.
    /// A failed measurement only adds a warning.
    public func measureSizes(of builds: [BuildRecord]) -> SizeMeasurement {
        var measurement = SizeMeasurement(snapshots: [], warnings: [])

        for build in builds where build.isComparableBuild {
            do {
                for app in try appsBuilt(by: build) {
                    do {
                        let info = try analyzer.analyze(appURL: app.appURL)
                        measurement.snapshots.append(
                            SizeSnapshot(
                                recordedAt: build.endedAt,
                                bundleID: info.bundleID,
                                version: info.version,
                                buildNumber: info.buildNumber,
                                source: .build,
                                configuration: app.configuration,
                                label: nil,
                                buildID: build.id,
                                components: info.components
                            ))
                    } catch {
                        measurement.warnings.append(
                            "\(app.appURL.path(percentEncoded: false)): \(error)")
                    }
                }
            } catch {
                measurement.warnings.append("\(build.derivedDataFolder): \(error)")
            }
        }

        return measurement
    }
}
