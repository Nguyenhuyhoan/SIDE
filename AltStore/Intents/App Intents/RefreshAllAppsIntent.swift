//
//  RefreshAllAppsIntent.swift
//  AltStore
//
//  Created by Riley Testut on 8/18/23.
//  Copyright © 2023 Riley Testut. All rights reserved.
//

@preconcurrency import UIKit
import Foundation
import AppIntents
import CoreData
import UserNotifications
import Minimuxer
import Network
import Darwin
import SideSign

@available(iOS 16, tvOS 16, *)
struct IntentError: Error, LocalizedError, CustomLocalizedStringResourceConvertible, Sendable
{
    let message: String
    let errorCode: Int

    var errorDescription: String? {
        self.message
    }

    var localizedStringResource: LocalizedStringResource {
        "\(self.message)"
    }

    init(message: String, code: Int = 2000)
    {
        let cleaned = message
            .replacingOccurrences(of: "\0", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        self.message = cleaned.isEmpty ? "Đã xảy ra lỗi không xác định khi làm mới ứng dụng." : cleaned
        self.errorCode = code
    }

    init(_ error: any Error)
    {
        if let existing = error as? IntentError
        {
            self.message = existing.message
            self.errorCode = existing.errorCode
            return
        }

        let nsError = error as NSError
        var text = nsError.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)

        if let reason = nsError.localizedFailureReason?.trimmingCharacters(in: .whitespacesAndNewlines),
           !reason.isEmpty,
           !text.localizedCaseInsensitiveContains(reason)
        {
            text = text.isEmpty ? reason : "\(text) (\(reason))"
        }

        if let suggestion = nsError.localizedRecoverySuggestion?.trimmingCharacters(in: .whitespacesAndNewlines),
           !suggestion.isEmpty,
           !text.localizedCaseInsensitiveContains(suggestion)
        {
            text = text.isEmpty ? suggestion : "\(text) \(suggestion)"
        }

        if text.isEmpty
        {
            text = "\(nsError.domain) (Mã lỗi \(nsError.code))"
        }

        text = text.replacingOccurrences(of: "\0", with: "")
        if text.count > 600
        {
            text = String(text.prefix(600)) + "…"
        }

        self.message = text
        self.errorCode = nsError.code
    }
}


@available(iOS 16, tvOS 16, *)
private final class OneShotContinuationGate<T: Sendable>: @unchecked Sendable
{
    private enum State
    {
        case idle
        case waiting(CheckedContinuation<T, Error>)
        case resolved(Result<T, Error>)
    }

    private let lock = NSLock()
    private var state: State = .idle

    var isResolved: Bool {
        self.lock.lock()
        defer { self.lock.unlock() }
        if case .resolved = self.state {
            return true
        }
        return false
    }

    func install(_ continuation: CheckedContinuation<T, Error>)
    {
        var immediateResult: Result<T, Error>?

        self.lock.lock()
        switch self.state
        {
        case .idle:
            self.state = .waiting(continuation)
        case .waiting:
            break
        case .resolved(let result):
            immediateResult = result
        }
        self.lock.unlock()

        if let immediateResult
        {
            continuation.resume(with: immediateResult)
        }
    }

    @discardableResult
    func resumeOnce(with result: Result<T, Error>) -> Bool
    {
        var continuationToResume: CheckedContinuation<T, Error>?

        self.lock.lock()
        switch self.state
        {
        case .idle:
            self.state = .resolved(result)
            self.lock.unlock()
            return true
        case .waiting(let continuation):
            self.state = .resolved(result)
            continuationToResume = continuation
            self.lock.unlock()
            continuationToResume?.resume(with: result)
            return true
        case .resolved:
            self.lock.unlock()
            return false
        }
    }

    @discardableResult
    func resumeOnce(returning value: T) -> Bool
    {
        self.resumeOnce(with: .success(value))
    }

    @discardableResult
    func resumeOnce(throwing error: any Error) -> Bool
    {
        self.resumeOnce(with: .failure(error))
    }
}


@available(iOS 16, tvOS 16, *)
private final class ExecutionLease: @unchecked Sendable
{
    private let lock = NSLock()
    private var active: Bool = true

    var isActive: Bool {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.active
    }

    func invalidate()
    {
        self.lock.lock()
        self.active = false
        self.lock.unlock()
    }

    @discardableResult
    func performIfActive(_ action: () -> Void) -> Bool
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        guard self.active else { return false }
        action()
        return true
    }
}

@available(iOS 16, tvOS 16, *)
private final class LockedStringSet: @unchecked Sendable
{
    private let lock = NSLock()
    private var storage = Set<String>()

    func insert(_ value: String)
    {
        self.lock.lock()
        self.storage.insert(value)
        self.lock.unlock()
    }

    func snapshot() -> Set<String>
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.storage
    }
}

@available(iOS 16, tvOS 16, *)
private final class IntentBackgroundExecutionGuard: @unchecked Sendable
{
    private let lock = NSLock()
    private var bgTaskID: UIBackgroundTaskIdentifier = .invalid
    private var processActivityToken: NSObjectProtocol?
    private let sessionToken: UUID

    init(name: String)
    {
        self.sessionToken = AutomatedExecutionScope.beginSession()
        self.processActivityToken = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep, .latencyCritical],
            reason: name
        )
    }

    func acquireBackgroundAssertion(name: String) async
    {
        let newID = await MainActor.run {
            UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
                guard let self else { return }
                Task {
                    await self.releaseBackgroundTaskOnly()
                }
            }
        }
        self.lock.lock()
        self.bgTaskID = newID
        self.lock.unlock()
    }

    private func releaseBackgroundTaskOnly() async
    {
        let idToEnd: UIBackgroundTaskIdentifier = self.lock.withLock {
            let current = self.bgTaskID
            self.bgTaskID = .invalid
            return current
        }
        if idToEnd != .invalid
        {
            await MainActor.run {
                UIApplication.shared.endBackgroundTask(idToEnd)
            }
        }
    }

    func endAll() async
    {
        let tokenToRelease: NSObjectProtocol? = self.lock.withLock {
            let token = self.processActivityToken
            self.processActivityToken = nil
            return token
        }
        if let tokenToRelease
        {
            ProcessInfo.processInfo.endActivity(tokenToRelease)
        }
        AutomatedExecutionScope.endSession(self.sessionToken)
        await self.releaseBackgroundTaskOnly()
    }
}

@available(iOS 16, tvOS 16, *)
private final class StageTransitionKeepAlive: @unchecked Sendable
{
    static let shared = StageTransitionKeepAlive()

    private let lock = NSLock()
    private var taskID: UIBackgroundTaskIdentifier = .invalid
    private var autoEndTask: Task<Void, Never>?

    func holdForStage2Transition(maxSeconds: TimeInterval = 15.0) async
    {
        await self.end()

        let newID = await MainActor.run {
            UIApplication.shared.beginBackgroundTask(withName: "com.sidestore.shortcut.stage-bridge") {
                Task {
                    await StageTransitionKeepAlive.shared.end()
                }
            }
        }

        guard newID != .invalid else { return }

        let timer = Task {
            try? await Task.sleep(nanoseconds: UInt64(maxSeconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await StageTransitionKeepAlive.shared.end()
        }

        self.lock.lock()
        self.taskID = newID
        self.autoEndTask = timer
        self.lock.unlock()
    }

    func end() async
    {
        var idToEnd: UIBackgroundTaskIdentifier = .invalid
        var timerToCancel: Task<Void, Never>?

        self.lock.lock()
        idToEnd = self.taskID
        self.taskID = .invalid
        timerToCancel = self.autoEndTask
        self.autoEndTask = nil
        self.lock.unlock()

        timerToCancel?.cancel()

        if idToEnd != .invalid
        {
            await MainActor.run {
                UIApplication.shared.endBackgroundTask(idToEnd)
            }
        }
    }
}

@available(iOS 16, tvOS 16, *)
private enum Stage1DiskPersistence
{
    struct PersistedBatchItem: Codable, Sendable
    {
        let bundleID: String
        let profiles: [Data]
    }

    private struct Payload: Codable, Sendable
    {
        let timestamp: TimeInterval
        let items: [PersistedBatchItem]
    }

    private static var fileURL: URL {
        if let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let dir = appSupport.appendingPathComponent("SideStore", isDirectory: true)
            AnisetteBackgroundFileProtection.ensureUnlockedAccessibleDirectory(dir)
            return dir.appendingPathComponent("SideStore.ShortcutStage1Batches.plist")
        }
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return caches.appendingPathComponent("SideStore.ShortcutStage1Batches.plist")
    }

    static func save(batches: [PendingProfileBatch], timestamp: TimeInterval)
    {
        let items = batches.map { PersistedBatchItem(bundleID: $0.bundleID, profiles: $0.profiles) }
        guard !items.isEmpty else {
            Self.clear()
            return
        }
        let payload = Payload(timestamp: timestamp, items: items)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        guard let data = try? encoder.encode(payload) else { return }
        try? data.write(to: Self.fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func loadValidItems(maxAgeSeconds: TimeInterval = 180.0, now: TimeInterval = Date().timeIntervalSince1970) -> [PersistedBatchItem]?
    {
        guard let data = try? Data(contentsOf: Self.fileURL),
              let payload = try? PropertyListDecoder().decode(Payload.self, from: data)
        else {
            return nil
        }
        guard payload.timestamp > 0,
              (now - payload.timestamp) < maxAgeSeconds,
              !payload.items.isEmpty
        else {
            Self.clear()
            return nil
        }
        return payload.items
    }

    static func clear()
    {
        try? FileManager.default.removeItem(at: Self.fileURL)
    }
}


@available(iOS 16, tvOS 16, *)
private enum NetworkRouteStabilizer
{
    private final class PathBox: @unchecked Sendable
    {
        private let lock = NSLock()
        private var _path: NWPath?

        var path: NWPath? {
            self.lock.lock()
            defer { self.lock.unlock() }
            return self._path
        }

        func update(_ newPath: NWPath)
        {
            self.lock.lock()
            self._path = newPath
            self.lock.unlock()
        }
    }

    struct TunnelStatus: Sendable
    {
        var hasLocalDevVPN: Bool = false
        var hasAnyActiveTunnel: Bool = false
        var hasWifiInterface: Bool = false
        var hasCellularInterface: Bool = false
    }

    struct RouteSnapshot: Sendable
    {
        var isSatisfied: Bool
        var usesWifi: Bool
        var usesCellular: Bool
        var tunnels: TunnelStatus
    }

    static func inspectTunnelInterfaces() -> TunnelStatus
    {
        var status = TunnelStatus()
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return status }
        defer { freeifaddrs(firstAddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr
        {
            defer { ptr = current.pointee.ifa_next }

            let flags = Int32(current.pointee.ifa_flags)
            let isUpAndRunning = (flags & IFF_UP) != 0 && (flags & IFF_RUNNING) != 0
            guard isUpAndRunning, let addr = current.pointee.ifa_addr else { continue }

            let name = String(cString: current.pointee.ifa_name)
            let family = addr.pointee.sa_family
            guard family == UInt8(AF_INET) || family == UInt8(AF_INET6) else { continue }

            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(
                addr,
                socklen_t(addr.pointee.sa_len),
                &hostname,
                socklen_t(hostname.count),
                nil,
                0,
                NI_NUMERICHOST
            ) == 0 else { continue }

            let ip = String(cString: hostname).lowercased()
            let isUsableIP: Bool
            if family == UInt8(AF_INET) {
                isUsableIP = !ip.hasPrefix("169.254.") && !ip.hasPrefix("127.") && ip != "0.0.0.0"
            } else {
                isUsableIP = !ip.hasPrefix("fe80:") && ip != "::1" && ip != "::"
            }

            if name.hasPrefix("utun")
            {
                if family == UInt8(AF_INET) && ip.hasPrefix("10.7.")
                {
                    status.hasLocalDevVPN = true
                    status.hasAnyActiveTunnel = true
                }
                else if isUsableIP
                {
                    status.hasAnyActiveTunnel = true
                }
            }
            else if name == "en0" && isUsableIP
            {
                status.hasWifiInterface = true
            }
            else if name.hasPrefix("pdp_ip") && isUsableIP
            {
                status.hasCellularInterface = true
            }
        }

        return status
    }

    static func currentSnapshot() async -> RouteSnapshot
    {
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "com.sidestore.intent.route-snapshot")
        let box = PathBox()

        monitor.pathUpdateHandler = { path in
            box.update(path)
        }
        monitor.start(queue: queue)
        defer { monitor.cancel() }

        let deadline = CFAbsoluteTimeGetCurrent() + 0.25
        while box.path == nil && CFAbsoluteTimeGetCurrent() < deadline
        {
            try? await Task.sleep(nanoseconds: 25_000_000)
        }

        let path = box.path
        let tunnels = inspectTunnelInterfaces()
        let pathSatisfied = (path?.status == .satisfied)
        let usesWifi = (path?.usesInterfaceType(.wifi) == true) || (pathSatisfied && tunnels.hasWifiInterface)
        let usesCellular = (path?.usesInterfaceType(.cellular) == true) || (pathSatisfied && !usesWifi && tunnels.hasCellularInterface)
        let usesWired = (path?.usesInterfaceType(.wiredEthernet) == true)
        let isSatisfied = pathSatisfied && (usesWifi || usesCellular || usesWired)
        return RouteSnapshot(
            isSatisfied: isSatisfied,
            usesWifi: usesWifi,
            usesCellular: usesCellular,
            tunnels: tunnels
        )
    }

    private static func verifyLiveDataPlaneReady(timeout: TimeInterval) async -> Bool
    {
        guard let url = URL(string: "https://captive.apple.com/hotspot-detect.html") else { return true }
        let config = URLSessionConfiguration.ephemeral
        config.waitsForConnectivity = false
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: timeout)
        request.httpMethod = "HEAD"
        do {
            let (_, response) = try await session.data(for: request)
            return (response as? HTTPURLResponse) != nil
        } catch {
            return false
        }
    }

    static func waitForStage1InternetReady(maxWaitSeconds: TimeInterval = 5.0) async -> RouteSnapshot
    {
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "com.sidestore.intent.stage1-stabilizer")
        let box = PathBox()

        monitor.pathUpdateHandler = { path in
            box.update(path)
        }
        monitor.start(queue: queue)
        defer { monitor.cancel() }

        let startTime = CFAbsoluteTimeGetCurrent()

        while (CFAbsoluteTimeGetCurrent() - startTime) < maxWaitSeconds
        {
            if Task.isCancelled { break }

            if let path = box.path
            {
                let tunnels = inspectTunnelInterfaces()
                let pathSatisfied = (path.status == .satisfied)
                let usesWifi = path.usesInterfaceType(.wifi) && tunnels.hasWifiInterface
                let usesCellular = path.usesInterfaceType(.cellular) || (pathSatisfied && !usesWifi && tunnels.hasCellularInterface)
                let usesWired = path.usesInterfaceType(.wiredEthernet)

                if pathSatisfied && (usesWifi || usesCellular || usesWired)
                {
                    return RouteSnapshot(
                        isSatisfied: true,
                        usesWifi: usesWifi,
                        usesCellular: usesCellular,
                        tunnels: tunnels
                    )
                }
            }

            try? await Task.sleep(nanoseconds: 50_000_000)
        }

        let finalPath = box.path
        let finalTunnels = inspectTunnelInterfaces()
        let finalPathSatisfied = (finalPath?.status == .satisfied)
        let finalWifi = (finalPath?.usesInterfaceType(.wifi) == true) || (finalPathSatisfied && finalTunnels.hasWifiInterface)
        let finalCellular = (finalPath?.usesInterfaceType(.cellular) == true) || (finalPathSatisfied && !finalWifi && finalTunnels.hasCellularInterface)

        if !finalPathSatisfied
        {
            let probeOK = await verifyLiveDataPlaneReady(timeout: 0.90)
            if probeOK
            {
                return RouteSnapshot(
                    isSatisfied: true,
                    usesWifi: finalTunnels.hasWifiInterface,
                    usesCellular: !finalTunnels.hasWifiInterface && finalTunnels.hasCellularInterface,
                    tunnels: finalTunnels
                )
            }
        }

        return RouteSnapshot(
            isSatisfied: finalPathSatisfied && (finalWifi || finalCellular),
            usesWifi: finalWifi,
            usesCellular: finalCellular,
            tunnels: finalTunnels
        )
    }

    @discardableResult
    static func waitForPostCellularVPNSettle(maxWaitSeconds: TimeInterval = 6.5) async -> RouteSnapshot
    {
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "com.sidestore.intent.route-stabilizer")
        let box = PathBox()

        monitor.pathUpdateHandler = { path in
            box.update(path)
        }
        monitor.start(queue: queue)
        defer { monitor.cancel() }

        let startTime = CFAbsoluteTimeGetCurrent()

        // Chờ rất ngắn chỉ để nhận snapshot NWPath đầu tiên thay vì ngủ cứng 350ms.
        let initialPathDeadline = startTime + 0.06
        while box.path == nil && CFAbsoluteTimeGetCurrent() < initialPathDeadline && !Task.isCancelled
        {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }

        var sawTransition = false

        while (CFAbsoluteTimeGetCurrent() - startTime) < maxWaitSeconds
        {
            if Task.isCancelled { break }

            let currentPath = box.path
            let tunnels = inspectTunnelInterfaces()
            let cellularPathDropped = (currentPath != nil) && !(currentPath!.usesInterfaceType(.cellular))
            let pdpInterfaceDropped = !tunnels.hasCellularInterface && !CellularRefreshManager.hasActiveCellularInterface()
            let cellularDropped = cellularPathDropped && pdpInterfaceDropped
            let wifiSatisfied = (currentPath?.usesInterfaceType(.wifi) == true) || tunnels.hasWifiInterface
            let elapsed = CFAbsoluteTimeGetCurrent() - startTime

            if (cellularDropped && tunnels.hasLocalDevVPN)
                || (tunnels.hasLocalDevVPN && elapsed >= 1.6)
                || (cellularDropped && wifiSatisfied && elapsed >= 2.2)
            {
                if sawTransition
                {
                    try? await Task.sleep(nanoseconds: 80_000_000)
                }
                debugLog("[NetworkRouteStabilizer] Route settled cleanly in \(String(format: "%.2fs", CFAbsoluteTimeGetCurrent() - startTime)) (transition=\(sawTransition))")
                return RouteSnapshot(
                    isSatisfied: wifiSatisfied || tunnels.hasLocalDevVPN,
                    usesWifi: wifiSatisfied,
                    usesCellular: false,
                    tunnels: tunnels
                )
            }

            if cellularDropped && tunnels.hasAnyActiveTunnel && elapsed >= 1.4
            {
                if sawTransition
                {
                    try? await Task.sleep(nanoseconds: 80_000_000)
                }
                debugLog("[NetworkRouteStabilizer] Custom tunnel route settled in \(String(format: "%.2fs", CFAbsoluteTimeGetCurrent() - startTime)) (transition=\(sawTransition))")
                return RouteSnapshot(
                    isSatisfied: wifiSatisfied || tunnels.hasAnyActiveTunnel,
                    usesWifi: wifiSatisfied,
                    usesCellular: false,
                    tunnels: tunnels
                )
            }

            sawTransition = true
            try? await Task.sleep(nanoseconds: 70_000_000)
        }

        debugLog("[NetworkRouteStabilizer] Reached maxWaitSeconds (\(maxWaitSeconds)s), proceeding")
        let finalPath = box.path
        let finalTunnels = inspectTunnelInterfaces()
        let finalWifi = (finalPath?.usesInterfaceType(.wifi) == true) || finalTunnels.hasWifiInterface
        let finalCellular = (finalPath?.usesInterfaceType(.cellular) == true) || finalTunnels.hasCellularInterface
        return RouteSnapshot(
            isSatisfied: (finalPath?.status == .satisfied) && (finalWifi || finalCellular),
            usesWifi: finalWifi,
            usesCellular: finalCellular,
            tunnels: finalTunnels
        )
    }
}


