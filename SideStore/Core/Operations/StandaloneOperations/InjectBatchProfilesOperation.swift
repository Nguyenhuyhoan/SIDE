//
//  InjectBatchProfilesOperation.swift
//  SideStore
//
//  Created by Magesh K on 14/09/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import Foundation
import CoreData
import SideSign
import Minimuxer

final class InjectBatchProfilesOperation: BaseStandaloneOperation<StandaloneOperationContext, Void>, @unchecked Sendable {
    static let failingBundleIDErrorKey = "SideStoreFailingBundleID"
    static let failingAppNameErrorKey = "SideStoreFailingAppName"
    static let errorDomain = "SideStore.ProfileInjectionError"

    private struct PreparedBatch: @unchecked Sendable {
        let batch: PendingProfileBatch
        let isSelf: Bool
        let uniquePayloads: [Data]
        let parsedProfiles: [(data: Data, profile: ALTProvisioningProfile)]
        let dbContext: NSManagedObjectContext
        let existingAppObjectID: NSManagedObjectID?
    }

    private struct CompletedInjectionRecord: @unchecked Sendable {
        let prepared: PreparedBatch
        let injectedDate: Date
    }

    let batches: [PendingProfileBatch]
    let skipCellularToggle: Bool
    let minimuxerAlreadyReady: Bool
    var onAppCompleted: (@Sendable (String) -> Void)?

    init(
        batches: [PendingProfileBatch],
        context: StandaloneOperationContext,
        skipCellularToggle: Bool = false,
        minimuxerAlreadyReady: Bool = false,
        onAppCompleted: (@Sendable (String) -> Void)? = nil
    ) throws {
        self.batches = batches
        self.skipCellularToggle = skipCellularToggle
        self.minimuxerAlreadyReady = minimuxerAlreadyReady
        self.onAppCompleted = onAppCompleted
        try super.init(context: context)
    }

