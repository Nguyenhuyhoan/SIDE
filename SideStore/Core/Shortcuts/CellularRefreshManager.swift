//
//  CellularRefreshManager.swift
//  SideStore
//
//  Created by Magesh K on 4/9/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import Foundation
import UIKit
import Darwin
import Minimuxer

private struct PersistedProfileBatch: Codable {
    let bundleID: String
    let profiles: [Data]
    let timestamp: TimeInterval
}


private final class ShortcutTransitionTracker: @unchecked Sendable {
    private let lock = NSLock()
    private var _didResignActive = false
    private var _didBecomeActiveAfterResign = false
    private var observers: [NSObjectProtocol] = []

    var didResignActive: Bool { lock.withLock { _didResignActive } }
    var didBecomeActiveAfterResign: Bool { lock.withLock { _didBecomeActiveAfterResign } }

    @MainActor
    func start() {
        let nc = NotificationCenter.default
        let resignObs = nc.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.lock.withLock { self?._didResignActive = true }
        }
        let activeObs = nc.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.lock.withLock {
                if self._didResignActive {
                    self._didBecomeActiveAfterResign = true
                }
            }
        }
        self.observers = [resignObs, activeObs]
    }

    @MainActor
    func stop() {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
    }
}

public final class CellularRefreshManager: @unchecked Sendable {
    public static let shared = CellularRefreshManager()

    private let lock = NSLock()
    private var cachedDidTurnOffData = false
    private var didTurnOffData: Bool {
        get { lock.withLock { cachedDidTurnOffData } }
        set { lock.withLock { cachedDidTurnOffData = newValue } }
    }

    private var cachedShortcutMode = false
    public var isShortcutTwoStageMode: Bool {
        get { lock.withLock { cachedShortcutMode } }
        set { lock.withLock { cachedShortcutMode = newValue } }
    }

    private var cachedActivelyInjectingInBackground = false
    public var isActivelyInjectingInBackground: Bool {
        get { lock.withLock { cachedActivelyInjectingInBackground } }
        set { lock.withLock { cachedActivelyInjectingInBackground = newValue } }
    }

    private let diskQueue = DispatchQueue(label: "com.sidestore.cellular.stagedBatches.disk")
    private var inMemoryStagedSnapshot: (batches: [PendingProfileBatch], timestamp: TimeInterval)?

    private var stagedBatchesFileURL: URL {
        let fm = FileManager.default
        let baseDir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.urls(for: .cachesDirectory, in: .userDomainMask).first
        if let dir = baseDir {
            if !fm.fileExists(atPath: dir.path) {
                try? fm.createDirectory(
                    at: dir,
                    withIntermediateDirectories: true,
                    attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
                )
            }
            return dir.appendingPathComponent("cellular_staged_batches.plist")
        }
        return fm.temporaryDirectory.appendingPathComponent("cellular_staged_batches.plist")
    }