@available(iOS 16, tvOS 16, *)
private enum ShortcutRefreshAuditRecorder
{
    private static let customErrorDomain = "SideStore.ShortcutRefresh"

    struct FormattedFailureInfo: Sendable
    {
        let domain: String
        let code: Int
        let failingBundleID: String?
        let failingAppName: String?
        let failureKeyTitle: String
        let vietnameseDescription: String
        let vietnameseRecovery: String?
        let fullDisplaySummary: String
    }

    static func translateToVietnamese(_ text: String) -> String
    {
        var result = text
        let phraseReplacements: [(String, String)] = [
            ("The operation couldn’t be completed.", "Thao tác không thể hoàn tất."),
            ("The operation couldn't be completed.", "Thao tác không thể hoàn tất."),
            ("Could not refresh ", "Không thể làm mới "),
            ("Failed to refresh ", "Không thể làm mới "),
            ("Failed to Refresh ", "Không thể làm mới "),
            ("You are not signed in", "Bạn chưa đăng nhập ID Apple"),
            ("There is no active account", "Chưa có tài khoản ID Apple đang hoạt động"),
            ("Could not connect to server.", "Không thể kết nối tới máy chủ."),
            ("The Internet connection appears to be offline.", "Kết nối mạng có vẻ đang bị ngắt."),
            ("A server with the specified hostname could not be found.", "Không tìm thấy máy chủ với tên miền được chỉ định."),
            ("The request timed out.", "Yêu cầu kết nối đã quá thời gian chờ (Timeout)."),
            ("Make sure you are connected to Wi-Fi and your VPN/StosVPN/LocalDevVPN is enabled.", "Hãy đảm bảo bạn đã kết nối LocalDevVPN (StosVPN) hoặc Wi-Fi."),
            ("Unable to connect to device.", "Không thể kết nối với thiết bị. Hãy kiểm tra lại LocalDevVPN hoặc tệp Pairing."),
            ("Invalid pairing file", "Tệp ghép đôi (Pairing file) không hợp lệ hoặc đã hết hạn"),
            ("No pairing file found", "Không tìm thấy tệp ghép đôi (Pairing file)"),
            ("Your session has expired. Please sign in again.", "Phiên đăng nhập ID Apple đã hết hạn. Vui lòng mở SideStore đăng nhập lại."),
            ("Your session has expired. Please log in. (-1)", "Phiên đăng nhập ID Apple đã hết hạn. Vui lòng mở SideStore đăng nhập lại."),
            ("Your session has expired. Please log in.", "Phiên đăng nhập ID Apple đã hết hạn. Vui lòng mở SideStore đăng nhập lại."),
            ("Your session has expired", "Phiên đăng nhập ID Apple đã hết hạn"),
            ("Maximum number of App IDs reached", "Đã đạt giới hạn tối đa 10 App ID của tài khoản Apple miễn phí"),
            ("You cannot activate more than 3 apps", "Tài khoản miễn phí không thể kích hoạt quá 3 ứng dụng cùng lúc"),
            ("The app is invalid.", "Tệp ứng dụng (.ipa) không hợp lệ hoặc bị hỏng."),
            ("Failed to verify code signature", "Xác thực chữ ký số (Code Signature) thất bại"),
            ("Certificate has been revoked", "Chứng chỉ phát triển đã bị thu hồi (Revoked)"),
            ("This action could not be completed. Try again. (-22410)", "Máy chủ Apple tạm thời từ chối dữ liệu xác thực Anisette (-22410) sau khi đã thử qua các máy chủ Hạng 1 nhanh nhất có sẵn trong ứng dụng. Hãy thử lại sau ít phút."),
            ("This action cannot be completed at this time (-22421)", "Máy chủ Apple tạm thời từ chối phiên xác thực Anisette (-22421). Hãy thử lại sau ít phút."),
            ("This action could not be completed. Try again.", "Máy chủ Apple tạm thời từ chối yêu cầu xác thực (-22410). Hãy thử lại sau ít phút."),
            ("Anisette error", "Lỗi máy chủ xác thực Anisette"),
            ("Failed to fetch Anisette data", "Không thể lấy dữ liệu xác thực Anisette"),
            ("Primary Anisette server timed out", "Máy chủ Anisette chính phản hồi quá thời gian chờ"),
            ("Candidate Anisette server", "Máy chủ Anisette dự phòng"),
            ("No Anisette servers configured", "Chưa có máy chủ Anisette nào khả dụng")
        ]

        for (en, vi) in phraseReplacements
        {
            result = result.replacingOccurrences(of: en, with: vi)
        }
        return result
    }