    override func execute(parentProgress: Progress?) async throws {
        let startTime = CFAbsoluteTimeGetCurrent()
        self.debugLog("[InjectBatchProfilesOperation] execute() started")
        CellularRefreshManager.shared.isActivelyInjectingInBackground = true
        defer {
            CellularRefreshManager.shared.isActivelyInjectingInBackground = false
            let elapsed = CFAbsoluteTimeGetCurrent() - startTime
            self.debugLog("[InjectBatchProfilesOperation] execute() took: \(String(format: "%.3fs", elapsed))")
        }
        try await super.executePreconditionCheck(parentProgress: parentProgress)
        try Task.checkCancellation()

        guard !self.batches.isEmpty else {
            self.debugLog("[InjectBatchProfilesOperation] No pending profiles collected across batch, skipping")
            return
        }

        let sortedBatches = self.batches.sorted { b1, b2 in
            let isB1Self = Self.isSelfBundleID(b1.bundleID)
            let isB2Self = Self.isSelfBundleID(b2.bundleID)
            if isB1Self != isB2Self {
                return !isB1Self
            }
            return false
        }

        // Pre-parse toàn bộ profile trước khi tắt 4G để vòng tiêm loopback không bị khựng bởi CMS parsing hay ghi đĩa.
        let preparedBatches: [PreparedBatch] = sortedBatches.compactMap { batch in
            guard !batch.profiles.isEmpty else { return nil }
            var uniquePayloads: [Data] = []
            uniquePayloads.reserveCapacity(batch.profiles.count)
            var seenPayloads = Set<Data>()
            for data in batch.profiles where !data.isEmpty {
                if seenPayloads.insert(data).inserted {
                    uniquePayloads.append(data)
                }
            }
            guard !uniquePayloads.isEmpty else { return nil }

            var parsedProfiles: [(data: Data, profile: ALTProvisioningProfile)] = []
            parsedProfiles.reserveCapacity(uniquePayloads.count)
            for data in uniquePayloads {
                if let parsed = try? ALTProvisioningProfile(data: data) {
                    parsedProfiles.append((data: data, profile: parsed))
                }
            }

            return PreparedBatch(
                batch: batch,
                isSelf: Self.isSelfBundleID(batch.bundleID),
                uniquePayloads: uniquePayloads,
                parsedProfiles: parsedProfiles,
                dbContext: batch.app?.managedObjectContext ?? self.context.dbBackgroundContext,
                existingAppObjectID: batch.app?.objectID
            )
        }

        guard !preparedBatches.isEmpty else {
            self.debugLog("[InjectBatchProfilesOperation] No valid profile payloads to inject, skipping")
            return
        }

        self.debugLog("[InjectBatchProfilesOperation] Running zero-gap batch injection for \(preparedBatches.count) app(s)")

        let didTurnOffAndReset = self.skipCellularToggle
            ? false
            : await CellularRefreshManager.shared.turnOffDataIfNeeded()

        let isAutomated = AutomatedExecutionScope.hasActiveAutomatedSession
        var pendingDBRecords: [CompletedInjectionRecord] = []
        pendingDBRecords.reserveCapacity(preparedBatches.count)

        do {
            if !didTurnOffAndReset && !self.minimuxerAlreadyReady {
                var isReady = false
                if (try? await fetchUDID(forceLive: true)) != nil {
                    self.debugLog("[InjectBatchProfilesOperation] Minimuxer session already live; skipping redundant reset.")
                    isReady = true
                }

                if !isReady {
                    resetRemotePairingPortResolveThrottle()
                    await minimuxer.network.refreshEndpoint()
                    let firstTimeout: TimeInterval = isAutomated
                        ? OvernightRefreshBudgetClock.shared.clampedTimeout(ideal: 2.4, minimum: 1.3, reserveAfter: 3.5)
                        : 3.2
                    isReady = await CellularRefreshManager.shared.resetAndPrepareMinimuxer(timeout: firstTimeout)
                }

                if !isReady && (!isAutomated || OvernightRefreshBudgetClock.shared.hasAtLeast(4.0)) {
                    try Task.checkCancellation()
                    try? await Task.sleep(nanoseconds: 120_000_000)
                    try Task.checkCancellation()
                    resetRemotePairingPortResolveThrottle()
                    await minimuxer.network.refreshEndpoint()
                    let secondTimeout: TimeInterval = isAutomated
                        ? OvernightRefreshBudgetClock.shared.clampedTimeout(ideal: 2.0, minimum: 1.1, reserveAfter: 2.2)
                        : 2.6
                    isReady = await CellularRefreshManager.shared.resetAndPrepareMinimuxer(timeout: secondTimeout)
                }

                if !isReady {
                    try Task.checkCancellation()
                    do {
                        try await checkMinimuxerLiveReady()
                    } catch {
                        throw self.enrichMinimuxerConnectionError(error)
                    }
                }
            }

            let maxAttempts = 3

            for prepared in preparedBatches {
                try Task.checkCancellation()

                // Lưu DB một lần cho toàn bộ app khác trước khi chạm vào profile của chính SideStore.
                if prepared.isSelf && !pendingDBRecords.isEmpty {
                    await self.commitCompletedRecords(pendingDBRecords)
                    pendingDBRecords.removeAll(keepingCapacity: true)
                }

                let targetBundleID = prepared.batch.bundleID
                self.debugLog("[InjectBatchProfilesOperation] Installing \(prepared.uniquePayloads.count) profile(s) for \(targetBundleID)...")

                for profileData in prepared.uniquePayloads {
                    try Task.checkCancellation()

                    var lastError: Error?
                    for attempt in 1...maxAttempts {
                        try Task.checkCancellation()
                        do {
                            try await installProvisioningProfiles(profileData, allowInternalRetry: false)
                            lastError = nil
                            break
                        } catch {
                            if error is CancellationError || Task.isCancelled {
                                throw CancellationError()
                            }
                            lastError = error
                            self.debugLog("[InjectBatchProfilesOperation] Attempt \(attempt)/\(maxAttempts) failed for \(targetBundleID): \(error)")

                            if Self.isNonRetriableInjectionError(error) {
                                break
                            }
                            if isAutomated && !OvernightRefreshBudgetClock.shared.hasAtLeast(3.0) {
                                self.debugLog("[InjectBatchProfilesOperation] Stopping retry early to preserve real error before overnight watchdog.")
                                break
                            }

                            if attempt < maxAttempts {
                                let backoffNanoseconds: UInt64 = (attempt == 1) ? 140_000_000 : 260_000_000
                                try? await Task.sleep(nanoseconds: backoffNanoseconds)
                                try Task.checkCancellation()

                                resetRemotePairingPortResolveThrottle()
                                await minimuxer.network.refreshEndpoint()
                                let retryTimeout: TimeInterval = isAutomated
                                    ? OvernightRefreshBudgetClock.shared.clampedTimeout(ideal: 1.8, minimum: 1.0, reserveAfter: 1.6)
                                    : 2.5
                                _ = await CellularRefreshManager.shared.resetAndPrepareMinimuxer(timeout: retryTimeout)
                            }
                        }
                    }

                    if let error = lastError {
                        let resolvedAppName = await self.resolveAppName(
                            bundleID: targetBundleID,
                            existingObjectID: prepared.existingAppObjectID,
                            in: prepared.dbContext
                        )
                        throw self.enrichAppInjectionError(
                            error,
                            bundleID: targetBundleID,
                            appName: resolvedAppName
                        )
                    }
                }

                pendingDBRecords.append(
                    CompletedInjectionRecord(prepared: prepared, injectedDate: Date())
                )
                self.onAppCompleted?(targetBundleID)
                self.debugLog("[InjectBatchProfilesOperation] Successfully injected \(targetBundleID)")
            }

            if !pendingDBRecords.isEmpty {
                await self.commitCompletedRecords(pendingDBRecords)
                pendingDBRecords.removeAll()
            }

            if !self.skipCellularToggle {
                await CellularRefreshManager.shared.turnOnDataIfNeeded()
            }
        } catch {
            if !pendingDBRecords.isEmpty {
                await self.commitCompletedRecords(pendingDBRecords)
                pendingDBRecords.removeAll()
            }
            if !self.skipCellularToggle {
                await CellularRefreshManager.shared.turnOnDataIfNeeded()
            }
            throw error
        }

        self.debugLog("[InjectBatchProfilesOperation] Batch profile injection completed for all \(preparedBatches.count) app(s)")
        self.setProgress(100)
    }

