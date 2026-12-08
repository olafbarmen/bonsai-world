//
//  LibraryCloudRecordSystemFieldsStore.swift
//  BonsaiCore
//
//  Persists CKRecord system fields (change tag) so re-saves do not fail with
//  serverRecordChanged. One file under Application Support.
//
//  Memory updates are cheap; disk writes are coalesced on a background queue so
//  CKSyncEngine event storms do not block the main thread (beach ball).
//

import CloudKit
import Foundation

final class LibraryCloudRecordSystemFieldsStore: @unchecked Sendable {
    private let fileURL: URL
    private let lock = NSLock()
    private var fieldsByRecordName: [String: Data]
    private var isDirty = false
    private var persistGeneration = 0
    private let persistQueue = DispatchQueue(
        label: "no.olafbarmen.BonsaiWorld.cloudKit.systemFields",
        qos: .utility
    )

    init(fileManager: FileManager = .default) {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let folder = support.appendingPathComponent("Bonsai World CloudKit", isDirectory: true)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("RecordSystemFields.json", isDirectory: false)
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([String: Data].self, from: data) {
            fieldsByRecordName = decoded
        } else {
            fieldsByRecordName = [:]
        }
    }

    func hasSystemFields(recordName: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return fieldsByRecordName[recordName] != nil
    }

    func knownRecordNames() -> Set<String> {
        lock.lock()
        defer { lock.unlock() }
        return Set(fieldsByRecordName.keys)
    }

    /// Restores a CKRecord with server change tag, or nil when never saved.
    func record(recordType: CKRecord.RecordType, recordID: CKRecord.ID) -> CKRecord? {
        lock.lock()
        let data = fieldsByRecordName[recordID.recordName]
        lock.unlock()
        guard let data else { return nil }
        do {
            let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
            unarchiver.requiresSecureCoding = true
            guard let record = CKRecord(coder: unarchiver) else { return nil }
            unarchiver.finishDecoding()
            return record
        } catch {
            return nil
        }
    }

    func save(record: CKRecord) {
        let archiver = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: archiver)
        archiver.finishEncoding()
        let encoded = archiver.encodedData
        lock.lock()
        fieldsByRecordName[record.recordID.recordName] = encoded
        isDirty = true
        lock.unlock()
        schedulePersist()
    }

    func remove(recordName: String) {
        lock.lock()
        fieldsByRecordName.removeValue(forKey: recordName)
        isDirty = true
        lock.unlock()
        schedulePersist()
    }

    /// Writes any pending snapshot immediately (still off the calling thread).
    func flush() {
        schedulePersist(delay: 0)
    }

    private func schedulePersist(delay: TimeInterval = 0.35) {
        lock.lock()
        persistGeneration += 1
        let generation = persistGeneration
        lock.unlock()

        persistQueue.async { [weak self] in
            guard let self else { return }
            if delay > 0 {
                Thread.sleep(forTimeInterval: delay)
            }
            self.lock.lock()
            guard generation == self.persistGeneration, self.isDirty else {
                self.lock.unlock()
                return
            }
            let snapshot = self.fieldsByRecordName
            self.isDirty = false
            self.lock.unlock()
            self.persist(snapshot)
        }
    }

    private func persist(_ snapshot: [String: Data]) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