    static func extractFailureInfo(from error: any Error) -> FormattedFailureInfo
    {
        if let intentError = error as? IntentError
        {
            let cleanDesc = translateToVietnamese(intentError.message)
            return FormattedFailureInfo(
                domain: Self.customErrorDomain,
                code: intentError.errorCode,
                failingBundleID: nil,
                failingAppName: nil,
                failureKeyTitle: "Failed to Refresh Apps",
                vietnameseDescription: cleanDesc,
                vietnameseRecovery: nil,
                fullDisplaySummary: cleanDesc
            )
        }

        if error is CancellationError || (error as NSError).domain.contains("CancellationError")
        {
            let cleanDesc = "Tác vụ làm mới ứng dụng dưới nền đã chạm giới hạn thời gian an toàn của iOS. Hãy kiểm tra sóng 4G/Wi-Fi hoặc kết nối LocalDevVPN rồi thử lại."
            return FormattedFailureInfo(
                domain: Self.customErrorDomain,
                code: 2005,
                failingBundleID: nil,
                failingAppName: nil,
                failureKeyTitle: "Failed to Refresh Apps",
                vietnameseDescription: cleanDesc,
                vietnameseRecovery: nil,
                fullDisplaySummary: cleanDesc
            )
        }

        let nsError = error as NSError
        let domain = nsError.domain.isEmpty ? Self.customErrorDomain : nsError.domain
        let code = (nsError.code == 0) ? 2000 : nsError.code

        let bundleID = nsError.userInfo[InjectBatchProfilesOperation.failingBundleIDErrorKey] as? String
        let appName = nsError.userInfo[InjectBatchProfilesOperation.failingAppNameErrorKey] as? String

        let rawTitle = (nsError.userInfo[NSLocalizedFailureErrorKey] as? String)
            ?? (appName != nil ? "Failed to Refresh \(appName!)" : "Failed to Refresh Apps")

        let techDetails = PipelineExecutor.extractTechnicalDetails(error)
        var rawDesc = techDetails.detailText.trimmingCharacters(in: .whitespacesAndNewlines)
        if rawDesc.isEmpty
        {
            rawDesc = nsError.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let reason = nsError.localizedFailureReason?.trimmingCharacters(in: .whitespacesAndNewlines),
           !reason.isEmpty,
           !rawDesc.localizedCaseInsensitiveContains(reason)
        {
            rawDesc = rawDesc.isEmpty ? reason : "\(rawDesc) (\(reason))"
        }
        if PipelineExecutor.isAppleSessionExpiredError(error)
        {
            rawDesc = "Phiên đăng nhập ID Apple đã hết hạn và không thể tự cấp lại ngầm (tài khoản yêu cầu xác thực 2 yếu tố 2FA). Vui lòng mở ứng dụng SideStore đăng nhập lại 1 lần."
        }
        if rawDesc.isEmpty
        {
            rawDesc = "Thao tác gia hạn ứng dụng không thành công (\(domain) \(code))."
        }

        let viDesc = translateToVietnamese(rawDesc)
        let rawRecovery = nsError.localizedRecoverySuggestion?.trimmingCharacters(in: .whitespacesAndNewlines)
        let viRecovery = (rawRecovery?.isEmpty == false) ? translateToVietnamese(rawRecovery!) : nil

        var summary = viDesc
        if let viRecovery, !summary.localizedCaseInsensitiveContains(viRecovery)
        {
            summary += " \(viRecovery)"
        }
        if summary.count > 500
        {
            summary = String(summary.prefix(500)) + "…"
        }

        return FormattedFailureInfo(
            domain: domain,
            code: code,
            failingBundleID: bundleID,
            failingAppName: appName,
            failureKeyTitle: rawTitle,
            vietnameseDescription: viDesc,
            vietnameseRecovery: viRecovery,
            fullDisplaySummary: summary
        )
    }

    static func removePrematureStage1SuccessAttempt(since startDate: Date) async
    {
        try? await DatabaseManager.shared.start()
        let bgContext = DatabaseManager.shared.persistentContainer.newBackgroundContext()
        bgContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        let cutoff = startDate.addingTimeInterval(-1.0)

        await bgContext.perform {
            let fetchRequest = RefreshAttempt.fetchRequest() as NSFetchRequest<RefreshAttempt>
            fetchRequest.predicate = NSPredicate(format: "%K >= %@", #keyPath(RefreshAttempt.date), cutoff as NSDate)

            if let recentAttempts = try? bgContext.fetch(fetchRequest)
            {
                var didDelete = false
                for attempt in recentAttempts where attempt.isSuccess
                {
                    bgContext.delete(attempt)
                    didDelete = true
                }
                if didDelete && bgContext.hasChanges
                {
                    try? bgContext.save()
                }
            }
        }
    }

    static func recordStage2Success(
        stage1Timestamp: TimeInterval = 0,
        in existingContext: NSManagedObjectContext? = nil
    ) async
    {
        let bgContext: NSManagedObjectContext
        if let existingContext
        {
            bgContext = existingContext
        }
        else
        {
            try? await DatabaseManager.shared.start()
            bgContext = DatabaseManager.shared.persistentContainer.newBackgroundContext()
            bgContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        }
        let now = Date()

        await bgContext.perform {
            if stage1Timestamp > 0
            {
                let cutoff = Date(timeIntervalSince1970: stage1Timestamp - 5.0)
                let fetchRequest = RefreshAttempt.fetchRequest() as NSFetchRequest<RefreshAttempt>
                fetchRequest.predicate = NSPredicate(format: "%K >= %@", #keyPath(RefreshAttempt.date), cutoff as NSDate)
                if let premature = try? bgContext.fetch(fetchRequest)
                {
                    for item in premature where item.isSuccess
                    {
                        bgContext.delete(item)
                    }
                }
            }

            Self.insertRefreshAttempt(
                isSuccess: true,
                errorDescription: nil,
                date: now,
                in: bgContext
            )
            if bgContext.hasChanges
            {
                do {
                    try bgContext.save()
                } catch {
                    debugLog("[ShortcutRefreshAuditRecorder] Failed to save Stage 2 success RefreshAttempt: \(error)")
                }
            }
        }
    }

    static func recordFailureAndNotify(error: any Error, since startDate: Date) async
    {
        try? await Task.sleep(nanoseconds: 150_000_000)

        let info = Self.extractFailureInfo(from: error)
        let isGenericTimeoutOrCancel = (error is CancellationError)
            || (error as NSError).domain.contains("CancellationError")
            || info.code == 2003
            || info.code == 2005

        do {
            try await DatabaseManager.shared.start()
            let bgContext = DatabaseManager.shared.persistentContainer.newBackgroundContext()
            bgContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            let cutoff = startDate.addingTimeInterval(-1.5)
            let now = Date()

            let (resolvedNotificationAppName, resolvedSummary): (String?, String) = await bgContext.perform {
                var detectedAppName: String? = info.failingAppName
                var effectiveSummary: String = info.fullDisplaySummary

                let errorRequest = LoggedError.fetchRequest() as NSFetchRequest<LoggedError>
                errorRequest.predicate = NSPredicate(format: "%K >= %@", #keyPath(LoggedError.date), cutoff as NSDate)
                errorRequest.sortDescriptors = [NSSortDescriptor(keyPath: \LoggedError.date, ascending: false)]

                let existingErrors = (try? bgContext.fetch(errorRequest)) ?? []
                var validExistingError: LoggedError?

                for item in existingErrors
                {
                    let itemDomain = (item.value(forKey: "domain") as? String) ?? ""
                    let itemCode = (item.value(forKey: "code") as? Int) ?? 0
                    let isRawCancellation = itemDomain.contains("CancellationError")
                        || (itemDomain == NSURLErrorDomain && itemCode == NSURLErrorCancelled)
                        || (itemDomain == NSCocoaErrorDomain && itemCode == NSUserCancelledError)

                    if isRawCancellation
                    {
                        bgContext.delete(item)
                    }
                    else if validExistingError == nil
                    {
                        validExistingError = item
                    }
                }

                if let firstExisting = validExistingError
                {
                    if detectedAppName == nil,
                       let linkedApp = firstExisting.installedApp,
                       let linkedName = (linkedApp.value(forKey: "name") as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                       !linkedName.isEmpty
                    {
                        detectedAppName = linkedName
                    }

                    if isGenericTimeoutOrCancel
                    {
                        var dbDesc = ((firstExisting.userInfo[NSLocalizedDescriptionKey] as? String) ?? "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        if let dbReason = (firstExisting.userInfo[NSLocalizedFailureReasonErrorKey] as? String)?
                            .trimmingCharacters(in: .whitespacesAndNewlines),
                           !dbReason.isEmpty,
                           !dbDesc.localizedCaseInsensitiveContains(dbReason)
                        {
                            dbDesc = dbDesc.isEmpty ? dbReason : "\(dbDesc) (\(dbReason))"
                        }
                        if let dbRecovery = (firstExisting.userInfo[NSLocalizedRecoverySuggestionErrorKey] as? String)?
                            .trimmingCharacters(in: .whitespacesAndNewlines),
                           !dbRecovery.isEmpty,
                           !dbDesc.localizedCaseInsensitiveContains(dbRecovery)
                        {
                            dbDesc = dbDesc.isEmpty ? dbRecovery : "\(dbDesc) — \(dbRecovery)"
                        }
                        if !dbDesc.isEmpty
                        {
                            var translated = Self.translateToVietnamese(dbDesc)
                            if translated.count > 500
                            {
                                translated = String(translated.prefix(500)) + "…"
                            }
                            effectiveSummary = translated
                        }
                    }
                }
                else
                {
                    let matchedApp = Self.insertLoggedError(info: info, date: now, in: bgContext)
                    if detectedAppName == nil,
                       let matchedApp,
                       let matchedName = (matchedApp.value(forKey: "name") as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                       !matchedName.isEmpty
                    {
                        detectedAppName = matchedName
                    }
                }

                let attemptRequest = RefreshAttempt.fetchRequest() as NSFetchRequest<RefreshAttempt>
                attemptRequest.predicate = NSPredicate(format: "%K >= %@", #keyPath(RefreshAttempt.date), cutoff as NSDate)
                attemptRequest.sortDescriptors = [NSSortDescriptor(keyPath: \RefreshAttempt.date, ascending: false)]

                let existingAttempts = (try? bgContext.fetch(attemptRequest)) ?? []
                var hasFailedAttempt = false

                for attempt in existingAttempts
                {
                    if attempt.isSuccess
                    {
                        bgContext.delete(attempt)
                    }
                    else if !hasFailedAttempt
                    {
                        hasFailedAttempt = true
                        let currentDesc = attempt.errorDescription?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                        if currentDesc.isEmpty || isGenericTimeoutOrCancel
                        {
                            attempt.setValue(effectiveSummary, forKey: "errorDescription")
                        }
                        else
                        {
                            attempt.setValue(Self.translateToVietnamese(currentDesc), forKey: "errorDescription")
                        }
                    }
                }

                if !hasFailedAttempt
                {
                    Self.insertRefreshAttempt(
                        isSuccess: false,
                        errorDescription: effectiveSummary,
                        date: now,
                        in: bgContext
                    )
                }

                if bgContext.hasChanges
                {
                    do {
                        try bgContext.save()
                    } catch {
                        debugLog("[ShortcutRefreshAuditRecorder] Failed to save failure records: \(error)")
                    }
                }

                return (detectedAppName, effectiveSummary)
            }

            await Self.postFailureLocalNotification(
                appName: resolvedNotificationAppName,
                body: resolvedSummary
            )
        } catch {
            debugLog("[ShortcutRefreshAuditRecorder] Database unavailable when recording failure: \(error)")
            await Self.postFailureLocalNotification(
                appName: info.failingAppName,
                body: info.fullDisplaySummary
            )
        }
    }

    private static func insertRefreshAttempt(
        isSuccess: Bool,
        errorDescription: String?,
        date: Date,
        in context: NSManagedObjectContext
    )
    {
        guard let entityName = RefreshAttempt.entity().name,
              let attempt = NSEntityDescription.insertNewObject(forEntityName: entityName, into: context) as? RefreshAttempt
        else {
            return
        }

        let attrs = attempt.entity.attributesByName
        if attrs["identifier"] != nil {
            attempt.setValue(UUID().uuidString, forKey: "identifier")
        }
        if attrs["date"] != nil {
            attempt.setValue(date, forKey: "date")
        }
        if attrs["isSuccess"] != nil {
            attempt.setValue(isSuccess, forKey: "isSuccess")
        }
        if attrs["errorDescription"] != nil {
            attempt.setValue(isSuccess ? nil : errorDescription, forKey: "errorDescription")
        }

        Self.populateMissingRequiredAttributes(on: attempt, fallbackDate: date)
    }

    @discardableResult
    private static func insertLoggedError(
        info: FormattedFailureInfo,
        date: Date,
        in context: NSManagedObjectContext
    ) -> InstalledApp?
    {
        guard let entityName = LoggedError.entity().name,
              let loggedError = NSEntityDescription.insertNewObject(forEntityName: entityName, into: context) as? LoggedError
        else {
            return nil
        }

        var matchedApp: InstalledApp?
        if let bundleID = info.failingBundleID, !bundleID.isEmpty
        {
            let exactResignedPredicate = NSPredicate(
                format: "%K == %@",
                #keyPath(InstalledApp.resignedBundleIdentifier), bundleID
            )
            let fallbackPredicate = NSPredicate(
                format: "%K == %@",
                #keyPath(InstalledApp.bundleIdentifier), bundleID
            )
            matchedApp = InstalledApp.first(satisfying: exactResignedPredicate, in: context)
                ?? InstalledApp.first(satisfying: fallbackPredicate, in: context)
        }

        let sideStorePredicate = NSPredicate(
            format: "%K == %@ OR %K == %@",
            #keyPath(InstalledApp.bundleIdentifier), StoreApp.altstoreAppID,
            #keyPath(InstalledApp.resignedBundleIdentifier), StoreApp.altstoreAppID
        )
        let displayApp = matchedApp ?? InstalledApp.first(satisfying: sideStorePredicate, in: context)

        let specificAppName = info.failingAppName
            ?? (matchedApp?.value(forKey: "name") as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)

        let displayAppName: String = {
            if let specificAppName, !specificAppName.isEmpty {
                return specificAppName
            }
            if let fallbackName = (displayApp?.value(forKey: "name") as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !fallbackName.isEmpty
            {
                return fallbackName
            }
            return "SideStore"
        }()

        let displayBundleID: String = {
            if let bundleID = info.failingBundleID, !bundleID.isEmpty {
                return bundleID
            }
            if let fallbackBundleID = (displayApp?.value(forKey: "bundleIdentifier") as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !fallbackBundleID.isEmpty
            {
                return fallbackBundleID
            }
            return StoreApp.altstoreAppID
        }()

        let effectiveFailureTitle: String
        if let specificAppName, !specificAppName.isEmpty {
            effectiveFailureTitle = "Không thể làm mới \(specificAppName)"
        } else {
            effectiveFailureTitle = "Không thể làm mới ứng dụng"
        }

        var cleanUserInfo: [String: String] = [
            NSLocalizedFailureErrorKey: effectiveFailureTitle,
            NSLocalizedDescriptionKey: info.vietnameseDescription
        ]
        if let recovery = info.vietnameseRecovery, !recovery.isEmpty
        {
            cleanUserInfo[NSLocalizedRecoverySuggestionErrorKey] = recovery
        }

        let attrs = loggedError.entity.attributesByName
        if attrs["identifier"] != nil {
            loggedError.setValue(UUID().uuidString, forKey: "identifier")
        }
        if attrs["appName"] != nil {
            loggedError.setValue(displayAppName, forKey: "appName")
        }
        if attrs["appBundleID"] != nil {
            loggedError.setValue(displayBundleID, forKey: "appBundleID")
        }
        if attrs["bundleIdentifier"] != nil {
            loggedError.setValue(displayBundleID, forKey: "bundleIdentifier")
        }
        if attrs["domain"] != nil {
            loggedError.setValue(info.domain, forKey: "domain")
        }
        if let codeAttr = attrs["code"] {
            if codeAttr.attributeType == .integer32AttributeType {
                loggedError.setValue(Int32(clamping: info.code), forKey: "code")
            } else {
                loggedError.setValue(info.code, forKey: "code")
            }
        }
        if attrs["date"] != nil {
            loggedError.setValue(date, forKey: "date")
        }

        let skipKeys: Set<String> = ["identifier", "appName", "appBundleID", "bundleIdentifier", "domain", "code", "date"]

        for (attrName, attrDesc) in attrs
        {
            if skipKeys.contains(attrName) {
                continue
            }

            if attrDesc.attributeType == .transformableAttributeType
            {
                loggedError.setValue(cleanUserInfo as NSDictionary, forKey: attrName)
                if loggedError.userInfo[NSLocalizedDescriptionKey] != nil {
                    break
                }
            }
            else if attrDesc.attributeType == .binaryDataAttributeType
            {
                if let archived = try? NSKeyedArchiver.archivedData(
                    withRootObject: cleanUserInfo as NSDictionary,
                    requiringSecureCoding: true
                ) {
                    loggedError.setValue(archived, forKey: attrName)
                    if loggedError.userInfo[NSLocalizedDescriptionKey] != nil {
                        break
                    }
                }

                if let plistData = try? PropertyListSerialization.data(
                    fromPropertyList: cleanUserInfo,
                    format: .binary,
                    options: 0
                ) {
                    loggedError.setValue(plistData, forKey: attrName)
                    if loggedError.userInfo[NSLocalizedDescriptionKey] != nil {
                        break
                    }
                }
            }
        }

        let relationships = loggedError.entity.relationshipsByName
        if let displayApp, relationships["installedApp"] != nil
        {
            loggedError.setValue(displayApp, forKey: "installedApp")
        }

        Self.populateMissingRequiredAttributes(on: loggedError, fallbackDate: date)
        return matchedApp
    }

    private static func populateMissingRequiredAttributes(on object: NSManagedObject, fallbackDate: Date)
    {
        for (key, attr) in object.entity.attributesByName where !attr.isOptional
        {
            guard object.value(forKey: key) == nil else { continue }
            if let defaultValue = attr.defaultValue
            {
                object.setValue(defaultValue, forKey: key)
                continue
            }
            switch attr.attributeType
            {
            case .stringAttributeType:
                object.setValue(key == "identifier" ? UUID().uuidString : "SideStore", forKey: key)
            case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType:
                object.setValue(0, forKey: key)
            case .booleanAttributeType:
                object.setValue(false, forKey: key)
            case .dateAttributeType:
                object.setValue(fallbackDate, forKey: key)
            case .binaryDataAttributeType:
                object.setValue(Data(), forKey: key)
            case .UUIDAttributeType:
                object.setValue(UUID(), forKey: key)
            default:
                break
            }
        }
    }

    private static func postFailureLocalNotification(appName: String?, body: String) async
    {
        #if !os(tvOS)
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let isForegroundActive = await MainActor.run { UIApplication.shared.applicationState == .active }
        if settings.authorizationStatus == .notDetermined && isForegroundActive
        {
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        }

        let content = UNMutableNotificationContent()
        if let appName, !appName.isEmpty {
            content.title = "⚠️ Lỗi làm mới \(appName)"
        } else {
            content.title = "⚠️ Làm mới ứng dụng thất bại"
        }
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "com.sidestore.shortcut.refresh-error.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        do {
            try await center.add(request)
        } catch {
            debugLog("[ShortcutRefreshAuditRecorder] Failed to schedule local error notification: \(error)")
        }
        #endif
    }
}


@available(iOS 16, tvOS 16, *)
final class Stage1FastProfileHarvester: @unchecked Sendable
{
    static let shared = Stage1FastProfileHarvester()

    enum HarvestOutcome: @unchecked Sendable
    {
        case completed(batches: [PendingProfileBatch], totalCount: Int, partialCommit: Bool, elapsedSeconds: TimeInterval)
        case noActiveApps
        case requiresFullFallback(reason: String)
    }

    struct ManualHarvestOutcome: @unchecked Sendable
    {
        let batches: [PendingProfileBatch]
        let fallbackBundleIDs: [String]
        let requiresFullFallbackReason: String?
        let elapsedSeconds: TimeInterval
    }

    private struct InternalHarvestResult: @unchecked Sendable
    {
        let batches: [PendingProfileBatch]
        let totalCount: Int
        let fallbackBundleIDs: [String]
        let noActiveApps: Bool
        let requiresFullFallbackReason: String?
        let elapsedSeconds: TimeInterval
    }

    private struct UncheckedBox<Value>: @unchecked Sendable
    {
        let value: Value
        init(_ value: Value) { self.value = value }
    }

    private struct AppTarget: Sendable
    {
        let objectID: NSManagedObjectID
        let name: String
        let bundleIdentifier: String
        let resignedBundleIdentifier: String
        let useMainProfile: Bool
        let hasExtensions: Bool
        let fileURL: URL
        let recordedCertSerial: String?

        var trackingIdentifier: String {
            let resigned = self.resignedBundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
            return resigned.isEmpty ? self.bundleIdentifier : resigned
        }
    }

    private struct AppDownloadResult: Sendable
    {
        let target: AppTarget
        let profiles: [Data]?
        let failureReason: String?
        let isAnisetteRejection: Bool
        let isSessionExpired: Bool
    }

    private enum CertVerifyOutcome
    {
        case matched
        case skippedNoLocalCert
        case mismatch(String)
    }

    private enum TimeoutError: LocalizedError
    {
        case timedOut(TimeInterval)
        var errorDescription: String? {
            switch self {
            case .timedOut(let sec):
                return "Stage1 profile download timed out after \(String(format: "%.1fs", sec))"
            }
        }
    }

    private let maxConcurrentDownloads = 5
    private let spawnStaggerNanoseconds: UInt64 = 35_000_000

    private init() {}

    func harvestAllActiveApps() async -> HarvestOutcome
    {
        let result = await self.executeHarvest(
            filterBundleIDs: nil,
            enforceBudget: true,
            allowAutoSurgicalFallback: true,
            onAuthReady: nil,
            onAppHarvested: nil
        )
        if result.noActiveApps {
            return .noActiveApps
        }
        if let reason = result.requiresFullFallbackReason {
            return .requiresFullFallback(reason: reason)
        }
        let isPartial = result.batches.count < result.totalCount
        return .completed(
            batches: result.batches,
            totalCount: result.totalCount,
            partialCommit: isPartial,
            elapsedSeconds: result.elapsedSeconds
        )
    }

    func harvestForManualRefresh(
        bundleIdentifiers: [String],
        onAuthReady: (@Sendable () async -> Void)? = nil,
        onAppHarvested: (@Sendable (_ bundleID: String) async -> Void)? = nil
    ) async -> ManualHarvestOutcome
    {
        let result = await self.executeHarvest(
            filterBundleIDs: bundleIdentifiers,
            enforceBudget: false,
            allowAutoSurgicalFallback: false,
            onAuthReady: onAuthReady,
            onAppHarvested: onAppHarvested
        )
        return ManualHarvestOutcome(
            batches: result.batches,
            fallbackBundleIDs: result.fallbackBundleIDs,
            requiresFullFallbackReason: result.requiresFullFallbackReason,
            elapsedSeconds: result.elapsedSeconds
        )
    }

    private func executeHarvest(
        filterBundleIDs: [String]?,
        enforceBudget: Bool,
        allowAutoSurgicalFallback: Bool,
        onAuthReady: (@Sendable () async -> Void)?,
        onAppHarvested: (@Sendable (_ bundleID: String) async -> Void)?
    ) async -> InternalHarvestResult
    {
        let totalStart = CFAbsoluteTimeGetCurrent()
        let modeTag = enforceBudget ? "Stage1Fast" : "ManualFastRefresh"
        debugLog("[\(modeTag)] Starting fast parallel profile harvest...")

        let loaded = await self.loadTargets(filterBundleIDs: filterBundleIDs)
        let targets = loaded.targets
        let missingDBBundleIDs = loaded.missingBundleIDs

        if targets.isEmpty {
            if filterBundleIDs == nil {
                debugLog("[\(modeTag)] No active apps found.")
                return InternalHarvestResult(
                    batches: [],
                    totalCount: 0,
                    fallbackBundleIDs: [],
                    noActiveApps: true,
                    requiresFullFallbackReason: nil,
                    elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
                )
            } else {
                debugLog("[\(modeTag)] None of the requested bundleIDs exist in DB -> full fallback.")
                return InternalHarvestResult(
                    batches: [],
                    totalCount: filterBundleIDs?.count ?? 0,
                    fallbackBundleIDs: missingDBBundleIDs,
                    noActiveApps: false,
                    requiresFullFallbackReason: "no_db_targets_found",
                    elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
                )
            }
        }
        debugLog("[\(modeTag)] Loaded \(targets.count) target app(s) in \(self.formatElapsed(since: totalStart)).")

        let localCertInfo = self.loadLocalActiveCertificateInfo()
        if !enforceBudget && localCertInfo.derData == nil && Self.normalizeSerial(localCertInfo.serial).isEmpty {
            debugLog("[\(modeTag)] No local active certificate found -> delegating to full pipeline.")
            return InternalHarvestResult(
                batches: [],
                totalCount: targets.count + missingDBBundleIDs.count,
                fallbackBundleIDs: [],
                noActiveApps: false,
                requiresFullFallbackReason: "no_local_active_certificate",
                elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
            )
        }

        let authStart = CFAbsoluteTimeGetCurrent()
        let team: ALTTeam
        var session: ALTAppleAPISession
        let appIDs: [ALTAppID]

        do {
            team = try await AuthManager.shared.getAuthenticatedTeam()
            session = try await AuthManager.shared.getAuthenticatedSession()

            do {
                appIDs = try await self.fetchAppIDsBounded(team: team, session: session, enforceBudget: enforceBudget)
            } catch {
                if Self.isLikelyExpiredSessionError(error),
                   self.hasBudget(atLeast: 6.0, enforceBudget: enforceBudget)
                {
                    debugLog("[\(modeTag)] fetchAppIDs hit session error (\(error.localizedDescription)). Recovering session once...")
                    session = try await AuthManager.shared.recoverFromExpiredSession()
                    appIDs = try await self.fetchAppIDsBounded(team: team, session: session, enforceBudget: enforceBudget)
                }
                else
                {
                    throw error
                }
            }
        } catch {
            debugLog("[\(modeTag)] Auth/fetchAppIDs failed (\(error.localizedDescription)) -> delegating to full fallback.")
            return InternalHarvestResult(
                batches: [],
                totalCount: targets.count + missingDBBundleIDs.count,
                fallbackBundleIDs: [],
                noActiveApps: false,
                requiresFullFallbackReason: "auth_or_appids_failed: \(error.localizedDescription)",
                elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
            )
        }

        debugLog("[\(modeTag)] Auth + fetchAppIDs (\(appIDs.count) portal AppIDs) completed in \(self.formatElapsed(since: authStart)).")
        await onAuthReady?()

        var appIDByExact: [String: ALTAppID] = [:]
        var appIDByLower: [String: ALTAppID] = [:]
        for item in appIDs {
            appIDByExact[item.bundleIdentifier] = item
            appIDByLower[item.bundleIdentifier.lowercased()] = item
        }

        let deviceType = await MainActor.run { DeveloperPortalProxy.currentDeviceType }

        var downloadable: [(target: AppTarget, portalAppIDs: [ALTAppID])] = []
        var fallbackTargets: [AppTarget] = []

        for target in targets {
            if !enforceBudget,
               let localSerial = localCertInfo.serial,
               let recordedSerial = target.recordedCertSerial,
               !Self.normalizeSerial(localSerial).isEmpty,
               !Self.normalizeSerial(recordedSerial).isEmpty,
               Self.normalizeSerial(localSerial) != Self.normalizeSerial(recordedSerial)
            {
                debugLog("[\(modeTag)] Recorded cert serial differs from active cert for '\(target.name)' -> queued for surgical fallback.")
                fallbackTargets.append(target)
                continue
            }

            guard let mainAppID = appIDByExact[target.resignedBundleIdentifier]
                ?? appIDByLower[target.resignedBundleIdentifier.lowercased()] else {
                debugLog("[\(modeTag)] Missing portal AppID for '\(target.name)' (\(target.resignedBundleIdentifier)) -> queued for surgical fallback.")
                fallbackTargets.append(target)
                continue
            }

            if target.hasExtensions && !target.useMainProfile {
                if let extBundleIDs = self.readExtensionBundleIDs(at: target.fileURL), !extBundleIDs.isEmpty {
                    var resolvedIDs: [ALTAppID] = [mainAppID]
                    var allFound = true
                    for extID in extBundleIDs {
                        if let extAppID = appIDByExact[extID] ?? appIDByLower[extID.lowercased()] {
                            resolvedIDs.append(extAppID)
                        } else {
                            allFound = false
                            break
                        }
                    }
                    if allFound {
                        downloadable.append((target, resolvedIDs))
                    } else {
                        debugLog("[\(modeTag)] Extension AppID missing on portal for '\(target.name)' -> queued for surgical fallback.")
                        fallbackTargets.append(target)
                    }
                } else {
                    debugLog("[\(modeTag)] Could not read extension plists for '\(target.name)' -> queued for surgical fallback.")
                    fallbackTargets.append(target)
                }
            } else {
                downloadable.append((target, [mainAppID]))
            }
        }

        guard let firstItem = downloadable.first else {
            debugLog("[\(modeTag)] No matching portal AppIDs found -> full fallback.")
            return InternalHarvestResult(
                batches: [],
                totalCount: targets.count + missingDBBundleIDs.count,
                fallbackBundleIDs: [],
                noActiveApps: false,
                requiresFullFallbackReason: "no_matching_portal_appids",
                elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
            )
        }

        let probeStart = CFAbsoluteTimeGetCurrent()
        var harvestedByBundleID: [String: PendingProfileBatch] = [:]
        var orderedBundleIDs: [String] = []
        var didVerifyLocalCert = false

        var probeResult = await self.downloadProfilesForTarget(
            target: firstItem.target,
            portalAppIDs: firstItem.portalAppIDs,
            deviceType: deviceType,
            team: team,
            session: session,
            allowRetry: true,
            enforceBudget: enforceBudget
        )

        if probeResult.profiles == nil,
           (probeResult.isSessionExpired || Self.isLikelyExpiredSessionText(probeResult.failureReason ?? "")),
           self.hasBudget(atLeast: 6.0, enforceBudget: enforceBudget)
        {
            debugLog("[\(modeTag)] Probe #1 hit session error. Recovering session...")
            if let freshSession = try? await AuthManager.shared.recoverFromExpiredSession() {
                session = freshSession
                probeResult = await self.downloadProfilesForTarget(
                    target: firstItem.target,
                    portalAppIDs: firstItem.portalAppIDs,
                    deviceType: deviceType,
                    team: team,
                    session: session,
                    allowRetry: true,
                    enforceBudget: enforceBudget
                )
            }
        }

        if probeResult.profiles == nil && probeResult.isAnisetteRejection {
            debugLog("[\(modeTag)] Probe #1 hit Apple Anisette rejection -> delegating to full 3-phase failover.")
            return InternalHarvestResult(
                batches: [],
                totalCount: targets.count + missingDBBundleIDs.count,
                fallbackBundleIDs: [],
                noActiveApps: false,
                requiresFullFallbackReason: "anisette_rejection_on_probe",
                elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
            )
        }

        if let firstProfiles = probeResult.profiles,
           let mainProfileData = firstProfiles.first,
           Self.extractEmbeddedPlist(from: mainProfileData) != nil
        {
            let certCheck = self.verifyCertificateMatchesLocal(
                mobileProvisionData: mainProfileData,
                localDerData: localCertInfo.derData,
                localSerial: localCertInfo.serial ?? firstItem.target.recordedCertSerial
            )
            if case .mismatch(let detail) = certCheck {
                debugLog("[\(modeTag)] Certificate mismatch detected on Probe #1 (\(detail)) -> delegating to full cert recovery.")
                return InternalHarvestResult(
                    batches: [],
                    totalCount: targets.count + missingDBBundleIDs.count,
                    fallbackBundleIDs: [],
                    noActiveApps: false,
                    requiresFullFallbackReason: "certificate_mismatch: \(detail)",
                    elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
                )
            }

            didVerifyLocalCert = true
            let firstTrackingID = firstItem.target.trackingIdentifier
            harvestedByBundleID[firstTrackingID] = PendingProfileBatch(
                bundleID: firstTrackingID,
                profiles: firstProfiles,
                app: nil,
                certStatus: nil
            )
            orderedBundleIDs.append(firstTrackingID)
            await onAppHarvested?(firstTrackingID)
            debugLog("[\(modeTag)] Probe #1 '\(firstItem.target.name)' + 0-req cert verify OK in \(self.formatElapsed(since: probeStart)).")
        } else {
            debugLog("[\(modeTag)] Probe #1 '\(firstItem.target.name)' failed (\(probeResult.failureReason ?? "invalid_profile")).")
            fallbackTargets.append(firstItem.target)
        }

        let remainingItems = Array(downloadable.dropFirst())
        var hitBudgetCutoff = false
        var certMismatchReason: String?

        if !remainingItems.isEmpty && !Task.isCancelled {
            let fanoutStart = CFAbsoluteTimeGetCurrent()
            let teamBox = UncheckedBox(team)
            let sessionBox = UncheckedBox(session)
            let deviceTypeBox = UncheckedBox(deviceType)
            let queued = remainingItems.map { (target: $0.target, appIDsBox: UncheckedBox($0.portalAppIDs)) }

            await withTaskGroup(of: AppDownloadResult.self) { group in
                var nextIndex = 0
                let limit = min(self.maxConcurrentDownloads, queued.count)

                while nextIndex < limit {
                    guard !Task.isCancelled, self.hasBudget(atLeast: 2.2, enforceBudget: enforceBudget) else {
                        hitBudgetCutoff = true
                        break
                    }
                    let entry = queued[nextIndex]
                    let staggerIndex = nextIndex
                    nextIndex += 1

                    group.addTask {
                        if staggerIndex > 0 {
                            try? await Task.sleep(nanoseconds: UInt64(staggerIndex) * self.spawnStaggerNanoseconds)
                        }
                        guard !Task.isCancelled else {
                            return AppDownloadResult(
                                target: entry.target,
                                profiles: nil,
                                failureReason: "cancelled",
                                isAnisetteRejection: false,
                                isSessionExpired: false
                            )
                        }
                        return await self.downloadProfilesForTarget(
                            target: entry.target,
                            portalAppIDs: entry.appIDsBox.value,
                            deviceType: deviceTypeBox.value,
                            team: teamBox.value,
                            session: sessionBox.value,
                            allowRetry: true,
                            enforceBudget: enforceBudget
                        )
                    }
                }

                while let result = await group.next() {
                    if let profiles = result.profiles,
                       let mainProfileData = profiles.first,
                       Self.extractEmbeddedPlist(from: mainProfileData) != nil
                    {
                        if !didVerifyLocalCert {
                            let certCheck = self.verifyCertificateMatchesLocal(
                                mobileProvisionData: mainProfileData,
                                localDerData: localCertInfo.derData,
                                localSerial: localCertInfo.serial ?? result.target.recordedCertSerial
                            )
                            if case .mismatch(let detail) = certCheck {
                                certMismatchReason = detail
                                group.cancelAll()
                                break
                            }
                            didVerifyLocalCert = true
                        }
                        let trackingID = result.target.trackingIdentifier
                        harvestedByBundleID[trackingID] = PendingProfileBatch(
                            bundleID: trackingID,
                            profiles: profiles,
                            app: nil,
                            certStatus: nil
                        )
                        orderedBundleIDs.append(trackingID)
                        await onAppHarvested?(trackingID)
                    } else {
                        debugLog("[\(modeTag)] App '\(result.target.name)' failed in fan-out: \(result.failureReason ?? "invalid_profile")")
                        fallbackTargets.append(result.target)
                    }

                    if nextIndex < queued.count {
                        if !Task.isCancelled && self.hasBudget(atLeast: 2.2, enforceBudget: enforceBudget) {
                            let entry = queued[nextIndex]
                            nextIndex += 1
                            group.addTask {
                                guard !Task.isCancelled else {
                                    return AppDownloadResult(
                                        target: entry.target,
                                        profiles: nil,
                                        failureReason: "cancelled",
                                        isAnisetteRejection: false,
                                        isSessionExpired: false
                                    )
                                }
                                return await self.downloadProfilesForTarget(
                                    target: entry.target,
                                    portalAppIDs: entry.appIDsBox.value,
                                    deviceType: deviceTypeBox.value,
                                    team: teamBox.value,
                                    session: sessionBox.value,
                                    allowRetry: true,
                                    enforceBudget: enforceBudget
                                )
                            }
                        } else {
                            hitBudgetCutoff = true
                        }
                    }
                }
            }

            if let mismatchDetail = certMismatchReason {
                debugLog("[\(modeTag)] Certificate mismatch detected during fan-out (\(mismatchDetail)) -> delegating to full cert recovery.")
                return InternalHarvestResult(
                    batches: [],
                    totalCount: targets.count + missingDBBundleIDs.count,
                    fallbackBundleIDs: [],
                    noActiveApps: false,
                    requiresFullFallbackReason: "certificate_mismatch: \(mismatchDetail)",
                    elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
                )
            }

            debugLog("[\(modeTag)] Parallel fan-out finished \(harvestedByBundleID.count)/\(targets.count) app(s) in \(self.formatElapsed(since: fanoutStart)) (budgetCutoff=\(hitBudgetCutoff)).")
        }

        if harvestedByBundleID.isEmpty {
            return InternalHarvestResult(
                batches: [],
                totalCount: targets.count + missingDBBundleIDs.count,
                fallbackBundleIDs: [],
                noActiveApps: false,
                requiresFullFallbackReason: "zero_profiles_harvested",
                elapsedSeconds: CFAbsoluteTimeGetCurrent() - totalStart
            )
        }

        if allowAutoSurgicalFallback && !Task.isCancelled && !fallbackTargets.isEmpty && !hitBudgetCutoff && self.hasBudget(atLeast: 6.5, enforceBudget: enforceBudget) {
            debugLog("[\(modeTag)] Running surgical fallback for \(fallbackTargets.count) remaining app(s)...")
            let recovered = await self.runSurgicalFallback(for: fallbackTargets)
            for batch in recovered {
                if harvestedByBundleID[batch.bundleID] == nil {
                    orderedBundleIDs.append(batch.bundleID)
                }
                harvestedByBundleID[batch.bundleID] = batch
            }
        }

        let harvestedSet = Set(harvestedByBundleID.keys)
        var remainingFallbackIDs = fallbackTargets
            .map { $0.trackingIdentifier }
            .filter { !harvestedSet.contains($0) }
        for missingID in missingDBBundleIDs where !harvestedSet.contains(missingID) && !remainingFallbackIDs.contains(missingID) {
            remainingFallbackIDs.append(missingID)
        }

        let finalBatches = orderedBundleIDs.compactMap { harvestedByBundleID[$0] }
        let elapsed = CFAbsoluteTimeGetCurrent() - totalStart
        let totalCount = targets.count + missingDBBundleIDs.count
        debugLog("[\(modeTag)] DONE: \(finalBatches.count)/\(totalCount) apps harvested in \(String(format: "%.2fs", elapsed)) (fallback=\(remainingFallbackIDs.count)).")

        return InternalHarvestResult(
            batches: finalBatches,
            totalCount: totalCount,
            fallbackBundleIDs: remainingFallbackIDs,
            noActiveApps: false,
            requiresFullFallbackReason: nil,
            elapsedSeconds: elapsed
        )
    }

    private func hasBudget(atLeast seconds: TimeInterval, enforceBudget: Bool) -> Bool
    {
        guard enforceBudget else { return true }
        return OvernightRefreshBudgetClock.shared.hasAtLeast(seconds)
    }

    private func requestTimeout(
        ideal: TimeInterval,
        minimum: TimeInterval,
        reserveAfter: TimeInterval,
        enforceBudget: Bool
    ) -> TimeInterval
    {
        guard enforceBudget else { return max(ideal, 12.0) }
        return OvernightRefreshBudgetClock.shared.clampedTimeout(
            ideal: ideal,
            minimum: minimum,
            reserveAfter: reserveAfter
        )
    }

    private static func makeAppTarget(from app: InstalledApp) -> AppTarget
    {
        AppTarget(
            objectID: app.objectID,
            name: app.name,
            bundleIdentifier: app.bundleIdentifier,
            resignedBundleIdentifier: app.resignedBundleIdentifier,
            useMainProfile: app.useMainProfile,
            hasExtensions: !app.appExtensions.isEmpty,
            fileURL: app.fileURL,
            recordedCertSerial: app.certificateSerialNumber
        )
    }

    private func loadTargets(filterBundleIDs: [String]?) async -> (targets: [AppTarget], missingBundleIDs: [String])
    {
        let context = DatabaseManager.shared.persistentContainer.newBackgroundContext()
        return await context.perform {
            guard let filterBundleIDs else {
                let apps = InstalledApp.fetchAppsForRefreshingAll(in: context)
                return (apps.map { Self.makeAppTarget(from: $0) }, [])
            }

            var resolved: [AppTarget] = []
            var missing: [String] = []
            var seen = Set<String>()

            for bundleID in filterBundleIDs {
                guard seen.insert(bundleID).inserted else { continue }
                let exactResignedPredicate = NSPredicate(
                    format: "%K == %@",
                    #keyPath(InstalledApp.resignedBundleIdentifier), bundleID
                )
                let fallbackPredicate = NSPredicate(
                    format: "%K == %@",
                    #keyPath(InstalledApp.bundleIdentifier), bundleID
                )
                if let app = InstalledApp.first(satisfying: exactResignedPredicate, in: context)
                    ?? InstalledApp.first(satisfying: fallbackPredicate, in: context) {
                    resolved.append(Self.makeAppTarget(from: app))
                } else {
                    missing.append(bundleID)
                }
            }

            return (resolved, missing)
        }
    }

    private func readExtensionBundleIDs(at appBundleURL: URL) -> [String]?
    {
        let pluginsURL = appBundleURL.appendingPathComponent("PlugIns", isDirectory: true)
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: pluginsURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }
        var ids: [String] = []
        for item in contents where item.pathExtension == "appex" {
            let infoPlistURL = item.appendingPathComponent("Info.plist")
            if let dict = NSDictionary(contentsOf: infoPlistURL) as? [String: Any],
               let bundleID = dict["CFBundleIdentifier"] as? String,
               !bundleID.isEmpty {
                ids.append(bundleID)
            }
        }
        return ids
    }

    private func fetchAppIDsBounded(
        team: ALTTeam,
        session: ALTAppleAPISession,
        enforceBudget: Bool
    ) async throws -> [ALTAppID]
    {
        let timeout = self.requestTimeout(ideal: 6.5, minimum: 2.0, reserveAfter: 2.5, enforceBudget: enforceBudget)
        let teamBox = UncheckedBox(team)
        let sessionBox = UncheckedBox(session)
        let boxedResult = try await Self.withTimeout(seconds: timeout) {
            let ids = try await ALTAppleAPI.shared.fetchAppIDs(for: teamBox.value, session: sessionBox.value)
            return UncheckedBox(ids)
        }
        return boxedResult.value
    }

    private func downloadProfilesForTarget(
        target: AppTarget,
        portalAppIDs: [ALTAppID],
        deviceType: ALTDeviceType,
        team: ALTTeam,
        session: ALTAppleAPISession,
        allowRetry: Bool,
        enforceBudget: Bool
    ) async -> AppDownloadResult
    {
        var collected: [Data] = []
        collected.reserveCapacity(portalAppIDs.count)

        for appID in portalAppIDs {
            var lastError: Error?
            let maxAttempts = allowRetry ? 2 : 1

            for attempt in 1...maxAttempts {
                guard self.hasBudget(atLeast: 1.6, enforceBudget: enforceBudget) else {
                    return AppDownloadResult(
                        target: target,
                        profiles: nil,
                        failureReason: "budget_exhausted",
                        isAnisetteRejection: false,
                        isSessionExpired: false
                    )
                }

                let perReqTimeout = self.requestTimeout(ideal: 5.5, minimum: 1.6, reserveAfter: 1.0, enforceBudget: enforceBudget)
                let appIDBox = UncheckedBox(appID)
                let teamBox = UncheckedBox(team)
                let sessionBox = UncheckedBox(session)
                let deviceTypeBox = UncheckedBox(deviceType)

                do {
                    let profileData: Data = try await Self.withTimeout(seconds: perReqTimeout) {
                        let profile = try await ALTAppleAPI.shared.downloadProvisioningProfile(
                            for: appIDBox.value,
                            isTeamProfile: true,
                            deviceType: deviceTypeBox.value,
                            team: teamBox.value,
                            session: sessionBox.value
                        )
                        return profile.data
                    }

                    guard !profileData.isEmpty else {
                        throw NSError(
                            domain: "Stage1FastProfileHarvester",
                            code: -10,
                            userInfo: [NSLocalizedDescriptionKey: "Downloaded provisioning profile is empty"]
                        )
                    }
                    collected.append(profileData)
                    lastError = nil
                    break
                } catch {
                    lastError = error
                    if attempt < maxAttempts,
                       !Self.isLikelyExpiredSessionError(error),
                       !AnisetteProvider.isAppleAnisetteRejectionError(error),
                       self.hasBudget(atLeast: 3.2, enforceBudget: enforceBudget)
                    {
                        try? await Task.sleep(nanoseconds: 200_000_000)
                        continue
                    }
                    break
                }
            }

            if let err = lastError {
                return AppDownloadResult(
                    target: target,
                    profiles: nil,
                    failureReason: err.localizedDescription,
                    isAnisetteRejection: AnisetteProvider.isAppleAnisetteRejectionError(err),
                    isSessionExpired: Self.isLikelyExpiredSessionError(err)
                )
            }
        }

        return AppDownloadResult(
            target: target,
            profiles: collected,
            failureReason: nil,
            isAnisetteRejection: false,
            isSessionExpired: false
        )
    }

    private func loadLocalActiveCertificateInfo() -> (derData: Data?, serial: String?)
    {
        let active = CertificateManager.shared.activeCertificate
            ?? (try? CertificateManager.shared.loadActiveCertificate())
        return (active?.certificate.x509.data, active?.serialNumber)
    }

    private func verifyCertificateMatchesLocal(
        mobileProvisionData: Data,
        localDerData: Data?,
        localSerial: String?
    ) -> CertVerifyOutcome
    {
        let normalizedLocalSerial = Self.normalizeSerial(localSerial)
        guard localDerData != nil || !normalizedLocalSerial.isEmpty else {
            return .skippedNoLocalCert
        }

        guard let plist = Self.extractEmbeddedPlist(from: mobileProvisionData),
              let devCerts = plist["DeveloperCertificates"] as? [Data],
              !devCerts.isEmpty else {
            return .skippedNoLocalCert
        }

        if let localDer = localDerData, devCerts.contains(localDer) {
            return .matched
        }

        if !normalizedLocalSerial.isEmpty {
            for der in devCerts {
                if let x509 = ALTX509Certificate(data: der),
                   Self.normalizeSerial(x509.serialNumber) == normalizedLocalSerial {
                    return .matched
                }
            }
            let portalSerials = devCerts.compactMap { ALTX509Certificate(data: $0)?.serialNumber }
            return .mismatch("local=\(normalizedLocalSerial), portal=\(portalSerials.joined(separator: ","))")
        }

        return .mismatch("der_not_in_profile_developer_certificates")
    }

    private static func extractEmbeddedPlist(from data: Data) -> [String: Any]?
    {
        let startMarker = Data("<plist".utf8)
        let endMarker = Data("</plist>".utf8)
        guard let startRange = data.range(of: startMarker),
              let endRange = data.range(of: endMarker, in: startRange.lowerBound..<data.endIndex) else {
            return nil
        }
        let slice = Data(data[startRange.lowerBound..<endRange.upperBound])
        return (try? PropertyListSerialization.propertyList(from: slice, options: [], format: nil)) as? [String: Any]
    }

    private static func normalizeSerial(_ raw: String?) -> String
    {
        guard let raw else { return "" }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let stripped = String(trimmed.drop(while: { $0 == "0" }))
        return stripped.isEmpty && !trimmed.isEmpty ? "0" : stripped
    }

    private func runSurgicalFallback(for missingTargets: [AppTarget]) async -> [PendingProfileBatch]
    {
        let context = DatabaseManager.shared.persistentContainer.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        let managedApps: [InstalledApp] = await context.perform {
            missingTargets.compactMap { try? context.existingObject(with: $0.objectID) as? InstalledApp }
        }
        guard !managedApps.isEmpty else { return [] }

        final class OpHolder: @unchecked Sendable {
            private let lock = NSLock()
            private var op: BackgroundRefreshAppsOperation?
            private var cancelled = false

            func set(_ operation: BackgroundRefreshAppsOperation) {
                let shouldCancel: Bool = lock.withLock {
                    op = operation
                    return cancelled
                }
                if shouldCancel {
                    operation.cancel()
                }
            }

            func cancel() {
                let target: BackgroundRefreshAppsOperation? = lock.withLock {
                    cancelled = true
                    return op
                }
                target?.cancel()
            }
        }

        let fallbackTimeout = OvernightRefreshBudgetClock.shared.clampedTimeout(ideal: 7.5, minimum: 2.5, reserveAfter: 1.5)
        let appsBox = UncheckedBox(managedApps)
        CellularRefreshManager.shared.stagedBatches = []

        let gate = OneShotContinuationGate<Void>()
        let opHolder = OpHolder()

        let timerTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(fallbackTimeout * 1_000_000_000))
            guard !Task.isCancelled else { return }
            opHolder.cancel()
            gate.resumeOnce(returning: ())
        }
        defer {
            timerTask.cancel()
            opHolder.cancel()
        }

        try? await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                gate.install(continuation)
                guard !Task.isCancelled else {
                    gate.resumeOnce(returning: ())
                    return
                }
                do {
                    let op = try AppManager.shared.backgroundRefresh(appsBox.value, presentsNotifications: false) { _ in
                        gate.resumeOnce(returning: ())
                    }
                    op.ignoresServerNotFoundError = true
                    opHolder.set(op)
                } catch {
                    gate.resumeOnce(returning: ())
                }
            }
        } onCancel: {
            opHolder.cancel()
            gate.resumeOnce(returning: ())
        }

        return CellularRefreshManager.shared.stagedBatches
    }

    private static func isLikelyExpiredSessionError(_ error: Error) -> Bool
    {
        if PipelineExecutor.isAppleSessionExpiredError(error) {
            return true
        }
        let nsError = error as NSError
        if [1100, 20101, 22400, 401].contains(nsError.code) {
            return true
        }
        return Self.isLikelyExpiredSessionText(error.localizedDescription)
    }

    private static func isLikelyExpiredSessionText(_ text: String) -> Bool
    {
        let lower = text.lowercased()
        return lower.contains("session")
            || lower.contains("expired")
            || lower.contains("not authenticated")
            || lower.contains("unauthorized")
            || lower.contains("1100")
            || lower.contains("20101")
            || lower.contains("22400")
    }

    private static func withTimeout<T: Sendable>(
        seconds: TimeInterval,
        operation: @escaping @Sendable () async throws -> T
    ) async throws -> T
    {
        let clamped = max(0.2, seconds)
        return try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(clamped * 1_000_000_000))
                throw TimeoutError.timedOut(clamped)
            }
            guard let first = try await group.next() else {
                throw TimeoutError.timedOut(clamped)
            }
            group.cancelAll()
            return first
        }
    }

    private func formatElapsed(since start: CFAbsoluteTime) -> String
    {
        String(format: "%.2fs", CFAbsoluteTimeGetCurrent() - start)
    }
}

@available(iOS 17.0, tvOS 17.0, *)
struct InstallIPAIntent: AppIntent, ProgressReportingIntent
{
    static var title: LocalizedStringResource = "Install IPA"
    static var description = IntentDescription("Installs an IPA file with SideStore.")
    static var openAppWhenRun = false