    private static func isSelfBundleID(_ bundleID: String) -> Bool {
        bundleID == StoreApp.altstoreAppID || bundleID.isAltStoreAppID || bundleID == Bundle.main.bundleIdentifier
    }

    private func commitCompletedRecords(_ records: [CompletedInjectionRecord]) async {
        guard !records.isEmpty else { return }

        var groupedContexts: [NSManagedObjectContext] = []
        var groupedRecords: [ObjectIdentifier: [CompletedInjectionRecord]] = [:]

        for record in records {
            let ctxID = ObjectIdentifier(record.prepared.dbContext)
            if groupedRecords[ctxID] == nil {
                groupedContexts.append(record.prepared.dbContext)
            }
            groupedRecords[ctxID, default: []].append(record)
        }

        for dbContext in groupedContexts {
            guard let ctxRecords = groupedRecords[ObjectIdentifier(dbContext)], !ctxRecords.isEmpty else { continue }
            await dbContext.perform {
                if (dbContext.mergePolicy as AnyObject) === (NSErrorMergePolicy as AnyObject) {
                    dbContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
                }

                for record in ctxRecords {
                    let prepared = record.prepared
                    let targetBundleID = prepared.batch.bundleID

                    let appToUpdate: InstalledApp?
                    if let objectID = prepared.existingAppObjectID,
                       let existingApp = try? dbContext.existingObject(with: objectID) as? InstalledApp {
                        appToUpdate = existingApp
                    } else {
                        let exactResignedPredicate = NSPredicate(
                            format: "%K == %@",
                            #keyPath(InstalledApp.resignedBundleIdentifier), targetBundleID
                        )
                        let fallbackPredicate = NSPredicate(
                            format: "%K == %@",
                            #keyPath(InstalledApp.bundleIdentifier), targetBundleID
                        )
                        appToUpdate = InstalledApp.first(satisfying: exactResignedPredicate, in: dbContext)
                            ?? InstalledApp.first(satisfying: fallbackPredicate, in: dbContext)
                    }

                    guard let installedApp = appToUpdate else { continue }

                    if let mainProfile = prepared.parsedProfiles.first?.profile {
                        installedApp.update(provisioningProfile: mainProfile)
                        installedApp.refreshedDate = record.injectedDate
                        installedApp.expirationDate = mainProfile.expirationDate
                    }

                    if prepared.parsedProfiles.count > 1 {
                        var byAppIdentifierSuffix: [String: ALTProvisioningProfile] = [:]
                        for item in prepared.parsedProfiles.dropFirst() {
                            if let appID = Self.extractBundleIDFromMobileProvision(item.data) {
                                byAppIdentifierSuffix[appID] = item.profile
                            }
                        }
                        for installedExtension in installedApp.appExtensions {
                            if let extProfile = byAppIdentifierSuffix[installedExtension.bundleIdentifier] {
                                installedExtension.update(provisioningProfile: extProfile)
                            }
                        }
                    }

                    if let certStatus = prepared.batch.certStatus {
                        installedApp.certificateStatus = certStatus
                    }
                }

                if dbContext.hasChanges {
                    do {
                        try dbContext.save()
                    } catch {
                        self.debugLog("[InjectBatchProfilesOperation] Failed to batch-save DB for \(ctxRecords.count) app(s): \(error)")
                    }
                }
            }
        }
    }

