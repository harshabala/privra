import Foundation

/// One installed app. The matcher never looks up a name or a path, and it
/// never sends this anywhere.
public struct InstalledApp: Sendable, Equatable {
    public var bundleId: String
    public var version: String

    public init(bundleId: String, version: String) {
        self.bundleId = bundleId
        self.version = version
    }
}

/// One row from a catalog the caller already has. This type does not fetch.
public struct CatalogEntry: Sendable, Equatable {
    public var id: String
    public var bundleId: String
    public var affectedBelow: String
    public var rating: String
    public var ratingBasis: String
    public var source: String

    public init(
        id: String,
        bundleId: String,
        affectedBelow: String,
        rating: String,
        ratingBasis: String,
        source: String
    ) {
        self.id = id
        self.bundleId = bundleId
        self.affectedBelow = affectedBelow
        self.rating = rating
        self.ratingBasis = ratingBasis
        self.source = source
    }
}

public struct VulnerabilityFinding: Sendable, Equatable {
    public var entryId: String
    public var bundleId: String
    public var installedVersion: String
    public var rating: String
    public var ratingBasis: String
    public var source: String
}

public enum VulnerabilityMatcher {
    /// Match only. A finding exists when the bundle id is the same and the
    /// installed version is ordered and strictly below `affectedBelow`.
    /// An unknown app, an equal version, a newer version, or a version that
    /// is not a dotted number yields nothing. Nothing here is a claim about
    /// a published advisory.
    public static func match(installed: [InstalledApp], catalog: [CatalogEntry]) -> [VulnerabilityFinding] {
        var findings: [VulnerabilityFinding] = []
        for app in installed {
            for entry in catalog where entry.bundleId == app.bundleId {
                guard let installedParts = numericParts(app.version),
                      let limit = numericParts(entry.affectedBelow),
                      compare(installedParts, limit) == .orderedAscending
                else { continue }
                findings.append(VulnerabilityFinding(
                    entryId: entry.id,
                    bundleId: app.bundleId,
                    installedVersion: app.version,
                    rating: entry.rating,
                    ratingBasis: entry.ratingBasis,
                    source: entry.source
                ))
            }
        }
        return findings
    }

    private static func numericParts(_ version: String) -> [Int]? {
        let pieces = version.split(separator: ".", omittingEmptySubsequences: false)
        guard !pieces.isEmpty else { return nil }
        var parts: [Int] = []
        for piece in pieces {
            guard !piece.isEmpty, piece.allSatisfy(\.isNumber), piece == "0" || !piece.hasPrefix("0"), let value = Int(piece) else {
                return nil
            }
            parts.append(value)
        }
        return parts
    }

    private static func compare(_ lhs: [Int], _ rhs: [Int]) -> ComparisonResult {
        let count = max(lhs.count, rhs.count)
        for index in 0..<count {
            let left = index < lhs.count ? lhs[index] : 0
            let right = index < rhs.count ? rhs[index] : 0
            if left < right { return .orderedAscending }
            if left > right { return .orderedDescending }
        }
        return .orderedSame
    }
}