    @Parameter(title: "IPA File")
    var ipaFile: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("Install \(\.$ipaFile)")
    }

    init()
    {
        self.progress.completedUnitCount = 0
        self.progress.totalUnitCount = 1
    }

    func perform() async throws -> some IntentResult
    {
        do
        {
            try await DatabaseManager.shared.start()
            await AppBootManager.shared.performBootSequence()
            _ = await CellularRefreshManager.shared.waitForMinimuxerReady(timeout: 5.0)

            let temporaryDirectory = FileManager.default.uniqueTemporaryURL()
            defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

            try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)

            let ipaURL = temporaryDirectory.appendingPathComponent("App.ipa")
            try self.ipaFile.data.write(to: ipaURL)

            let intentProgress = self.progress
            let installGate = OneShotContinuationGate<Void>()

            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                installGate.install(continuation)
                let group = AppManager.shared.install(.url(ipaURL)) { result in
                    installGate.resumeOnce(with: result.map { _ in () })
                }
                intentProgress.addChild(group.progress, withPendingUnitCount: 1)
            }

            return .result()
        }
        catch
        {
            throw IntentError(error)
        }
    }
}


@available(iOS 17.0, tvOS 17.0, *)
extension RefreshAllAppsIntent
{
    actor OperationActor
    {
        private(set) var operation: BackgroundRefreshAppsOperation?

        func set(_ operation: BackgroundRefreshAppsOperation?)
        {
            self.operation = operation
        }
    }
}