    private func resolveAppName(
        bundleID: String,
        existingObjectID: NSManagedObjectID?,
        in dbContext: NSManagedObjectContext
    ) async -> String? {
        await dbContext.perform {
            let app: InstalledApp?
            if let objectID = existingObjectID,
               let existing = try? dbContext.existingObject(with: objectID) as? InstalledApp {
                app = existing
            } else {
                let exactResignedPredicate = NSPredicate(
                    format: "%K == %@",
                    #keyPath(InstalledApp.resignedBundleIdentifier), bundleID
                )
                let fallbackPredicate = NSPredicate(
                    format: "%K == %@",
                    #keyPath(InstalledApp.bundleIdentifier), bundleID
                )
                app = InstalledApp.first(satisfying: exactResignedPredicate, in: dbContext)
                    ?? InstalledApp.first(satisfying: fallbackPredicate, in: dbContext)
            }
            let rawName = (app?.value(forKey: "name") as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return (rawName?.isEmpty == false) ? rawName : nil
        }
    }

    private func enrichMinimuxerConnectionError(_ underlying: Error) -> NSError {
        let nsError = underlying as NSError
        let domain = nsError.domain.isEmpty ? Self.errorDomain : nsError.domain
        let code = (nsError.code == 0) ? 2001 : nsError.code
        let detail = nsError.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)

        let description: String
        if detail.isEmpty {
            description = "Không thể kết nối với thiết bị qua LocalDevVPN."
        } else {
            description = "Không thể kết nối với thiết bị qua LocalDevVPN (\(detail))."
        }

        let userInfo: [String: Any] = [
            NSLocalizedFailureErrorKey: "Failed to Refresh Apps",
            NSLocalizedDescriptionKey: description,
            NSLocalizedRecoverySuggestionErrorKey: "Hãy đảm bảo LocalDevVPN (hoặc StosVPN) đã bật kết nối và tệp ghép đôi (Pairing file) vẫn còn hợp lệ."
        ]
        return NSError(domain: domain, code: code, userInfo: userInfo)
    }

    private func enrichAppInjectionError(
        _ underlying: Error,
        bundleID: String,
        appName: String?
    ) -> NSError {
        let nsError = underlying as NSError
        let domain = nsError.domain.isEmpty ? Self.errorDomain : nsError.domain
        let code = (nsError.code == 0) ? 2004 : nsError.code
        let displayName = appName ?? bundleID
        let rawDetail = nsError.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)

        let description: String
        if rawDetail.isEmpty {
            description = "Không thể tiêm chứng chỉ gia hạn cho ứng dụng \"\(displayName)\"."
        } else {
            description = "Không thể tiêm chứng chỉ gia hạn cho \"\(displayName)\": \(rawDetail)"
        }

        var userInfo: [String: Any] = [
            Self.failingBundleIDErrorKey: bundleID,
            NSLocalizedFailureErrorKey: "Failed to Refresh \(displayName)",
            NSLocalizedDescriptionKey: description,
            NSLocalizedRecoverySuggestionErrorKey: "Hãy kiểm tra kết nối LocalDevVPN và đảm bảo tệp ghép đôi (Pairing file) chưa hết hạn."
        ]
        if let appName, !appName.isEmpty {
            userInfo[Self.failingAppNameErrorKey] = appName
        }
        return NSError(domain: domain, code: code, userInfo: userInfo)
    }

    private static func extractBundleIDFromMobileProvision(_ data: Data) -> String? {
        let startMarker = Data("<plist".utf8)
        let endMarker = Data("</plist>".utf8)
        guard let startRange = data.range(of: startMarker),
              let endRange = data.range(of: endMarker, in: startRange.lowerBound..<data.endIndex) else {
            return nil
        }
        let slice = Data(data[startRange.lowerBound..<endRange.upperBound])
        guard let plist = (try? PropertyListSerialization.propertyList(from: slice, options: [], format: nil)) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let fullAppID = entitlements["application-identifier"] as? String,
              let dotIndex = fullAppID.firstIndex(of: ".") else {
            return nil
        }
        let bundleID = String(fullAppID[fullAppID.index(after: dotIndex)...])
        return bundleID.isEmpty ? nil : bundleID
    }

    private static func isNonRetriableInjectionError(_ error: Error) -> Bool {
        if let opErr = error as? OperationError {
            switch opErr {
            case .invalidPairingFile, .pairingNotComplete, .invalidVPN:
                return true
            default:
                break
            }
        }
        if let minErr = error as? MinimuxerError {
            switch minErr {
            case .invalidPairing, .pairingNotLoaded, .invalidVPN:
                return true
            default:
                break
            }
        }
        return false
    }
}