    private var legacyStagedBatchesFileURLs: [URL] {
        guard let cachesDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return []
        }
        return [
            cachesDir.appendingPathComponent("cellular_staged_batches.json"),
            cachesDir.appendingPathComponent("SideStore.ShortcutStage1Batches.plist")
        ]
    }

    public var hasRecentStagedBatches: Bool {
        !stagedBatches.isEmpty
    }

    internal var stagedBatches: [PendingProfileBatch] {
        get {
            let now = Date().timeIntervalSince1970
            let maxAge: TimeInterval = 600

            if let cached: [PendingProfileBatch] = lock.withLock({
                guard let mem = inMemoryStagedSnapshot else { return nil }
                if (now - mem.timestamp) <= maxAge {
                    return mem.batches
                }
                inMemoryStagedSnapshot = nil
                return nil
            }) {
                return cached
            }

            return diskQueue.sync {
                let syncNow = Date().timeIntervalSince1970
                if let cached: [PendingProfileBatch] = lock.withLock({
                    guard let mem = inMemoryStagedSnapshot else { return nil }
                    if (syncNow - mem.timestamp) <= maxAge {
                        return mem.batches
                    }
                    inMemoryStagedSnapshot = nil
                    return nil
                }) {
                    return cached
                }

                let fm = FileManager.default
                let candidateURLs: [URL] = [stagedBatchesFileURL] + legacyStagedBatchesFileURLs

                for fileURL in candidateURLs {
                    guard fm.fileExists(atPath: fileURL.path),
                          let data = try? Data(contentsOf: fileURL) else {
                        continue
                    }

                    let decoded: [PersistedProfileBatch]? =
                        (try? PropertyListDecoder().decode([PersistedProfileBatch].self, from: data))
                        ?? (try? JSONDecoder().decode([PersistedProfileBatch].self, from: data))

                    guard let persisted = decoded, let first = persisted.first else {
                        try? fm.removeItem(at: fileURL)
                        continue
                    }
                    guard (syncNow - first.timestamp) <= maxAge else {
                        try? fm.removeItem(at: fileURL)
                        continue
                    }

                    let loaded = persisted.map {
                        PendingProfileBatch(bundleID: $0.bundleID, profiles: $0.profiles, app: nil, certStatus: nil)
                    }
                    lock.withLock {
                        inMemoryStagedSnapshot = (batches: loaded, timestamp: first.timestamp)
                    }
                    return loaded
                }

                return []
            }
        }
        set {
            diskQueue.sync {
                let fileURL = stagedBatchesFileURL
                let fm = FileManager.default
                for legacyURL in legacyStagedBatchesFileURLs {
                    try? fm.removeItem(at: legacyURL)
                }

                if newValue.isEmpty {
                    lock.withLock { inMemoryStagedSnapshot = nil }
                    try? fm.removeItem(at: fileURL)
                    return
                }

                let now = Date().timeIntervalSince1970
                let cleanBatches = newValue.map {
                    PendingProfileBatch(bundleID: $0.bundleID, profiles: $0.profiles, app: nil, certStatus: $0.certStatus)
                }
                lock.withLock {
                    inMemoryStagedSnapshot = (batches: cleanBatches, timestamp: now)
                }

                let persisted = cleanBatches.map {
                    PersistedProfileBatch(bundleID: $0.bundleID, profiles: $0.profiles, timestamp: now)
                }
                let encoder = PropertyListEncoder()
                encoder.outputFormat = .binary
                if let data = try? encoder.encode(persisted) {
                    do {
                        try data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
                    } catch {
                        try? fm.removeItem(at: fileURL)
                        try? data.write(to: fileURL, options: [.completeFileProtectionUntilFirstUserAuthentication])
                    }
                }
            }
        }
    }

    private init() {}

    public var isSupported: Bool {
        #if os(tvOS)
        return false
        #else
        return true
        #endif
    }

    public var isEnabled: Bool {
        UserDefaults.standard.isCellularRefreshEnabled
    }

    public var isCellularMode: Bool {
        if isShortcutTwoStageMode { return true }
        guard isSupported && isEnabled else { return false }
        return !minimuxer.network.isWifiSatisfied
    }

    public func setEnabled(_ enabled: Bool) {
        UserDefaults.standard.isCellularRefreshEnabled = enabled
    }

    public static func sanitizeShortcutName(_ name: String, fallback: String = "") -> String {
        let cleaned = name.components(separatedBy: .controlCharacters).joined()
                          .trimmingCharacters(in: .whitespacesAndNewlines)
        let limited = String(cleaned.prefix(100)).trimmingCharacters(in: .whitespacesAndNewlines)
        return limited.isEmpty ? fallback : limited
    }

    public var turnOffDataShortcutName: String {
        Self.sanitizeShortcutName(UserDefaults.standard.turnOffDataShortcutName,
                                  fallback: AppConstants.Shortcuts.defaultTurnOffDataShortcutName)
    }

    public var turnOnDataShortcutName: String {
        Self.sanitizeShortcutName(UserDefaults.standard.turnOnDataShortcutName,
                                  fallback: AppConstants.Shortcuts.defaultTurnOnDataShortcutName)
    }

    public func setTurnOffDataShortcutName(_ name: String) {
        UserDefaults.standard.turnOffDataShortcutName = Self.sanitizeShortcutName(
            name, fallback: AppConstants.Shortcuts.defaultTurnOffDataShortcutName
        )
    }

    public func setTurnOnDataShortcutName(_ name: String) {
        UserDefaults.standard.turnOnDataShortcutName = Self.sanitizeShortcutName(
            name, fallback: AppConstants.Shortcuts.defaultTurnOnDataShortcutName
        )
    }

    public func shortcutURL(for name: String, fallback: String) -> URL {
        let sanitized = Self.sanitizeShortcutName(name, fallback: fallback)
        var components = URLComponents()
        components.scheme = "shortcuts"
        components.host = "run-shortcut"
        components.queryItems = [URLQueryItem(name: "name", value: sanitized)]
        return components.url ?? URL(string: "shortcuts://run-shortcut?name=\(fallback)")!
    }

    @MainActor
    private func openShortcut(url: URL) async -> Bool {
        debugLog("[CellularRefreshManager] Opening shortcut URL: \(url.absoluteString)")
        return await UIApplication.shared.open(url)
    }

    @discardableResult
    private func turnOffData() async -> Bool {
        let url = shortcutURL(for: turnOffDataShortcutName, fallback: AppConstants.Shortcuts.defaultTurnOffDataShortcutName)
        return await openShortcut(url: url)
    }

    @discardableResult
    private func turnOnData() async -> Bool {
        let url = shortcutURL(for: turnOnDataShortcutName, fallback: AppConstants.Shortcuts.defaultTurnOnDataShortcutName)
        return await openShortcut(url: url)
    }

    public var turnOffDataBaseDelayOverride: TimeInterval? {
        (UserDefaults.standard.object(forKey: "turnOffDataBaseDelayOverride") as? Double).map { max(0, $0) }
    }

    public var turnOnDataBaseDelayOverride: TimeInterval? {
        (UserDefaults.standard.object(forKey: "turnOnDataBaseDelayOverride") as? Double).map { max(0, $0) }
    }

    public func setTurnOffDataBaseDelayOverride(_ delay: TimeInterval?) {
        if let delay {
            UserDefaults.standard.set(max(0, delay), forKey: "turnOffDataBaseDelayOverride")
        } else {
            UserDefaults.standard.removeObject(forKey: "turnOffDataBaseDelayOverride")
        }
    }

    public func setTurnOnDataBaseDelayOverride(_ delay: TimeInterval?) {
        if let delay {
            UserDefaults.standard.set(max(0, delay), forKey: "turnOnDataBaseDelayOverride")
        } else {
            UserDefaults.standard.removeObject(forKey: "turnOnDataBaseDelayOverride")
        }
    }

    public func resetToDefaults() {
        setTurnOffDataShortcutName(AppConstants.Shortcuts.defaultTurnOffDataShortcutName)
        setTurnOnDataShortcutName(AppConstants.Shortcuts.defaultTurnOnDataShortcutName)
        setTurnOffDataBaseDelayOverride(nil)
        setTurnOnDataBaseDelayOverride(nil)
    }

    private func sleep(_ seconds: TimeInterval) async {
        guard seconds > 0 else { return }
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    public static func hasActiveCellularInterface() -> Bool {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return false }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0 && (flags & IFF_RUNNING) != 0
            if isUp, let namePtr = current.pointee.ifa_name, let addr = current.pointee.ifa_addr {
                if String(cString: namePtr).hasPrefix("pdp_ip") {
                    let family = Int32(addr.pointee.sa_family)
                    if family == AF_INET {
                        let sin = addr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee }
                        if sin.sin_addr.s_addr != 0 { return true }
                    } else if family == AF_INET6 {
                        let sin6 = addr.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { $0.pointee }
                        let bytes = withUnsafeBytes(of: sin6.sin6_addr) { Array($0) }
                        let isLinkLocal = bytes.count >= 2 && bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0x80
                        let isUnspecified = bytes.allSatisfy { $0 == 0 }
                        if !isLinkLocal && !isUnspecified { return true }
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }
        return false
    }

    private func runShortcutWithRoundTrip(_ action: () async -> Bool) async -> Bool {
        let wasActive = await MainActor.run { UIApplication.shared.applicationState == .active }
        let tracker = ShortcutTransitionTracker()
        if wasActive { await tracker.start() }
        defer { Task { @MainActor in tracker.stop() } }

        let success = await action()
        guard success, wasActive else { return success }

        let leaveDeadline = Date().addingTimeInterval(1.5)
        while !tracker.didResignActive && Date() < leaveDeadline {
            await sleep(0.05)
        }

        if tracker.didResignActive {
            let returnDeadline = Date().addingTimeInterval(10.0)
            while Date() < returnDeadline {
                let isActive = await MainActor.run { UIApplication.shared.applicationState == .active }
                if tracker.didBecomeActiveAfterResign && isActive { break }
                await sleep(0.06)
            }
        }
        return true
    }

    public func waitForMinimuxerReady(timeout: TimeInterval) async -> Bool {
        guard !Task.isCancelled else { return false }
        let deadline = Date().addingTimeInterval(timeout)

        if case .success(true) = await minimuxer.core.isReady(withNetworkCheck: false) {
        } else if let pf = PairingFileManager.shared.fetchPairingFile() {
            try? await AppBootManager.shared.startMinimuxer(pairingFile: pf)
        }

        let isAutomated = AutomatedExecutionScope.hasActiveAutomatedSession
        let pollInterval: TimeInterval = isAutomated ? 0.10 : 0.12
        var attempt = 0

        while !Task.isCancelled && Date() < deadline {
            attempt += 1
            await minimuxer.network.refreshEndpoint()
            if (try? await fetchUDID(forceLive: true, allowInternalRetry: attempt == 1)) != nil {
                debugLog("[CellularRefreshManager] Minimuxer live lockdown connection is ready (attempt \(attempt)).")
                return true
            }
            await sleep(pollInterval)
        }
        debugLog("[CellularRefreshManager] Timed out waiting for minimuxer to become ready.")
        return false
    }

    @discardableResult
    public func resetAndPrepareMinimuxer(timeout: TimeInterval = 8.0) async -> Bool {
        guard !Task.isCancelled else { return false }
        debugLog("[CellularRefreshManager] Resetting Minimuxer session for LocalDevVPN...")
        resetRemotePairingPortResolveThrottle()
        try? await minimuxerStop()
        let stopCooldown: TimeInterval = AutomatedExecutionScope.hasActiveAutomatedSession ? 0.10 : 0.12
        await sleep(stopCooldown)
        guard !Task.isCancelled else { return false }
        return await waitForMinimuxerReady(timeout: timeout)
    }

    @discardableResult
    public func turnOffDataIfNeeded(addOnDelay: TimeInterval = 0) async -> Bool {
        guard !isShortcutTwoStageMode, isSupported, isEnabled else {
            return false
        }

        if didTurnOffData {
            _ = await waitForMinimuxerReady(timeout: 5.0)
            return false
        }

        guard !minimuxer.network.isWifiSatisfied else {
            return false
        }

        let success = await runShortcutWithRoundTrip { await self.turnOffData() }
        guard success else { return false }

        didTurnOffData = true

        let dropDeadline = Date().addingTimeInterval(5.0)
        while Self.hasActiveCellularInterface() && Date() < dropDeadline {
            await sleep(0.08)
        }

        let postDropDelay = (turnOffDataBaseDelayOverride ?? 0.25) + addOnDelay
        if postDropDelay > 0 {
            await sleep(postDropDelay)
        }

        resetRemotePairingPortResolveThrottle()
        await minimuxer.network.refreshEndpoint()
        if case .success(true) = await minimuxer.core.isReady(withNetworkCheck: false),
           (try? await fetchUDID(forceLive: true, allowInternalRetry: false)) != nil {
            debugLog("[CellularRefreshManager] Minimuxer already live after cellular drop; skipping redundant restart.")
            return true
        }

        _ = await resetAndPrepareMinimuxer(timeout: 8.0)
        return true
    }

    @discardableResult
    public func turnOnDataIfNeeded(addOnDelay: TimeInterval = 0) async -> Bool {
        guard !isShortcutTwoStageMode, didTurnOffData else { return false }

        for _ in 0..<25 {
            if await MainActor.run(body: { UIApplication.shared.applicationState == .active }) {
                break
            }
            await sleep(0.06)
        }

        didTurnOffData = false
        let success = await turnOnData()

        if success, let customDelay = turnOnDataBaseDelayOverride, (customDelay + addOnDelay) > 0 {
            await sleep(customDelay + addOnDelay)
        }
        return success
    }
}