@available(iOS 17.0, tvOS 17.0, *)
struct RefreshAllAppsIntent: AppIntent, CustomIntentMigratedAppIntent, PredictableIntent, ProgressReportingIntent, ForegroundContinuableIntent
{
    static let intentClassName = "RefreshAllIntent"
    private static let stage1FailTimestampKey = "SideStore.ShortcutStage1LastFailTimestamp"
    private static let stage1StagedTimestampKey = "SideStore.ShortcutStage1LastStagedTimestamp"
    private static let stage1NoStageCompleteTimestampKey = "SideStore.ShortcutStage1NoStageCompleteTimestamp"

    static var title: LocalizedStringResource = "Refresh All Apps (Wifi/4G)"
    static var description = IntentDescription("Refreshes your sideloaded apps to prevent them from expiring.")

    static var parameterSummary: some ParameterSummary {
        Summary("Refresh All Apps (Wifi/4G)")
    }

    static var predictionConfiguration: some IntentPredictionConfiguration {
        IntentPrediction {
            DisplayRepresentation(
                title: "Refresh All Apps (Wifi/4G)",
                subtitle: ""
            )
        }
    }

    let presentsNotifications: Bool

    private let operationActor = OperationActor()

    init(presentsNotifications: Bool)
    {
        self.presentsNotifications = presentsNotifications

        self.progress.completedUnitCount = 0
        self.progress.totalUnitCount = 1
    }

