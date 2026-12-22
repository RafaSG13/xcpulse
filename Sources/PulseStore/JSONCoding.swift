//
//  JSONCoding.swift
//  xcpulse
//
//  Created by Rafael Serrano Gamarra on 22/12/2026.
//

import Foundation

/// Shared JSON configuration: camelCase keys, ISO 8601 dates with fractional seconds.
public enum JSONCoding {
    /// Encoder with sorted keys and ISO 8601 dates (fractional seconds, UTC).
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, enc in
            var container = enc.singleValueContainer()
            try container.encode(
                date.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
        }
        return encoder
    }

    /// Decoder reading the dates written by ``encoder()``.
    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { dec in
            let string = try dec.singleValueContainer().decode(String.self)
            return try Date(
                string, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
        }
        return decoder
    }
}
