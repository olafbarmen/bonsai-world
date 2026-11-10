//
//  LibraryCatalogEvidence.swift
//  BonsaiCore
//
//  Shared Mac / iPhone policy: unread iCloud is not an empty library, and a
//  newly read catalog must not silently replace a fuller one.
//

import Foundation

/// How a package file was observed on disk / in iCloud.
public enum LibraryPackageFileReadState: Sendable, Equatable {
    case loaded(count: Int)
    /// Exists as a placeholder, timed out, or could not be decoded — not "empty".
    case notReadable
    case missing
}

/// What opening / adopting a tree catalog should do.
public enum LibraryCatalogOpenVerdict: Sendable, Equatable {
    /// Safe to treat as a brand-new empty library.
    case newEmpty
    /// Wait for iCloud / download — do not write.
    case wait
    /// Evidence of a real library, but Trees.json is missing or unread.
    case realLibraryUnresolved
    /// Loaded trees look like a wipe vs memory / stamp / lease — require grower choice.
    case requiresChoice(reason: LibraryCatalogChoiceReason)
    /// Catalog is consistent enough to use.
    case consistent
}

public enum LibraryCatalogChoiceReason: String, Sendable, Equatable {
    case incomingEmpty
    case incomingShrink
    case unreadWhileEvidence
}

/// Pure evidence + adoption rules (no file I/O).
public enum LibraryCatalogEvidence: Sendable {
    public struct Snapshot: Sendable, Equatable {
        public var treesFile: LibraryPackageFileReadState
        public var stampTreeCount: Int?
        public var zipTreeCount: Int?
        public var leaseTreeCount: Int?
        public var hasImagesCatalog: Bool
        public var hasYamadori: Bool
        public var hasWork: Bool
        public var hasCollections: Bool
        public var memoryTreeCount: Int

        public init(
            treesFile: LibraryPackageFileReadState,
            stampTreeCount: Int? = nil,
            zipTreeCount: Int? = nil,
            leaseTreeCount: Int? = nil,
            hasImagesCatalog: Bool = false,
            hasYamadori: Bool = false,
            hasWork: Bool = false,
            hasCollections: Bool = false,
            memoryTreeCount: Int = 0
        ) {
            self.treesFile = treesFile
            self.stampTreeCount = stampTreeCount
            self.zipTreeCount = zipTreeCount
            self.leaseTreeCount = leaseTreeCount
            self.hasImagesCatalog = hasImagesCatalog
            self.hasYamadori = hasYamadori
            self.hasWork = hasWork
            self.hasCollections = hasCollections
            self.memoryTreeCount = memoryTreeCount
        }

        public var hasGrowerEvidence: Bool {
            if hasImagesCatalog || hasYamadori || hasWork || hasCollections { return true }
            if (stampTreeCount ?? 0) > 0 { return true }
            if (zipTreeCount ?? 0) > 0 { return true }
            if (leaseTreeCount ?? 0) > 0 { return true }
            if memoryTreeCount > 0 { return true }
            return false
        }

        public var strongestKnownTreeCount: Int {
            [
                memoryTreeCount,
                stampTreeCount ?? 0,
                zipTreeCount ?? 0,
                leaseTreeCount ?? 0,
                {
                    if case .loaded(let count) = treesFile { return count }
                    return 0
                }()
            ].max() ?? 0
        }
    }

    /// Open / cold-start verdict from package evidence.
    public static func openVerdict(for snapshot: Snapshot) -> LibraryCatalogOpenVerdict {
        switch snapshot.treesFile {
        case .notReadable:
            return snapshot.hasGrowerEvidence ? .realLibraryUnresolved : .wait
        case .missing:
            if snapshot.hasGrowerEvidence { return .realLibraryUnresolved }
            return .newEmpty
        case .loaded(let count):
            if count == 0, snapshot.hasGrowerEvidence {
                return .requiresChoice(reason: .incomingEmpty)
            }
            if count == 0, snapshot.memoryTreeCount > 0 {
                return .requiresChoice(reason: .incomingEmpty)
            }
            if shouldRequireChoiceBeforeAdopting(
                incomingCount: count,
                baselineCount: snapshot.strongestKnownTreeCount
            ) {
                return .requiresChoice(reason: count == 0 ? .incomingEmpty : .incomingShrink)
            }
            return .consistent
        }
    }

    /// Whether a newly read catalog may replace what is already in memory / known on disk.
    /// Always false for empty-over-non-empty and for a large shrink — grower must choose.
    public static func shouldRequireChoiceBeforeAdopting(
        incomingCount: Int,
        baselineCount: Int,
        slack: Int = 2
    ) -> Bool {
        if baselineCount <= 0 { return false }
        if incomingCount == 0 { return true }
        if incomingCount + slack < baselineCount { return true }
        let lost = baselineCount - incomingCount
        if lost >= 5, incomingCount * 2 < baselineCount { return true }
        return false
    }

    /// Adopt only when the grower already confirmed, or the incoming catalog is not a wipe.
    public static func mayAdoptWithoutChoice(
        incomingCount: Int,
        baselineCount: Int
    ) -> Bool {
        !shouldRequireChoiceBeforeAdopting(incomingCount: incomingCount, baselineCount: baselineCount)
    }
}