    init()
    {
        self.init(presentsNotifications: false)
    }

    func perform() async throws -> some IntentResult
    {
        let executionGuard = IntentBackgroundExecutionGuard(name: "com.sidestore.shortcut.refresh-intent")
        await executionGuard.acquireBackgroundAssertion(name: "com.sidestore.shortcut.refresh-intent.bg")

        let runStartDate = Date()
        let nowTimestamp = runStartDate.timeIntervalSince1970
        let defaults = UserDefaults.standard

        let stagedTimestamp = defaults.double(forKey: Self.stage1StagedTimestampKey)
        let hasFreshStage1Token = stagedTimestamp > 0 && (nowTimestamp - stagedTimestamp) < 180.0
        let hasMemoryStagedBatches = CellularRefreshManager.shared.hasRecentStagedBatches
            && !CellularRefreshManager.shared.stagedBatches.isEmpty
        let persistedDiskItems = (hasFreshStage1Token && !hasMemoryStagedBatches)
            ? Stage1DiskPersistence.loadValidItems(maxAgeSeconds: 180.0, now: nowTimestamp)
            : nil

        let isStage2Injection = hasFreshStage1Token && (hasMemoryStagedBatches || persistedDiskItems != nil)

        if !isStage2Injection
        {
            let lastFail = defaults.double(forKey: Self.stage1FailTimestampKey)
            if lastFail > 0 && (nowTimestamp - lastFail) < 35.0
            {
                await StageTransitionKeepAlive.shared.end()
                defaults.removeObject(forKey: Self.stage1FailTimestampKey)
                defaults.removeObject(forKey: Self.stage1StagedTimestampKey)
                Stage1DiskPersistence.clear()
                CellularRefreshManager.shared.stagedBatches = []
                CellularRefreshManager.shared.isShortcutTwoStageMode = false
                debugLog("[RefreshAllAppsIntent] Giai đoạn 1 vừa báo lỗi trước đó, bỏ qua lượt gọi 2 để Phím tắt bật lại 4G/Wi-Fi và tắt VPN ngay.")
                self.markProgressCompleted()
                await executionGuard.endAll()
                return .result()
            }

            let lastNoStageDone = defaults.double(forKey: Self.stage1NoStageCompleteTimestampKey)
            if lastNoStageDone > 0 && (nowTimestamp - lastNoStageDone) < 30.0
            {
                defaults.removeObject(forKey: Self.stage1NoStageCompleteTimestampKey)
                Stage1DiskPersistence.clear()
                debugLog("[RefreshAllAppsIntent] Lượt 1 đã hoàn tất không có gói chờ tiêm, bỏ qua lượt gọi thứ 2.")
                self.markProgressCompleted()
                await executionGuard.endAll()
                return .result()
            }
        }

        await AutomatedExecutionScope.$isUnattendedShortcutTask.withValue(true) {
            OvernightRefreshBudgetClock.shared.arm(budgetSeconds: isStage2Injection ? 26.2 : 25.0)
            defer {
                OvernightRefreshBudgetClock.shared.disarm()
            }

            do
            {
                if isStage2Injection
                {
                    await StageTransitionKeepAlive.shared.holdForStage2Transition(maxSeconds: 28.5)

                    defaults.removeObject(forKey: Self.stage1StagedTimestampKey)
                    defaults.removeObject(forKey: Self.stage1FailTimestampKey)
                    defaults.removeObject(forKey: Self.stage1NoStageCompleteTimestampKey)
                    Stage1DiskPersistence.clear()

                    try await self.runStage2WithHardSafetyTimeout(
                        seconds: 26.2,
                        stage1Timestamp: stagedTimestamp,
                        persistedFallbackItems: persistedDiskItems
                    )
                    await StageTransitionKeepAlive.shared.end()
                }
                else
                {
                    await StageTransitionKeepAlive.shared.end()

                    defaults.removeObject(forKey: Self.stage1StagedTimestampKey)
                    defaults.removeObject(forKey: Self.stage1FailTimestampKey)
                    defaults.removeObject(forKey: Self.stage1NoStageCompleteTimestampKey)
                    Stage1DiskPersistence.clear()
                    CellularRefreshManager.shared.stagedBatches = []

                    try await self.runStage1OrWifiWithWatchdog(backgroundSeconds: 26.2, runStartDate: runStartDate)
                }
            }
            catch
            {
                await StageTransitionKeepAlive.shared.end()
                await AnisetteProvider.cancelActiveRaceSessions()

                defaults.removeObject(forKey: Self.stage1StagedTimestampKey)
                defaults.removeObject(forKey: Self.stage1NoStageCompleteTimestampKey)
                Stage1DiskPersistence.clear()
                CellularRefreshManager.shared.stagedBatches = []
                CellularRefreshManager.shared.isShortcutTwoStageMode = false
                CellularRefreshManager.shared.isActivelyInjectingInBackground = false

                if !isStage2Injection
                {
                    defaults.set(Date().timeIntervalSince1970, forKey: Self.stage1FailTimestampKey)
                }

                let auditGate = OneShotContinuationGate<Void>()
                let auditWorker = Task {
                    await ShortcutRefreshAuditRecorder.recordFailureAndNotify(error: error, since: runStartDate)
                    auditGate.resumeOnce(returning: ())
                }
                let auditTimeout = Task {
                    try? await Task.sleep(nanoseconds: 1_400_000_000)
                    auditGate.resumeOnce(returning: ())
                }
                try? await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
                    auditGate.install(cont)
                }
                auditTimeout.cancel()
                _ = auditWorker

                let cleanError = IntentError(error)
                debugLog("[RefreshAllAppsIntent] Đã ghi lỗi & bắn thông báo an toàn để Phím tắt chạy tiếp tới cuối (Bật 4G/Wi-Fi & Tắt VPN): \(cleanError.message)")
            }
        }

        self.markProgressCompleted()
        await executionGuard.endAll()
        return .result()
    }

    private func markProgressCompleted()
    {
        if self.progress.completedUnitCount < self.progress.totalUnitCount
        {
            self.progress.completedUnitCount = self.progress.totalUnitCount
        }
    }
}

@available(iOS 17.0, tvOS 17.0, *)
private extension RefreshAllAppsIntent
{
    func runStage2WithHardSafetyTimeout(
        seconds: TimeInterval,
        stage1Timestamp: TimeInterval,
        persistedFallbackItems: [Stage1DiskPersistence.PersistedBatchItem]?
    ) async throws
    {
        let gate = OneShotContinuationGate<Void>()
        let lease = ExecutionLease()

        let workerTask = Task {
            do
            {
                try await self.performStage2BatchInjection(
                    lease: lease,
                    stage1Timestamp: stage1Timestamp,
                    persistedFallbackItems: persistedFallbackItems
                )
                gate.resumeOnce(returning: ())
            }
            catch
            {
                gate.resumeOnce(throwing: error)
            }
        }

        let timeoutTask = Task {
            do
            {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                guard !Task.isCancelled else { return }
                lease.invalidate()
                gate.resumeOnce(
                    throwing: IntentError(
                        message: "Quá thời gian tiêm chứng chỉ ở Giai đoạn 2. Hãy kiểm tra LocalDevVPN đã được kết nối ổn định và tệp ghép đôi (Pairing file) còn hiệu lực.",
                        code: 2002
                    )
                )
                workerTask.cancel()
            }
            catch
            {
            }
        }

        defer
        {
            lease.invalidate()
            workerTask.cancel()
            timeoutTask.cancel()
        }

        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                gate.install(continuation)
            }
        } onCancel: {
            lease.invalidate()
            gate.resumeOnce(throwing: IntentError(message: "Tác vụ tiêm chứng chỉ ở Giai đoạn 2 đã bị hủy giữa chừng.", code: 2005))
            workerTask.cancel()
            timeoutTask.cancel()
        }
    }

    func runStage1OrWifiWithWatchdog(backgroundSeconds: TimeInterval, runStartDate: Date) async throws
    {
        let gate = OneShotContinuationGate<Void>()

        let workerTask = Task {
            do
            {
                try await self.performStage1OrWifiRefresh(runStartDate: runStartDate)
                gate.resumeOnce(returning: ())
            }
            catch
            {
                gate.resumeOnce(throwing: error)
            }
        }

        let watchdogTask = Task {
            do
            {
                try await Task.sleep(nanoseconds: UInt64(backgroundSeconds * 1_000_000_000))
                guard !Task.isCancelled, !gate.isResolved else { return }

                let operation = await self.operationActor.operation
                operation?.presentsFinishedNotification = false

                let isDeviceLocked = await MainActor.run { !UIApplication.shared.isProtectedDataAvailable }
                if isDeviceLocked || AutomatedExecutionScope.hasActiveAutomatedSession
                {
                    gate.resumeOnce(
                        throwing: IntentError(
                            message: "Quá thời gian tải chứng chỉ dưới nền do mạng phản hồi chậm. Phím tắt vẫn tự động khôi phục lại mạng an toàn.",
                            code: 2003
                        )
                    )
                    await self.operationActor.operation?.cancel()
                    await AnisetteProvider.cancelActiveRaceSessions()
                    workerTask.cancel()
                    return
                }

                let lockScreenFallbackTask = Task {
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    guard !Task.isCancelled, !gate.isResolved else { return }
                    gate.resumeOnce(
                        throwing: IntentError(
                            message: "Quá thời gian tải chứng chỉ dưới nền do mạng di động phản hồi chậm. Vui lòng thử lại khi sóng 4G/Wi-Fi ổn định hơn.",
                            code: 2003
                        )
                    )
                    await self.operationActor.operation?.cancel()
                    workerTask.cancel()
                }
                defer { lockScreenFallbackTask.cancel() }

                do
                {
                    try await self.requestToContinueInForeground()
                    lockScreenFallbackTask.cancel()
                }
                catch
                {
                    lockScreenFallbackTask.cancel()
                    gate.resumeOnce(
                        throwing: IntentError(
                            message: "Quá thời gian tải chứng chỉ dưới nền do mạng di động phản hồi chậm. Vui lòng thử lại khi sóng 4G/Wi-Fi ổn định hơn.",
                            code: 2003
                        )
                    )
                    await self.operationActor.operation?.cancel()
                    workerTask.cancel()
                }
            }
            catch
            {
            }
        }

        defer
        {
            workerTask.cancel()
            watchdogTask.cancel()
        }

        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                gate.install(continuation)
            }
        } onCancel: {
            gate.resumeOnce(throwing: IntentError(message: "Tác vụ làm mới ứng dụng đã bị hủy giữa chừng.", code: 2005))
            Task {
                await self.operationActor.operation?.cancel()
            }
            workerTask.cancel()
            watchdogTask.cancel()
        }
    }

    func performStage2BatchInjection(
        lease: ExecutionLease,
        stage1Timestamp: TimeInterval,
        persistedFallbackItems: [Stage1DiskPersistence.PersistedBatchItem]?
    ) async throws
    {
        CellularRefreshManager.shared.isShortcutTwoStageMode = false
        CellularRefreshManager.shared.isActivelyInjectingInBackground = true
        resetRemotePairingPortResolveThrottle()

        defer {
            lease.performIfActive {
                CellularRefreshManager.shared.isActivelyInjectingInBackground = false
                CellularRefreshManager.shared.isShortcutTwoStageMode = false
                CellularRefreshManager.shared.stagedBatches = []
            }
        }

        let rawBatches = CellularRefreshManager.shared.stagedBatches
        let fallbackItems = persistedFallbackItems ?? []
        guard !rawBatches.isEmpty || !fallbackItems.isEmpty else {
            return
        }

        let stage2StartTime = CFAbsoluteTimeGetCurrent()

        // Khởi động CoreData và Boot song song ngay trong lúc chờ tuyến VPN ổn định.
        let stage2BootTask = Task(priority: .userInitiated) { () throws -> Void in
            try await DatabaseManager.shared.start()
            await AppBootManager.shared.performBootSequence()
        }
        defer { stage2BootTask.cancel() }

        let settleSnapshot = await NetworkRouteStabilizer.waitForPostCellularVPNSettle(maxWaitSeconds: 7.0)
        try Task.checkCancellation()
        guard lease.isActive else { throw CancellationError() }

        if !settleSnapshot.usesWifi && !settleSnapshot.tunnels.hasAnyActiveTunnel
        {
            throw IntentError(
                message: "Chưa phát hiện kết nối LocalDevVPN (StosVPN) ở Giai đoạn 2. Hãy đảm bảo bước \"Kết nối vào LocalDevVPN\" trong Phím tắt hoạt động bình thường.",
                code: 2001
            )
        }

        try await stage2BootTask.value
        try Task.checkCancellation()
        guard lease.isActive else { throw CancellationError() }

        // Kiểm tra Minimuxer sẵn sàng song song với bước ánh xạ InstalledApp trong CoreData.
        let muxerReadyTask = Task<Bool, Never>(priority: .userInitiated) {
            await minimuxer.network.refreshEndpoint()
            return await CellularRefreshManager.shared.waitForMinimuxerReady(timeout: 3.5)
        }
        defer { muxerReadyTask.cancel() }

        let completedTracker = LockedStringSet()

        let dbContext = DatabaseManager.shared.persistentContainer.newBackgroundContext()
        dbContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        let batches: [PendingProfileBatch] = await dbContext.perform {
            if !rawBatches.isEmpty
            {
                return rawBatches.map { batch in
                    let existingByObjectID: InstalledApp? = batch.app.flatMap {
                        try? dbContext.existingObject(with: $0.objectID) as? InstalledApp
                    }
                    let exactResignedPredicate = NSPredicate(
                        format: "%K == %@",
                        #keyPath(InstalledApp.resignedBundleIdentifier), batch.bundleID
                    )
                    let fallbackPredicate = NSPredicate(
                        format: "%K == %@",
                        #keyPath(InstalledApp.bundleIdentifier), batch.bundleID
                    )
                    let resolvedApp = existingByObjectID
                        ?? InstalledApp.first(satisfying: exactResignedPredicate, in: dbContext)
                        ?? InstalledApp.first(satisfying: fallbackPredicate, in: dbContext)
                        ?? batch.app
                    return PendingProfileBatch(
                        bundleID: batch.bundleID,
                        profiles: batch.profiles,
                        app: resolvedApp,
                        certStatus: batch.certStatus
                    )
                }
            }
            else
            {
                return fallbackItems.map { item in
                    let exactResignedPredicate = NSPredicate(
                        format: "%K == %@",
                        #keyPath(InstalledApp.resignedBundleIdentifier), item.bundleID
                    )
                    let fallbackPredicate = NSPredicate(
                        format: "%K == %@",
                        #keyPath(InstalledApp.bundleIdentifier), item.bundleID
                    )
                    let resolvedApp = InstalledApp.first(satisfying: exactResignedPredicate, in: dbContext)
                        ?? InstalledApp.first(satisfying: fallbackPredicate, in: dbContext)
                    return PendingProfileBatch(
                        bundleID: item.bundleID,
                        profiles: item.profiles,
                        app: resolvedApp,
                        certStatus: nil
                    )
                }
            }
        }

        let isMinimuxerReady = await muxerReadyTask.value
        try Task.checkCancellation()
        guard lease.isActive else { throw CancellationError() }

        let injectContext = StandaloneOperationContext(steps: .injectBatchProfiles, dbBackgroundContext: dbContext)
        let injectOp = try InjectBatchProfilesOperation(
            batches: batches,
            context: injectContext,
            skipCellularToggle: true,
            minimuxerAlreadyReady: isMinimuxerReady,
            onAppCompleted: { bundleID in
                completedTracker.insert(bundleID)
            }
        )

        do
        {
            try await injectOp.execute()

            let didCommitCleanly = lease.performIfActive {
                CellularRefreshManager.shared.stagedBatches = []
            }

            if didCommitCleanly
            {
                await ShortcutRefreshAuditRecorder.recordStage2Success(
                    stage1Timestamp: stage1Timestamp,
                    in: dbContext
                )

                if let sideStoreApp = batches.first(where: { $0.app?.bundleIdentifier == StoreApp.altstoreAppID || $0.bundleID == StoreApp.altstoreAppID || $0.bundleID.isAltStoreAppID })?.app
                {
                    do {
                        let notifContext = StandaloneOperationContext(steps: .scheduleExpirationWarningNotification, dbBackgroundContext: dbContext)
                        let scheduleNotifOp = try ScheduleExpirationWarningNotificationOperation(
                            installedApp: sideStoreApp,
                            context: notifContext
                        )
                        try await scheduleNotifOp.execute()
                    } catch {
                        debugLog("[RefreshAllAppsIntent] Non-fatal expiration warning reschedule skipped: \(error)")
                    }
                }

                if (CFAbsoluteTimeGetCurrent() - stage2StartTime) < 18.5
                {
                    await WidgetDataManager.publishCurrentInstalledApps(in: dbContext)
                }
                else
                {
                    Task.detached {
                        let widgetContext = DatabaseManager.shared.persistentContainer.newBackgroundContext()
                        await WidgetDataManager.publishCurrentInstalledApps(in: widgetContext)
                    }
                }
            }
        }
        catch
        {
            if !completedTracker.snapshot().isEmpty
            {
                Task.detached {
                    let widgetContext = DatabaseManager.shared.persistentContainer.newBackgroundContext()
                    await WidgetDataManager.publishCurrentInstalledApps(in: widgetContext)
                }
            }
            throw error
        }
    }

    static func resetSharedURLSessionBounded(maxSeconds: TimeInterval = 0.35) async
    {
        let gate = OneShotContinuationGate<Void>()
        Task {
            await URLSession.shared.reset()
            gate.resumeOnce(returning: ())
        }
        let timer = Task {
            try? await Task.sleep(nanoseconds: UInt64(maxSeconds * 1_000_000_000))
            gate.resumeOnce(returning: ())
        }
        try? await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            gate.install(cont)
        }
        timer.cancel()
    }

    func performStage1OrWifiRefresh(runStartDate: Date) async throws
    {
        let localBootTask = Task(priority: .userInitiated) { () throws -> Void in
            AnisetteBackgroundFileProtection.relaxSideStoreIdentityDirectories()
            _ = AnisetteConfigManager.shared.currentIdentitySnapshot()
            try await DatabaseManager.shared.start()
            await AppBootManager.shared.performBootSequence()
            AuthManager.shared.warmUpCredentialsCache()
        }

        let routeSnapshot = await NetworkRouteStabilizer.waitForStage1InternetReady(maxWaitSeconds: 4.8)
        if !routeSnapshot.isSatisfied
        {
            localBootTask.cancel()
            throw IntentError(
                message: "Không có kết nối Internet (Dữ liệu di động 4G hoặc Wi-Fi chưa sẵn sàng) để tải chứng chỉ gia hạn.",
                code: 2006
            )
        }

        if !routeSnapshot.usesWifi {
            CellularRefreshManager.shared.isShortcutTwoStageMode = true
        }

        let anisettePrewarmTask = Task(priority: .userInitiated) {
            await AutomatedExecutionScope.$isUnattendedShortcutTask.withValue(true) {
                await AnisetteProvider.prewarmForAutomatedRefreshIfNeeded()
            }
        }
        defer { anisettePrewarmTask.cancel() }

        try await localBootTask.value
        await minimuxer.network.refreshEndpoint()

        if routeSnapshot.usesWifi && !routeSnapshot.usesCellular && !minimuxer.network.isWifiSatisfied {
            for _ in 0..<5 {
                try? await Task.sleep(nanoseconds: 100_000_000)
                await minimuxer.network.refreshEndpoint()
                if minimuxer.network.isWifiSatisfied { break }
            }
        }

        let isWifiTrulyActive = routeSnapshot.usesWifi
            && !routeSnapshot.usesCellular
            && minimuxer.network.isWifiSatisfied
        var isFourGMode = !isWifiTrulyActive

        if isFourGMode {
            CellularRefreshManager.shared.isShortcutTwoStageMode = true
            CellularRefreshManager.shared.isActivelyInjectingInBackground = false
            CellularRefreshManager.shared.stagedBatches = []
        } else {
            CellularRefreshManager.shared.isShortcutTwoStageMode = false
            CellularRefreshManager.shared.isActivelyInjectingInBackground = true
            resetRemotePairingPortResolveThrottle()
            let muxerWaitSeconds: TimeInterval = routeSnapshot.tunnels.hasAnyActiveTunnel ? 3.0 : 1.2
            let muxerReady = await CellularRefreshManager.shared.waitForMinimuxerReady(timeout: muxerWaitSeconds)
            if !muxerReady {
                let latestRoute = await NetworkRouteStabilizer.currentSnapshot()
                if !latestRoute.usesWifi || latestRoute.usesCellular || !latestRoute.tunnels.hasAnyActiveTunnel {
                    debugLog("[RefreshAllAppsIntent] Wi-Fi active without LocalDevVPN tunnel or late 4G handoff; switching dynamically to Shortcut Stage 1 staging mode.")
                    isFourGMode = true
                    CellularRefreshManager.shared.isActivelyInjectingInBackground = false
                    CellularRefreshManager.shared.isShortcutTwoStageMode = true
                    CellularRefreshManager.shared.stagedBatches = []
                }
            }
        }
        defer {
            CellularRefreshManager.shared.isActivelyInjectingInBackground = false
        }

        do {
            do {
                let didHaveApps = try await self.executeSingleBackgroundRefreshAttempt(isFourGMode: isFourGMode)
                if !didHaveApps {
                    anisettePrewarmTask.cancel()
                    CellularRefreshManager.shared.isShortcutTwoStageMode = false
                    UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.stage1NoStageCompleteTimestampKey)
                    return
                }
            } catch {
                let elapsedSoFar = Date().timeIntervalSince(runStartDate)
                let canRetryHandoff = !Task.isCancelled
                    && elapsedSoFar < 17.5
                    && OvernightRefreshBudgetClock.shared.hasAtLeast(7.2)
                    && Self.shouldRetryStage1AfterEarlyFailure(error)

                guard canRetryHandoff else {
                    throw error
                }

                debugLog("[RefreshAllAppsIntent] Stage 1 hit early Apple/route handoff hiccup at \(String(format: "%.2fs", elapsedSoFar)) (\(error.localizedDescription)); retrying cleanly...")
                await ShortcutRefreshAuditRecorder.removePrematureStage1SuccessAttempt(since: runStartDate)
                await Self.resetSharedURLSessionBounded(maxSeconds: 0.30)
                try? await Task.sleep(nanoseconds: 350_000_000)

                let retryRoute = await NetworkRouteStabilizer.waitForStage1InternetReady(maxWaitSeconds: 2.0)
                await minimuxer.network.refreshEndpoint()
                let retryWifiActive = retryRoute.usesWifi && !retryRoute.usesCellular && minimuxer.network.isWifiSatisfied
                isFourGMode = !retryWifiActive
                CellularRefreshManager.shared.isShortcutTwoStageMode = isFourGMode
                CellularRefreshManager.shared.isActivelyInjectingInBackground = !isFourGMode
                CellularRefreshManager.shared.stagedBatches = []

                _ = try await self.executeSingleBackgroundRefreshAttempt(isFourGMode: isFourGMode, attachProgress: false)
            }

            CellularRefreshManager.shared.isShortcutTwoStageMode = false

            if isFourGMode && !CellularRefreshManager.shared.stagedBatches.isEmpty
            {
                await ShortcutRefreshAuditRecorder.removePrematureStage1SuccessAttempt(since: runStartDate)
                let stagedNow = Date().timeIntervalSince1970
                Stage1DiskPersistence.save(batches: CellularRefreshManager.shared.stagedBatches, timestamp: stagedNow)
                UserDefaults.standard.set(stagedNow, forKey: Self.stage1StagedTimestampKey)
                await StageTransitionKeepAlive.shared.holdForStage2Transition(maxSeconds: 25.0)
            }
            else
            {
                UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.stage1NoStageCompleteTimestampKey)
            }
        } catch {
            CellularRefreshManager.shared.isShortcutTwoStageMode = false
            CellularRefreshManager.shared.stagedBatches = []
            throw error
        }
    }

    func executeSingleBackgroundRefreshAttempt(isFourGMode: Bool, attachProgress: Bool = true) async throws -> Bool
    {
        if isFourGMode
        {
            let outcome = await Stage1FastProfileHarvester.shared.harvestAllActiveApps()
            switch outcome
            {
            case .noActiveApps:
                return false
            case .completed(let batches, let totalCount, let partialCommit, let elapsed):
                CellularRefreshManager.shared.stagedBatches = batches
                debugLog("[RefreshAllAppsIntent] Stage 1 Fast-Path harvested \(batches.count)/\(totalCount) app(s) in \(String(format: "%.2fs", elapsed)) (partial=\(partialCommit)).")
                return true
            case .requiresFullFallback(let reason):
                debugLog("[RefreshAllAppsIntent] Stage 1 Fast-Path delegating to standard backgroundRefresh (\(reason)).")
                CellularRefreshManager.shared.stagedBatches = []
            }
        }

        let context = DatabaseManager.shared.persistentContainer.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        let installedApps = await context.perform { InstalledApp.fetchAppsForRefreshingAll(in: context) }

        guard !installedApps.isEmpty else {
            return false
        }

        let refreshGate = OneShotContinuationGate<Void>()

        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                refreshGate.install(continuation)

                do {
                    let operation = try AppManager.shared.backgroundRefresh(installedApps, presentsNotifications: false) { result in
                        do
                        {
                            let results = try result.get()

                            var firstNonCancelError: (any Error)?
                            var fallbackFailureError: (any Error)?

                            for (_, appResult) in results
                            {
                                guard case let .failure(error) = appResult else { continue }
                                if fallbackFailureError == nil
                                {
                                    fallbackFailureError = error
                                }
                                if !PipelineExecutor.isCancellationError(error) && firstNonCancelError == nil
                                {
                                    firstNonCancelError = error
                                }
                            }

                            if let realError = firstNonCancelError ?? fallbackFailureError
                            {
                                throw realError
                            }

                            refreshGate.resumeOnce(returning: ())
                        }
                        catch OperationError.noInstalledApps
                        {
                            refreshGate.resumeOnce(returning: ())
                        }
                        catch
                        {
                            refreshGate.resumeOnce(throwing: error)
                        }
                    }

                    operation.ignoresServerNotFoundError = isFourGMode

                    if attachProgress && self.progress.completedUnitCount == 0 {
                        self.progress.addChild(operation.progress, withPendingUnitCount: 1)
                    }

                    Task {
                        await self.operationActor.set(operation)
                    }
                } catch OperationError.noInstalledApps {
                    refreshGate.resumeOnce(returning: ())
                } catch {
                    refreshGate.resumeOnce(throwing: error)
                }
            }
        } onCancel: {
            Task {
                await self.operationActor.operation?.cancel()
            }
            refreshGate.resumeOnce(throwing: CancellationError())
        }

        return true
    }

    static func shouldRetryStage1AfterEarlyFailure(_ error: any Error) -> Bool
    {
        if AnisetteProvider.isAlreadyFailoverHandledError(error) {
            return false
        }
        if AnisetteProvider.isAppleAnisetteRejectionError(error) {
            return false
        }
        if PipelineExecutor.isAppleSessionExpiredError(error) {
            return false
        }
        let lower = "\(error.localizedDescription) \(String(describing: error))".lowercased()
        if lower.contains("anisette")
            || lower.contains("maximum number of app ids")
            || lower.contains("more than 3 apps")
            || lower.contains("revoked")
            || lower.contains("not signed in")
            || lower.contains("no active account")
            || lower.contains("invalid credentials")
            || lower.contains("incorrect")
        {
            return false
        }
        return true
    }
}
