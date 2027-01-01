
//
//  SideJITServerConfigView.swift
//  SideStore
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
#if !os(tvOS)
import WebKit
import Network
import Compression
#endif

private enum SideJITCSSTheme {
    static let white = Color.white
    static let cardBackground = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 27/255, green: 31/255, blue: 48/255, alpha: 1.0)
            : UIColor.white
    })
    static let pureBlack = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 243/255, green: 246/255, blue: 252/255, alpha: 1.0)
            : UIColor(red: 15/255, green: 20/255, blue: 32/255, alpha: 1.0)
    })
    static let subText = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 175/255, green: 186/255, blue: 210/255, alpha: 1.0)
            : UIColor(red: 82/255, green: 92/255, blue: 112/255, alpha: 1.0)
    })
    static let light = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 36/255, green: 42/255, blue: 62/255, alpha: 1.0)
            : UIColor(red: 245/255, green: 248/255, blue: 255/255, alpha: 1.0)
    })
    static let border = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.11)
            : UIColor(red: 220/255, green: 226/255, blue: 236/255, alpha: 1.0)
    })
    static let innerBorder = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.09)
            : UIColor(red: 222/255, green: 229/255, blue: 240/255, alpha: 1.0)
    })
    static let cardShadow = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.black.withAlphaComponent(0.32)
            : UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.09)
    })
    static let blue = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 1.0)
            : UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1.0)
    })
    static let purple = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 1.0)
            : UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0)
    })
    static let green = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 56/255, green: 212/255, blue: 96/255, alpha: 1.0)
            : UIColor(red: 36/255, green: 162/255, blue: 68/255, alpha: 1.0)
    })
    static let orange = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 154/255, blue: 56/255, alpha: 1.0)
            : UIColor(red: 245/255, green: 122/255, blue: 16/255, alpha: 1.0)
    })
    static let red = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 88/255, blue: 104/255, alpha: 1.0)
            : UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0)
    })
    static let magenta = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 82/255, blue: 142/255, alpha: 1.0)
            : UIColor(red: 228/255, green: 30/255, blue: 99/255, alpha: 1.0)
    })
    static let dark = pureBlack

    static let bgGradientStart = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 17/255, green: 19/255, blue: 31/255, alpha: 1.0)
            : UIColor(red: 243/255, green: 226/255, blue: 255/255, alpha: 1.0)
    })
    static let bgGradientEnd = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 12/255, green: 23/255, blue: 38/255, alpha: 1.0)
            : UIColor(red: 224/255, green: 246/255, blue: 255/255, alpha: 1.0)
    })

    static let heroStart = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 22/255, green: 106/255, blue: 228/255, alpha: 0.92)
            : UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.95)
    })
    static let heroEnd = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 98/255, green: 54/255, blue: 184/255, alpha: 0.90)
            : UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.92)
    })

    static var accentUnderlineGradient: LinearGradient {
        LinearGradient(
            colors: [blue, purple],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static let cornerRadius: CGFloat = 18.0
    static let innerCornerRadius: CGFloat = 14.0
}

private struct SideJITBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .offset(x: configuration.isPressed ? 3 : 0, y: configuration.isPressed ? -1 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

enum SideJITConnectionStatus: Equatable {
    case disabled
    case ready(latencyMs: Int, address: String)
    case discovering
    case disconnected(reason: String)
    case checking
    
    var color: Color {
        switch self {
        case .disabled: return SideJITCSSTheme.subText
        case .ready: return SideJITCSSTheme.green
        case .discovering, .checking: return SideJITCSSTheme.orange
        case .disconnected: return SideJITCSSTheme.red
        }
    }
    
    var title: String {
        switch self {
        case .disabled: return "Đã tắt"
        case .ready(let latency, _): return "Sẵn sàng (\(latency) ms)"
        case .discovering: return "Đang dò tìm Bonjour…"
        case .checking: return "Đang kiểm tra kết nối…"
        case .disconnected: return "Không thể kết nối"
        }
    }
}

struct SideJITResponseLog: Identifiable {
    let id = UUID()
    let timestamp: Date
    let endpoint: String
    let httpMethod: String
    let statusCode: Int
    let latencyMs: Int
    let rawPayload: String
    
    var isSuccess: Bool {
        statusCode >= 200 && statusCode < 300
    }
    
    var prettyPayload: String {
        rawPayload.prettyPrintedJSON
    }
}

public extension String {
    var prettyPrintedJSON: String {
        guard let data = self.data(using: .utf8),
              let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []),
              let prettyData = try? JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted, .sortedKeys]),
              let prettyString = String(data: prettyData, encoding: .utf8) else {
            return self
        }
        return prettyString
    }
}

enum SideJITDiagnosticAction: Equatable {
    case ping
    case refresh
    case version
}

struct SideJITServerConfigView: View {
    @State private var isServerEnabled: Bool = UserDefaults.standard.isSideJITServerEnabled
    @State private var customAddress: String = UserDefaults.standard.textInputSideJITServerurl ?? ""
    @State private var resolvedAddress: String = ""
    @State private var connectionStatus: SideJITConnectionStatus = UserDefaults.standard.isSideJITServerEnabled ? .checking : .disabled
    @State private var latestLog: SideJITResponseLog? = nil
    @State private var activeAction: SideJITDiagnosticAction? = nil
    @State private var showCopiedToast = false
    @State private var animateHero = false

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                gradient: Gradient(colors: [SideJITCSSTheme.bgGradientStart, SideJITCSSTheme.bgGradientEnd]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 18) {
                    heroBannerSection
                    headerSection
                    statusSection
                    configurationSection
                    diagnosticActionsSection
                    if let log = latestLog {
                        responseInspectorSection(log: log)
                    }
                    aboutSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 50)
            }
            
            if showCopiedToast {
                copiedToastView
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .navigationTitle("")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(true)
        #endif
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                animateHero = true
            }
            refreshServerState()
        }
    }
    
    private var heroBannerSection: some View {
        ZStack(alignment: .topTrailing) {
            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 110, height: 110)
                .offset(x: 32, y: -42)

            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 30, height: 30)
                        Image(systemName: "bolt.shield.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }

                    Text("SideJITServer")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(SideJITCSSTheme.white)
                        .shadow(color: Color.black.opacity(0.28), radius: 4, x: 0, y: 2)
                        .multilineTextAlignment(.center)
                }
                
                Text("Kích hoạt biên dịch JIT tốc độ cao cho ứng dụng trên iOS 17+")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(SideJITCSSTheme.white.opacity(0.96))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 28)
        }
        .background(
            LinearGradient(
                gradient: Gradient(colors: [SideJITCSSTheme.heroStart, SideJITCSSTheme.heroEnd]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.32), lineWidth: 1.2)
        )
        .shadow(color: SideJITCSSTheme.blue.opacity(0.26), radius: 14, x: 0, y: 7)
        .opacity(animateHero ? 1.0 : 0.0)
        .offset(y: animateHero ? 0 : -10)
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("KÍCH HOẠT DỊCH VỤ", icon: "power.circle.fill")
            
            cssCard {
                Toggle(isOn: $isServerEnabled) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [SideJITCSSTheme.blue.opacity(0.16), SideJITCSSTheme.purple.opacity(0.16)]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 38, height: 38)
                            
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.blue)
                        }
                        
                        VStack(alignment: .leading, spacing: 2.5) {
                            Text("Bật máy chủ SideJITServer")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Text("Bắt buộc để kích hoạt JIT trên iOS 17 trở lên")
                                .font(.system(size: 12.2, weight: .medium))
                                .foregroundColor(SideJITCSSTheme.subText)
                        }
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: SideJITCSSTheme.blue))
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .onChange(of: isServerEnabled) { newValue in
                    UserDefaults.standard.isSideJITServerEnabled = newValue
                    if newValue {
                        refreshServerState()
                    } else {
                        connectionStatus = .disabled
                        resolvedAddress = ""
                    }
                }
            }
        }
    }
    
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("TRẠNG THÁI KẾT NỐI", icon: "antenna.radiowaves.left.and.right")
            
            cssCard {
                VStack(spacing: 0) {
                    HStack {
                        Text("Trạng thái")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                        Spacer()
                        HStack(spacing: 6) {
                            Circle()
                                .fill(connectionStatus.color)
                                .frame(width: 9, height: 9)
                                .shadow(color: connectionStatus.color.opacity(0.5), radius: 3, x: 0, y: 1)
                            Text(connectionStatus.title)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(connectionStatus.color)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(connectionStatus.color.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    
                    cssDivider
                    
                    HStack {
                        Text("Địa chỉ phân giải")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                            .layoutPriority(1)
                        Spacer()
                        Text(!isServerEnabled ? "Đã tắt" : (resolvedAddress.isEmpty ? "Đang phân giải…" : resolvedAddress))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor((!isServerEnabled || resolvedAddress.isEmpty) ? SideJITCSSTheme.pureBlack : SideJITCSSTheme.blue)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                    .contextMenu {
                        if !resolvedAddress.isEmpty {
                            SwiftUI.Button {
                                #if !os(tvOS)
                                UIPasteboard.general.string = resolvedAddress
                                showCopied()
                                #endif
                            } label: {
                                Label("Sao chép địa chỉ", systemImage: "doc.on.doc")
                            }
                        }
                    }
                    
                    cssDivider
                    
                    HStack {
                        Text("Chế độ phân giải")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                        Spacer()
                        Text(customAddress.isEmpty ? "Tự động (Bonjour mDNS)" : "Thủ công (Tùy chỉnh)")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.purple)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(SideJITCSSTheme.purple.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                }
            }
        }
    }
    
    private var configurationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("ĐỊA CHỈ MÁY CHỦ", icon: "globe")
            
            cssCard {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(SideJITCSSTheme.blue.opacity(0.14))
                            .frame(width: 30, height: 30)
                        Image(systemName: "link")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.blue)
                    }
                    
                    TextField(AppConstants.SideJIT.defaultServerURL, text: $customAddress)
                        .font(.system(size: 13.8, weight: .semibold, design: .monospaced))
                        .foregroundColor(SideJITCSSTheme.pureBlack)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        #if !os(tvOS)
                        .keyboardType(.URL)
                        #endif
                        .onChange(of: customAddress) { newValue in
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            UserDefaults.standard.textInputSideJITServerurl = trimmed.isEmpty ? nil : trimmed
                            refreshServerState()
                        }
                    
                    if !customAddress.isEmpty {
                        SwiftUI.Button {
                            customAddress = ""
                            UserDefaults.standard.textInputSideJITServerurl = nil
                            refreshServerState()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.red)
                        }
                        .buttonStyle(SideJITBounceButtonStyle())
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            
            cssSectionFooter("Để trống ô này nếu bạn muốn tự động tìm kiếm máy chủ SideJITServer trong mạng nội bộ thông qua giao thức Bonjour.")
        }
    }
    
    private var diagnosticActionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("CHẨN ĐOÁN & CÔNG CỤ", icon: "wrench.and.screwdriver.fill")
            
            cssCard {
                VStack(spacing: 0) {
                    SwiftUI.Button {
                        testHealthCheck()
                    } label: {
                        HStack(spacing: 12) {
                            diagnosticIcon("network", color: SideJITCSSTheme.blue)
                            Text("Kiểm tra kết nối (Ping)")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Spacer()
                            if activeAction == .ping {
                                ProgressView()
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(SideJITCSSTheme.blue)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SideJITBounceButtonStyle())
                    .disabled(activeAction != nil)
                    
                    cssDivider
                    
                    SwiftUI.Button {
                        triggerDeviceRefresh()
                    } label: {
                        HStack(spacing: 12) {
                            diagnosticIcon("arrow.clockwise", color: SideJITCSSTheme.purple)
                            Text("Làm mới bộ nhớ đệm thiết bị (/re/)")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Spacer()
                            if activeAction == .refresh {
                                ProgressView()
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(SideJITCSSTheme.blue)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SideJITBounceButtonStyle())
                    .disabled(activeAction != nil)
                    
                    cssDivider
                    
                    SwiftUI.Button {
                        queryVersionEndpoint()
                    } label: {
                        HStack(spacing: 12) {
                            diagnosticIcon("info.circle.fill", color: SideJITCSSTheme.green)
                            Text("Kiểm tra thông tin phiên bản (/ver/)")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Spacer()
                            if activeAction == .version {
                                ProgressView()
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(SideJITCSSTheme.blue)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SideJITBounceButtonStyle())
                    .disabled(activeAction != nil)
                }
            }
        }
    }
    
    private func responseInspectorSection(log: SideJITResponseLog) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("PHẢN HỒI MỚI NHẤT TỪ MÁY CHỦ", icon: "terminal.fill")
            
            cssCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text(log.httpMethod)
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundColor(SideJITCSSTheme.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(SideJITCSSTheme.blue)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        
                        Text(log.endpoint)
                            .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                            .foregroundColor(SideJITCSSTheme.purple)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Text(log.statusCode == 0 ? "LỖI" : "HTTP \(log.statusCode)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(log.isSuccess ? SideJITCSSTheme.green : SideJITCSSTheme.red)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background((log.isSuccess ? SideJITCSSTheme.green : SideJITCSSTheme.red).opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        
                        Text("\(log.latencyMs) ms")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                    }
                    
                    ScrollView(.vertical, showsIndicators: true) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            Text(log.prettyPayload)
                                .font(.system(size: 12.2, weight: .semibold, design: .monospaced))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                                .multilineTextAlignment(.leading)
                                .padding(12)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(maxHeight: 200)
                    .background(SideJITCSSTheme.light)
                    .clipShape(RoundedRectangle(cornerRadius: SideJITCSSTheme.innerCornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: SideJITCSSTheme.innerCornerRadius, style: .continuous)
                            .stroke(SideJITCSSTheme.innerBorder, lineWidth: 1.1)
                    )
                    
                    HStack {
                        Spacer()
                        SwiftUI.Button {
                            #if !os(tvOS)
                            UIPasteboard.general.string = log.prettyPayload
                            showCopied()
                            #endif
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "doc.on.doc.fill")
                                    .font(.system(size: 11.5, weight: .bold))
                                Text("Sao chép phản hồi")
                                    .font(.system(size: 12.5, weight: .bold))
                            }
                            .foregroundColor(SideJITCSSTheme.blue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6.5)
                            .background(SideJITCSSTheme.blue.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        .buttonStyle(SideJITBounceButtonStyle())
                    }
                }
                .padding(16)
            }
            .contextMenu {
                SwiftUI.Button {
                    #if !os(tvOS)
                    UIPasteboard.general.string = log.prettyPayload
                    showCopied()
                    #endif
                } label: {
                    Label("Sao chép phản hồi", systemImage: "doc.on.doc")
                }
            }
        }
    }
    
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("THÔNG TIN GIỚI THIỆU", icon: "sparkles")
            
            cssCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(SideJITCSSTheme.purple.opacity(0.14))
                                .frame(width: 26, height: 26)
                            Image(systemName: "sparkles")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.purple)
                        }
                        Text("Cơ chế hoạt động của SideJITServer")
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.purple)
                    }
                    
                    Text("SideJITServer giúp gắn dịch vụ debugserver của Apple từ máy tính vào các ứng dụng đang chạy trên iOS 17+ thông qua mạng Wi-Fi nội bộ hoặc cáp USB.")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(SideJITCSSTheme.subText)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Text("Khi SideStore yêu cầu bật JIT, SideJITServer sẽ gửi tín hiệu gỡ lỗi và kích hoạt thực thi Just-In-Time (JIT) ngay lập tức.")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(SideJITCSSTheme.subText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    
    private func cssSectionHeader(_ title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                        .fill(SideJITCSSTheme.blue.opacity(0.14))
                        .frame(width: 22, height: 22)
                    Image(systemName: icon)
                        .font(.system(size: 11.5, weight: .heavy))
                        .foregroundColor(SideJITCSSTheme.blue)
                }

                Text(title)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundColor(SideJITCSSTheme.blue)
            }
            
            RoundedRectangle(cornerRadius: 1.75)
                .fill(SideJITCSSTheme.accentUnderlineGradient)
                .frame(width: 38, height: 3.5)
        }
        .padding(.leading, 4)
        .padding(.top, 2)
    }
    
    private func cssSectionFooter(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundColor(SideJITCSSTheme.subText)
            .padding(.horizontal, 6)
            .fixedSize(horizontal: false, vertical: true)
    }
    
    private func cssCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .background(SideJITCSSTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous)
                    .stroke(SideJITCSSTheme.border, lineWidth: 1.1)
            )
            .shadow(color: SideJITCSSTheme.cardShadow, radius: 14, x: 0, y: 6)
    }
    
    private var cssDivider: some View {
        Rectangle()
            .fill(SideJITCSSTheme.border)
            .frame(height: 1)
            .padding(.horizontal, 16)
    }
    
    private func diagnosticIcon(_ systemName: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(color.opacity(0.14))
                .frame(width: 32, height: 32)
            Image(systemName: systemName)
                .font(.system(size: 14.5, weight: .bold))
                .foregroundColor(color)
        }
    }
    
    private var copiedToastView: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(SideJITCSSTheme.white)
            Text("Đã sao chép vào bộ nhớ tạm!")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(SideJITCSSTheme.white)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .background(
            Capsule()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [SideJITCSSTheme.blue, SideJITCSSTheme.purple]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .shadow(color: SideJITCSSTheme.blue.opacity(0.35), radius: 8, x: 0, y: 4)
        .padding(.bottom, 20)
    }
    
    private func showCopied() {
        withAnimation(.spring(response: 0.3)) {
            showCopiedToast = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation(.spring(response: 0.3)) {
                showCopiedToast = false
            }
        }
    }
    
    private func refreshServerState() {
        guard isServerEnabled else {
            connectionStatus = .disabled
            debugLog("[SideJITConfig] refreshServerState: SideJITServer is disabled")
            return
        }
        connectionStatus = .checking
        debugLog("[SideJITConfig] refreshServerState: resolving server URL (customAddress='\(customAddress)')")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            debugLog("[SideJITConfig] refreshServerState: resolved serverURL='\(serverURL)'")
            await MainActor.run {
                self.resolvedAddress = serverURL
            }
            await performPing(to: serverURL)
        }
    }
    
    private func performPing(to serverURL: String) async {
        guard let url = URL(string: serverURL) else {
            debugLog("[SideJITConfig] performPing: invalid URL string '\(serverURL)'")
            await MainActor.run {
                self.connectionStatus = .disconnected(reason: "URL không hợp lệ")
            }
            return
        }
        
        let start = Date()
        var request = URLRequest(url: url)
        request.timeoutInterval = AppConstants.SideJIT.timeout
        debugLog("[SideJITConfig] performPing: sending GET request to \(url) (timeout: \(AppConstants.SideJIT.timeout)s)")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let latency = Int(Date().timeIntervalSince(start) * 1000)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 200
            let payload = String(data: data, encoding: .utf8) ?? "<dữ liệu nhị phân>"
            debugLog("[SideJITConfig] performPing: success from \(url) (status=\(status), latency=\(latency)ms, bytes=\(data.count)):\n\(payload.prettyPrintedJSON)")
            
            await MainActor.run {
                if status >= 200 && status < 400 {
                    self.connectionStatus = .ready(latencyMs: latency, address: serverURL)
                } else {
                    self.connectionStatus = .disconnected(reason: "HTTP \(status)")
                }
                self.latestLog = SideJITResponseLog(
                    timestamp: Date(),
                    endpoint: "/",
                    httpMethod: "GET",
                    statusCode: status,
                    latencyMs: latency,
                    rawPayload: payload.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        } catch {
            let latency = Int(Date().timeIntervalSince(start) * 1000)
            debugLog("[SideJITConfig] performPing: request failed for \(url) after \(latency)ms with error: \(error)")
            await MainActor.run {
                self.connectionStatus = .disconnected(reason: error.localizedDescription)
                self.latestLog = SideJITResponseLog(
                    timestamp: Date(),
                    endpoint: "/",
                    httpMethod: "GET",
                    statusCode: 0,
                    latencyMs: latency,
                    rawPayload: "Lỗi: \(error.localizedDescription)"
                )
            }
        }
    }
    
    private func testHealthCheck() {
        activeAction = .ping
        debugLog("[SideJITConfig] testHealthCheck: user triggered Test Connection (Ping)")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            await performPing(to: serverURL)
            await MainActor.run {
                self.activeAction = nil
            }
        }
    }
    
    private func triggerDeviceRefresh() {
        activeAction = .refresh
        debugLog("[SideJITConfig] triggerDeviceRefresh: user triggered Refresh Devices")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            guard let url = URL(string: "\(serverURL)/re/") else {
                debugLog("[SideJITConfig] triggerDeviceRefresh: invalid URL for '\(serverURL)/re/'")
                await MainActor.run { self.activeAction = nil }
                return
            }
            
            let start = Date()
            var request = URLRequest(url: url)
            request.timeoutInterval = AppConstants.SideJIT.timeout
            debugLog("[SideJITConfig] triggerDeviceRefresh: requesting \(url)")
            
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                let status = (response as? HTTPURLResponse)?.statusCode ?? 200
                let payload = String(data: data, encoding: .utf8) ?? ""
                debugLog("[SideJITConfig] triggerDeviceRefresh: received status=\(status), latency=\(latency)ms:\n\(payload.prettyPrintedJSON)")
                
                await MainActor.run {
                    if status >= 200 && status < 400 {
                        self.connectionStatus = .ready(latencyMs: latency, address: serverURL)
                    }
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/re/",
                        httpMethod: "GET",
                        statusCode: status,
                        latencyMs: latency,
                        rawPayload: payload.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    self.activeAction = nil
                }
            } catch {
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                debugLog("[SideJITConfig] triggerDeviceRefresh: request failed after \(latency)ms with error: \(error)")
                await MainActor.run {
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/re/",
                        httpMethod: "GET",
                        statusCode: 0,
                        latencyMs: latency,
                        rawPayload: "Lỗi: \(error.localizedDescription)"
                    )
                    self.activeAction = nil
                }
            }
        }
    }
    
    private func queryVersionEndpoint() {
        activeAction = .version
        debugLog("[SideJITConfig] queryVersionEndpoint: user triggered Query Versions")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            guard let url = URL(string: "\(serverURL)/ver/") else {
                debugLog("[SideJITConfig] queryVersionEndpoint: invalid URL for '\(serverURL)/ver/'")
                await MainActor.run { self.activeAction = nil }
                return
            }
            
            let start = Date()
            var request = URLRequest(url: url)
            request.timeoutInterval = AppConstants.SideJIT.timeout
            debugLog("[SideJITConfig] queryVersionEndpoint: requesting \(url)")
            
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                let status = (response as? HTTPURLResponse)?.statusCode ?? 200
                let payload = String(data: data, encoding: .utf8) ?? ""
                debugLog("[SideJITConfig] queryVersionEndpoint: received status=\(status), latency=\(latency)ms:\n\(payload.prettyPrintedJSON)")
                
                await MainActor.run {
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/ver/",
                        httpMethod: "GET",
                        statusCode: status,
                        latencyMs: latency,
                        rawPayload: payload.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    self.activeAction = nil
                }
            } catch {
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                debugLog("[SideJITConfig] queryVersionEndpoint: request failed after \(latency)ms with error: \(error)")
                await MainActor.run {
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/ver/",
                        httpMethod: "GET",
                        statusCode: 0,
                        latencyMs: latency,
                        rawPayload: "Lỗi: \(error.localizedDescription)"
                    )
                    self.activeAction = nil
                }
            }
        }
    }
}

#if !os(tvOS)
// MARK: - Trình cài đặt VPN Phiên Bản Cũ (LocalDevVPN 1.3.0 & Egern 2.21.0)

private enum OldVPNTheme {
    static let bgGradientStart = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 17/255, green: 19/255, blue: 31/255, alpha: 1.0)
            : UIColor(red: 243/255, green: 226/255, blue: 255/255, alpha: 1.0)
    }
    static let bgGradientEnd = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 12/255, green: 23/255, blue: 38/255, alpha: 1.0)
            : UIColor(red: 224/255, green: 246/255, blue: 255/255, alpha: 1.0)
    }
    static let heroStart = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 22/255, green: 106/255, blue: 228/255, alpha: 0.94)
            : UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.96)
    }
    static let heroEnd = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 98/255, green: 54/255, blue: 184/255, alpha: 0.92)
            : UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.94)
    }
    static let cardBackground = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 27/255, green: 31/255, blue: 48/255, alpha: 1.0)
            : UIColor.white
    }
    static let fieldBackground = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 36/255, green: 42/255, blue: 62/255, alpha: 1.0)
            : UIColor(red: 245/255, green: 248/255, blue: 255/255, alpha: 1.0)
    }
    static let border = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.11)
            : UIColor(red: 220/255, green: 226/255, blue: 236/255, alpha: 1.0)
    }
    static let cardShadow = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.black.withAlphaComponent(0.34)
            : UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.10)
    }
    static let textPrimary = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 243/255, green: 246/255, blue: 252/255, alpha: 1.0)
            : UIColor(red: 15/255, green: 20/255, blue: 32/255, alpha: 1.0)
    }
    static let textSecondary = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 175/255, green: 186/255, blue: 210/255, alpha: 1.0)
            : UIColor(red: 82/255, green: 92/255, blue: 112/255, alpha: 1.0)
    }
    static let blue = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 1.0)
            : UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1.0)
    }
    static let purple = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 1.0)
            : UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0)
    }
    static let green = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 56/255, green: 212/255, blue: 96/255, alpha: 1.0)
            : UIColor(red: 36/255, green: 162/255, blue: 68/255, alpha: 1.0)
    }
    static let greenDark = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 28/255, green: 168/255, blue: 92/255, alpha: 1.0)
            : UIColor(red: 22/255, green: 138/255, blue: 72/255, alpha: 1.0)
    }
    static let orange = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 154/255, blue: 56/255, alpha: 1.0)
            : UIColor(red: 245/255, green: 122/255, blue: 16/255, alpha: 1.0)
    }
    static let red = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 88/255, blue: 104/255, alpha: 1.0)
            : UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0)
    }

    static func cg(_ color: UIColor, for trait: UITraitCollection) -> CGColor {
        color.resolvedColor(with: trait).cgColor
    }

    static func roundedFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let desc = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: desc, size: size)
        }
        return base
    }
}

private final class OldVPNGradientButton: UIButton {
    private let gradientLayer = CAGradientLayer()
    private var startColor: UIColor = OldVPNTheme.blue
    private var endColor: UIColor = OldVPNTheme.purple

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupGradient()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupGradient()
    }

    private func setupGradient() {
        gradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        layer.insertSublayer(gradientLayer, at: 0)
        layer.cornerCurve = .continuous
        layer.shadowOpacity = 0.25
        layer.shadowOffset = CGSize(width: 0, height: 5)
        layer.shadowRadius = 10
        updateGradientColors()
    }

    func setGradient(start: UIColor, end: UIColor, cornerRadius: CGFloat = 13) {
        self.startColor = start
        self.endColor = end
        layer.cornerRadius = cornerRadius
        gradientLayer.cornerRadius = cornerRadius
        updateGradientColors()
    }

    private func updateGradientColors() {
        gradientLayer.colors = [
            OldVPNTheme.cg(startColor, for: traitCollection),
            OldVPNTheme.cg(endColor, for: traitCollection)
        ]
        layer.shadowColor = OldVPNTheme.cg(startColor, for: traitCollection)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = layer.cornerRadius
        if let imgView = imageView {
            bringSubviewToFront(imgView)
        }
        if let lbl = titleLabel {
            bringSubviewToFront(lbl)
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateGradientColors()
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.16) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.97, y: 0.97) : .identity
                self.alpha = self.isHighlighted ? 0.9 : (self.isEnabled ? 1.0 : 0.55)
            }
        }
    }
}

private final class OldVPNGradientBadgeView: UIView {
    private let gradientLayer = CAGradientLayer()
    private var startColor: UIColor = OldVPNTheme.blue
    private var endColor: UIColor = OldVPNTheme.purple

    override init(frame: CGRect) {
        super.init(frame: frame)
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)
        layer.cornerCurve = .continuous
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(start: UIColor, end: UIColor, cornerRadius: CGFloat) {
        self.startColor = start
        self.endColor = end
        layer.cornerRadius = cornerRadius
        gradientLayer.cornerRadius = cornerRadius
        updateColors()
    }

    private func updateColors() {
        gradientLayer.colors = [
            OldVPNTheme.cg(startColor, for: traitCollection),
            OldVPNTheme.cg(endColor, for: traitCollection)
        ]
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateColors()
    }
}

private struct OldVPNPreset: Sendable {
    let title: String
    let bundleID: String
    let adamId: String
    let externalVersionId: String
    let targetVersion: String
    let manifestURL: String
    let localFileName: String
    let subtitle: String
    let iconSystemName: String
    let usePurpleAccent: Bool

    static let presets: [OldVPNPreset] = [
        OldVPNPreset(
            title: "LocalDevVPN",
            bundleID: "com.jkcoxson.LocalDevVPN",
            adamId: "6755608044",
            externalVersionId: "888592485",
            targetVersion: "1.3.0",
            manifestURL: "https://ipaa.pages.dev/localdevvpn.plist",
            localFileName: "LocalDevVPN.ipa",
            subtitle: "ID 6755608044 • VerID 888592485",
            iconSystemName: "network",
            usePurpleAccent: false
        ),
        OldVPNPreset(
            title: "Egern",
            bundleID: "com.bytecrossing.Egern",
            adamId: "1616105820",
            externalVersionId: "894447625",
            targetVersion: "2.21.0",
            manifestURL: "https://ipaa.pages.dev/egern.plist",
            localFileName: "Egern.ipa",
            subtitle: "ID 1616105820 • VerID 894447625",
            iconSystemName: "bolt.shield.fill",
            usePurpleAccent: true
        )
    ]
}

private struct OldVPNAccount: Codable, Sendable {
    let email: String
    let storeFront: String
}

private struct OldVPNSinfItem: Codable, Sendable {
    let id: Int
    let sinfBase64: String
}

private struct OldVPNDownloadAsset: Codable, Sendable {
    let downloadURL: String
    let sinfs: [OldVPNSinfItem]
    let metadataPlistBase64: String
}

private struct OldVPNCachedMeta: Codable, Sendable {
    let email: String
    let sinfCount: Int
    let hasMetadata: Bool
    let savedAt: Date
}

private enum OldVPNStorage {
    private static let accountKey = "oldvpn_apple_account_v2"
    private static let lastEmailKey = "oldvpn_last_apple_email_v1"
    private static let webSnapshotKey = "oldvpn_web_storage_snapshot_v1"
    private static let cachedMetaKey = "oldvpn_cached_ipa_meta_v1"

    static func loadAccount() -> OldVPNAccount? {
        guard let data = UserDefaults.standard.data(forKey: accountKey) else { return nil }
        return try? JSONDecoder().decode(OldVPNAccount.self, from: data)
    }

    static func saveAccount(_ account: OldVPNAccount?) {
        if let account, let data = try? JSONEncoder().encode(account) {
            UserDefaults.standard.set(data, forKey: accountKey)
            UserDefaults.standard.set(account.email, forKey: lastEmailKey)
        } else {
            UserDefaults.standard.removeObject(forKey: accountKey)
        }
    }

    static func loadLastEmail() -> String {
        UserDefaults.standard.string(forKey: lastEmailKey) ?? ""
    }

    static func saveWebStorageSnapshot(_ jsonString: String?) {
        if let jsonString, !jsonString.isEmpty {
            UserDefaults.standard.set(jsonString, forKey: webSnapshotKey)
        } else {
            UserDefaults.standard.removeObject(forKey: webSnapshotKey)
        }
    }

    static func loadWebStorageSnapshot() -> String? {
        UserDefaults.standard.string(forKey: webSnapshotKey)
    }

    // MARK: - Kho lưu tệp IPA đã tải (bền vững qua các lần mở lại app)

    static var persistentCacheDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("OldVPNIPAs", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var mutableDir = dir
            try? mutableDir.setResourceValues(values)
        }
        return dir
    }

    static func cachedIPAURL(for preset: OldVPNPreset) -> URL? {
        let url = persistentCacheDirectory.appendingPathComponent(preset.localFileName)
        guard FileManager.default.fileExists(atPath: url.path),
              let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = (attrs[.size] as? NSNumber)?.int64Value,
              size > 100_000 else {
            return nil
        }
        return url
    }

    static func cachedFileSize(for preset: OldVPNPreset) -> Int64? {
        guard let url = cachedIPAURL(for: preset),
              let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = (attrs[.size] as? NSNumber)?.int64Value else {
            return nil
        }
        return size
    }

    static func totalCachedBytes() -> Int64 {
        var total: Int64 = 0
        for preset in OldVPNPreset.presets {
            if let sz = cachedFileSize(for: preset) {
                total += sz
            }
        }
        return total
    }

    static func savePatchedIPA(from tempURL: URL, for preset: OldVPNPreset, meta: OldVPNCachedMeta) throws -> URL {
        let destURL = persistentCacheDirectory.appendingPathComponent(preset.localFileName)
        if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
        }
        try FileManager.default.moveItem(at: tempURL, to: destURL)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var mutableDest = destURL
        try? mutableDest.setResourceValues(values)
        saveCachedMeta(meta, for: preset)
        return destURL
    }

    static func deleteCachedIPA(for preset: OldVPNPreset) {
        let destURL = persistentCacheDirectory.appendingPathComponent(preset.localFileName)
        try? FileManager.default.removeItem(at: destURL)
        saveCachedMeta(nil, for: preset)
    }

    static func loadAllCachedMeta() -> [String: OldVPNCachedMeta] {
        guard let data = UserDefaults.standard.data(forKey: cachedMetaKey),
              let dict = try? JSONDecoder().decode([String: OldVPNCachedMeta].self, from: data) else {
            return [:]
        }
        return dict
    }

    static func loadCachedMeta(for preset: OldVPNPreset) -> OldVPNCachedMeta? {
        loadAllCachedMeta()[preset.localFileName]
    }

    static func saveCachedMeta(_ meta: OldVPNCachedMeta?, for preset: OldVPNPreset) {
        var all = loadAllCachedMeta()
        if let meta {
            all[preset.localFileName] = meta
        } else {
            all.removeValue(forKey: preset.localFileName)
        }
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: cachedMetaKey)
        }
    }

    static func formatMB(_ bytes: Int64) -> String {
        String(format: "%.1f MB", Double(bytes) / 1_048_576.0)
    }
}

private final class LocalVPNIPAHTTPServer: @unchecked Sendable {
    static let shared = LocalVPNIPAHTTPServer()
    
    private let port: UInt16 = 48291
    private let queue = DispatchQueue(label: "com.sidestore.oldvpn.httpserver", qos: .userInitiated)
    private var listener: NWListener?
    private var servedFiles: [String: URL] = [:]
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    private var idleWorkItem: DispatchWorkItem?
    
    var onDownloadCompleted: ((String) -> Void)?
    
    private init() {}
    
    func serve(fileURL: URL, as fileName: String) throws {
        var startError: Error?
        queue.sync {
            self.servedFiles[fileName.lowercased()] = fileURL
            if self.listener == nil {
                do {
                    let params = NWParameters.tcp
                    params.allowLocalEndpointReuse = true
                    guard let nwPort = NWEndpoint.Port(rawValue: self.port) else {
                        throw NSError(domain: "LocalVPNIPAHTTPServer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cổng 48291 không hợp lệ."])
                    }
                    let newListener = try NWListener(using: params, on: nwPort)
                    newListener.newConnectionHandler = { [weak self] connection in
                        self?.handleConnection(connection)
                    }
                    newListener.stateUpdateHandler = { [weak self] state in
                        if case .failed = state {
                            self?.listener?.cancel()
                            self?.listener = nil
                        }
                    }
                    newListener.start(queue: self.queue)
                    self.listener = newListener
                } catch {
                    startError = error
                }
            }
            self.scheduleIdleShutdown()
        }
        if let startError {
            throw startError
        }
        beginBackgroundProtection()
    }
    
    private func beginBackgroundProtection() {
        DispatchQueue.main.async {
            if self.backgroundTaskID != .invalid {
                UIApplication.shared.endBackgroundTask(self.backgroundTaskID)
                self.backgroundTaskID = .invalid
            }
            self.backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "LocalVPNIPAInstall") { [weak self] in
                guard let self else { return }
                self.queue.async {
                    self.stopLocked()
                }
                if self.backgroundTaskID != .invalid {
                    UIApplication.shared.endBackgroundTask(self.backgroundTaskID)
                    self.backgroundTaskID = .invalid
                }
            }
        }
    }
    
    private func scheduleIdleShutdown() {
        idleWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.stopLocked()
        }
        idleWorkItem = item
        queue.asyncAfter(deadline: .now() + 300, execute: item)
    }
    
    private func stopLocked() {
        listener?.cancel()
        listener = nil
        idleWorkItem?.cancel()
        idleWorkItem = nil
        DispatchQueue.main.async {
            if self.backgroundTaskID != .invalid {
                UIApplication.shared.endBackgroundTask(self.backgroundTaskID)
                self.backgroundTaskID = .invalid
            }
        }
    }
    
    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        receiveHTTPRequest(connection: connection, buffer: Data())
    }
    
    private func receiveHTTPRequest(connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, isComplete, error in
            guard let self else {
                connection.cancel()
                return
            }
            if error != nil {
                connection.cancel()
                return
            }
            var accumulated = buffer
            if let data {
                accumulated.append(data)
            }
            let delimiter = Data([13, 10, 13, 10])
            if let range = accumulated.range(of: delimiter) {
                let headerData = accumulated.subdata(in: 0..<range.lowerBound)
                self.respond(to: headerData, on: connection)
            } else if isComplete || accumulated.count > 65536 {
                connection.cancel()
            } else {
                self.receiveHTTPRequest(connection: connection, buffer: accumulated)
            }
        }
    }
    
    private func respond(to headerData: Data, on connection: NWConnection) {
        scheduleIdleShutdown()
        guard let requestText = String(data: headerData, encoding: .utf8) else {
            sendSimpleError(400, "Bad Request", on: connection)
            return
        }
        let lines = requestText.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else {
            sendSimpleError(400, "Bad Request", on: connection)
            return
        }
        let parts = requestLine.split(separator: " ")
        guard parts.count >= 2 else {
            sendSimpleError(400, "Bad Request", on: connection)
            return
        }
        let method = String(parts[0]).uppercased()
        let rawPath = String(parts[1]).components(separatedBy: "?").first ?? ""
        let fileName = rawPath.trimmingCharacters(in: CharacterSet(charactersIn: "/")).removingPercentEncoding ?? ""
        
        guard let fileURL = servedFiles[fileName.lowercased()],
              let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let totalSize = (attrs[.size] as? NSNumber)?.int64Value,
              totalSize > 0 else {
            sendSimpleError(404, "Not Found", on: connection)
            return
        }
        
        var rangeHeader: String?
        for line in lines.dropFirst() {
            if let sep = line.firstIndex(of: ":") {
                let key = line[..<sep].trimmingCharacters(in: .whitespaces).lowercased()
                if key == "range" {
                    rangeHeader = line[line.index(after: sep)...].trimmingCharacters(in: .whitespaces)
                    break
                }
            }
        }
        
        var startByte: Int64 = 0
        var endByte: Int64 = totalSize - 1
        var isPartial = false
        
        if let rangeHeader, rangeHeader.lowercased().hasPrefix("bytes=") {
            let spec = String(rangeHeader.dropFirst(6)).components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces) ?? ""
            let bounds = spec.split(separator: "-", omittingEmptySubsequences: false)
            if bounds.count == 2 {
                let sStr = String(bounds[0])
                let eStr = String(bounds[1])
                if !sStr.isEmpty, let s = Int64(sStr) {
                    startByte = max(0, s)
                    if !eStr.isEmpty, let e = Int64(eStr) {
                        endByte = min(totalSize - 1, e)
                    } else {
                        endByte = totalSize - 1
                    }
                    isPartial = true
                } else if !eStr.isEmpty, let suffix = Int64(eStr) {
                    startByte = max(0, totalSize - suffix)
                    endByte = totalSize - 1
                    isPartial = true
                }
            }
        }
        
        if startByte > endByte || startByte >= totalSize {
            let resp = "HTTP/1.1 416 Range Not Satisfiable\r\nContent-Range: bytes */\(totalSize)\r\nConnection: close\r\n\r\n"
            connection.send(content: resp.data(using: .utf8), completion: .contentProcessed { _ in
                connection.cancel()
            })
            return
        }
        
        let contentLength = endByte - startByte + 1
        var responseHeader = isPartial ? "HTTP/1.1 206 Partial Content\r\n" : "HTTP/1.1 200 OK\r\n"
        responseHeader += "Content-Type: application/octet-stream\r\n"
        responseHeader += "Accept-Ranges: bytes\r\n"
        responseHeader += "Content-Length: \(contentLength)\r\n"
        if isPartial {
            responseHeader += "Content-Range: bytes \(startByte)-\(endByte)/\(totalSize)\r\n"
        }
        responseHeader += "Connection: close\r\n\r\n"
        
        guard let headerBytes = responseHeader.data(using: .utf8) else {
            connection.cancel()
            return
        }
        
        if method == "HEAD" {
            connection.send(content: headerBytes, completion: .contentProcessed { _ in
                connection.cancel()
            })
            return
        }
        
        guard let handle = try? FileHandle(forReadingFrom: fileURL) else {
            sendSimpleError(500, "Internal Server Error", on: connection)
            return
        }
        do {
            try handle.seek(toOffset: UInt64(startByte))
        } catch {
            try? handle.close()
            sendSimpleError(500, "Internal Server Error", on: connection)
            return
        }
        
        let reachedEndOfFile = (endByte == totalSize - 1)
        connection.send(content: headerBytes, completion: .contentProcessed { [weak self] error in
            if error != nil {
                try? handle.close()
                connection.cancel()
                return
            }
            self?.streamChunk(
                handle: handle,
                remaining: contentLength,
                connection: connection,
                fileName: fileName,
                notifyComplete: reachedEndOfFile
            )
        })
    }
    
    private func streamChunk(
        handle: FileHandle,
        remaining: Int64,
        connection: NWConnection,
        fileName: String,
        notifyComplete: Bool
    ) {
        if remaining <= 0 {
            try? handle.close()
            connection.cancel()
            if notifyComplete {
                let cb = self.onDownloadCompleted
                DispatchQueue.main.async {
                    cb?(fileName)
                }
            }
            return
        }
        let chunkSize = Int(min(remaining, 262_144))
        let chunk: Data
        do {
            chunk = try handle.read(upToCount: chunkSize) ?? Data()
        } catch {
            try? handle.close()
            connection.cancel()
            return
        }
        if chunk.isEmpty {
            try? handle.close()
            connection.cancel()
            return
        }
        let nextRemaining = remaining - Int64(chunk.count)
        connection.send(content: chunk, completion: .contentProcessed { [weak self] error in
            if error != nil {
                try? handle.close()
                connection.cancel()
                return
            }
            self?.streamChunk(
                handle: handle,
                remaining: nextRemaining,
                connection: connection,
                fileName: fileName,
                notifyComplete: notifyComplete
            )
        })
    }
    
    private func sendSimpleError(_ code: Int, _ reason: String, on connection: NWConnection) {
        let resp = "HTTP/1.1 \(code) \(reason)\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
        connection.send(content: resp.data(using: .utf8), completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

private enum IPASinfPatcher {
    private static let crcTable: [UInt32] = {
        (0..<256).map { i -> UInt32 in
            var c = UInt32(i)
            for _ in 0..<8 {
                c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()
    
    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc = crcTable[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
        }
        return crc ^ 0xFFFFFFFF
    }
    
    private static func u16(_ data: Data, at offset: Int) -> UInt16 {
        return UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }
    
    private static func u32(_ data: Data, at offset: Int) -> UInt32 {
        return UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
    
    private static func appendU16(_ out: inout Data, _ val: UInt16) {
        out.append(UInt8(val & 0xFF))
        out.append(UInt8((val >> 8) & 0xFF))
    }
    
    private static func appendU32(_ out: inout Data, _ val: UInt32) {
        out.append(UInt8(val & 0xFF))
        out.append(UInt8((val >> 8) & 0xFF))
        out.append(UInt8((val >> 16) & 0xFF))
        out.append(UInt8((val >> 24) & 0xFF))
    }
    
    private struct ZipEntryMeta {
        let name: String
        let method: UInt16
        let compSize: UInt32
        let uncompSize: UInt32
        let localHeaderOffset: UInt32
        let rawCDBytes: Data
    }
    
    private static func inflateRawDeflate(_ compressed: Data, expectedSize: Int) -> Data? {
        var capacity = max(expectedSize, 65536)
        for _ in 0..<3 {
            var dst = Data(count: capacity)
            let decoded: Int = dst.withUnsafeMutableBytes { dstBuf in
                compressed.withUnsafeBytes { srcBuf in
                    guard let dstPtr = dstBuf.bindMemory(to: UInt8.self).baseAddress,
                          let srcPtr = srcBuf.bindMemory(to: UInt8.self).baseAddress else { return 0 }
                    return compression_decode_buffer(dstPtr, capacity, srcPtr, compressed.count, nil, COMPRESSION_ZLIB)
                }
            }
            if decoded > 0 && decoded < capacity {
                dst.count = decoded
                return dst
            }
            if decoded == capacity && expectedSize == capacity {
                return dst
            }
            capacity *= 4
        }
        return nil
    }
    
    private static func extractEntryData(handle: FileHandle, entry: ZipEntryMeta) throws -> Data {
        try handle.seek(toOffset: UInt64(entry.localHeaderOffset))
        guard let lfh = try handle.read(upToCount: 30), lfh.count == 30, u32(lfh, at: 0) == 0x04034B50 else {
            throw NSError(domain: "IPASinfPatcher", code: 2, userInfo: [NSLocalizedDescriptionKey: "Cấu trúc Local Header ZIP không hợp lệ."])
        }
        let nameLen = Int(u16(lfh, at: 26))
        let extraLen = Int(u16(lfh, at: 28))
        let dataOffset = UInt64(entry.localHeaderOffset) + 30 + UInt64(nameLen + extraLen)
        try handle.seek(toOffset: dataOffset)
        guard let raw = try handle.read(upToCount: Int(entry.compSize)) else {
            throw NSError(domain: "IPASinfPatcher", code: 3, userInfo: [NSLocalizedDescriptionKey: "Không đọc được dữ liệu trong IPA."])
        }
        if entry.method == 0 {
            return raw
        } else if entry.method == 8 {
            guard let inflated = inflateRawDeflate(raw, expectedSize: Int(entry.uncompSize)) else {
                throw NSError(domain: "IPASinfPatcher", code: 4, userInfo: [NSLocalizedDescriptionKey: "Giải nén Manifest.plist thất bại."])
            }
            return inflated
        } else {
            throw NSError(domain: "IPASinfPatcher", code: 5, userInfo: [NSLocalizedDescriptionKey: "Phương thức nén ZIP không được hỗ trợ (\(entry.method))."])
        }
    }
    
    struct PatchResult: Sendable {
        let sinfPaths: [String]
        let hasMetadata: Bool
    }
    
    static func patchInPlace(ipaURL: URL, sinfs: [OldVPNSinfItem], metadataPlistData: Data) throws -> PatchResult {
        guard !sinfs.isEmpty else {
            throw NSError(domain: "IPASinfPatcher", code: 10, userInfo: [NSLocalizedDescriptionKey: "Không nhận được dữ liệu SINF từ Apple nên không thể mở app sau khi cài."])
        }
        
        let handle = try FileHandle(forUpdating: ipaURL)
        defer { try? handle.close() }
        
        let fileSize = try handle.seekToEnd()
        guard fileSize > 22 else {
            throw NSError(domain: "IPASinfPatcher", code: 1, userInfo: [NSLocalizedDescriptionKey: "Tệp IPA tải về bị lỗi hoặc rỗng."])
        }
        
        let tailLen = min(fileSize, 65557)
        try handle.seek(toOffset: fileSize - tailLen)
        guard let tail = try handle.read(upToCount: Int(tailLen)) else {
            throw NSError(domain: "IPASinfPatcher", code: 6, userInfo: [NSLocalizedDescriptionKey: "Không đọc được cuối tệp IPA."])
        }
        
        var eocdPos = -1
        for i in stride(from: tail.count - 22, through: 0, by: -1) {
            if u32(tail, at: i) == 0x06054B50 {
                eocdPos = i
                break
            }
        }
        guard eocdPos >= 0 else {
            throw NSError(domain: "IPASinfPatcher", code: 7, userInfo: [NSLocalizedDescriptionKey: "Không tìm thấy EOCD trong tệp IPA."])
        }
        
        let cdSize = u32(tail, at: eocdPos + 12)
        let cdOffset = u32(tail, at: eocdPos + 16)
        
        try handle.seek(toOffset: UInt64(cdOffset))
        guard let cdBytes = try handle.read(upToCount: Int(cdSize)), cdBytes.count == Int(cdSize) else {
            throw NSError(domain: "IPASinfPatcher", code: 8, userInfo: [NSLocalizedDescriptionKey: "Không đọc được Central Directory của IPA."])
        }
        
        var entries: [ZipEntryMeta] = []
        var cursor = 0
        var appDir: String?
        
        while cursor + 46 <= cdBytes.count {
            guard u32(cdBytes, at: cursor) == 0x02014B50 else { break }
            let method = u16(cdBytes, at: cursor + 10)
            let compSize = u32(cdBytes, at: cursor + 20)
            let uncompSize = u32(cdBytes, at: cursor + 24)
            let nameLen = Int(u16(cdBytes, at: cursor + 28))
            let extraLen = Int(u16(cdBytes, at: cursor + 30))
            let commentLen = Int(u16(cdBytes, at: cursor + 32))
            let localOffset = u32(cdBytes, at: cursor + 42)
            let entryTotalLen = 46 + nameLen + extraLen + commentLen
            guard cursor + entryTotalLen <= cdBytes.count else { break }
            
            let nameData = cdBytes.subdata(in: (cursor + 46)..<(cursor + 46 + nameLen))
            let name = String(data: nameData, encoding: .utf8) ?? ""
            let rawCD = cdBytes.subdata(in: cursor..<(cursor + entryTotalLen))
            let meta = ZipEntryMeta(name: name, method: method, compSize: compSize, uncompSize: uncompSize, localHeaderOffset: localOffset, rawCDBytes: rawCD)
            entries.append(meta)
            
            if appDir == nil, name.hasPrefix("Payload/") {
                let afterPayload = name.dropFirst("Payload/".count)
                if let slashIdx = afterPayload.firstIndex(of: "/") {
                    let topFolder = String(afterPayload[..<slashIdx])
                    if topFolder.hasSuffix(".app") {
                        appDir = "Payload/" + topFolder + "/"
                    }
                }
            }
            cursor += entryTotalLen
        }
        
        guard let resolvedAppDir = appDir else {
            throw NSError(domain: "IPASinfPatcher", code: 9, userInfo: [NSLocalizedDescriptionKey: "Không tìm thấy thư mục Payload/*.app trong IPA."])
        }
        
        let manifestEntry = entries.first { $0.name == resolvedAppDir + "SC_Info/Manifest.plist" }
        let infoPlistEntry = entries.first { $0.name == resolvedAppDir + "Info.plist" }
        
        func decodeSinf(_ item: OldVPNSinfItem) -> Data? {
            let clean = item.sinfBase64.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty, let d = Data(base64Encoded: clean, options: .ignoreUnknownCharacters), !d.isEmpty else {
                return nil
            }
            return d
        }
        
        func resolveSinfData(forIndex idx: Int) -> Data? {
            if let byId = sinfs.first(where: { $0.id == idx }), let d = decodeSinf(byId) {
                return d
            }
            if idx < sinfs.count, let d = decodeSinf(sinfs[idx]) {
                return d
            }
            if sinfs.count == 1, let first = sinfs.first {
                return decodeSinf(first)
            }
            return nil
        }
        
        func resolveSinfZipPath(_ rawPath: String) -> String {
            let clean = rawPath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if clean.contains("/") {
                return resolvedAppDir + clean
            }
            return resolvedAppDir + "SC_Info/" + clean
        }
        
        var filesToAppend: [(String, Data)] = []
        var injectedSinfPaths: [String] = []
        var sinfPaths: [String] = []
        var replicationPaths: [String] = []
        
        if let manifestEntry {
            let manifestData = try extractEntryData(handle: handle, entry: manifestEntry)
            if let plistObj = try PropertyListSerialization.propertyList(from: manifestData, format: nil) as? [String: Any] {
                if let paths = plistObj["SinfPaths"] as? [String] {
                    sinfPaths = paths
                }
                if let repPaths = plistObj["SinfReplicationPaths"] as? [String] {
                    replicationPaths = repPaths
                }
            }
        }
        
        if !sinfPaths.isEmpty {
            for (idx, path) in sinfPaths.enumerated() {
                guard let sinfData = resolveSinfData(forIndex: idx) else { continue }
                let fullPath = resolveSinfZipPath(path)
                filesToAppend.append((fullPath, sinfData))
                injectedSinfPaths.append(fullPath)
            }
            if !replicationPaths.isEmpty, let firstData = resolveSinfData(forIndex: 0) {
                for repPath in replicationPaths {
                    let fullPath = resolveSinfZipPath(repPath)
                    if !injectedSinfPaths.contains(fullPath) {
                        filesToAppend.append((fullPath, firstData))
                        injectedSinfPaths.append(fullPath)
                    }
                }
            }
        } else if let sinfData = resolveSinfData(forIndex: 0),
                  let infoPlistEntry {
            let infoData = try extractEntryData(handle: handle, entry: infoPlistEntry)
            if let infoObj = try PropertyListSerialization.propertyList(from: infoData, format: nil) as? [String: Any],
               let executable = infoObj["CFBundleExecutable"] as? String {
                let fullPath = resolvedAppDir + "SC_Info/" + executable + ".sinf"
                filesToAppend.append((fullPath, sinfData))
                injectedSinfPaths.append(fullPath)
            }
        }
        
        guard !injectedSinfPaths.isEmpty else {
            throw NSError(domain: "IPASinfPatcher", code: 11, userInfo: [NSLocalizedDescriptionKey: "Giải mã/nhúng SINF thất bại (0 tệp SINF được ghi vào IPA)."])
        }
        
        if !metadataPlistData.isEmpty {
            filesToAppend.append(("iTunesMetadata.plist", metadataPlistData))
        }
        
        let replaceSet = Set(filesToAppend.map { $0.0 })
        var keptCD = Data()
        var keptCount = 0
        for entry in entries where !replaceSet.contains(entry.name) {
            keptCD.append(entry.rawCDBytes)
            keptCount += 1
        }
        
        try handle.truncate(atOffset: UInt64(cdOffset))
        try handle.seekToEnd()
        
        var writeOffset = cdOffset
        var appendedCD = Data()
        var appendedCount = 0
        
        for (name, payload) in filesToAppend {
            let nameBytes = Data(name.utf8)
            let crc = crc32(payload)
            let size = UInt32(payload.count)
            let localOffset = writeOffset
            
            var lfh = Data()
            appendU32(&lfh, 0x04034B50)
            appendU16(&lfh, 20)
            appendU16(&lfh, 0)
            appendU16(&lfh, 0)
            appendU16(&lfh, 0)
            appendU16(&lfh, 0x0021)
            appendU32(&lfh, crc)
            appendU32(&lfh, size)
            appendU32(&lfh, size)
            appendU16(&lfh, UInt16(nameBytes.count))
            appendU16(&lfh, 0)
            lfh.append(nameBytes)
            
            try handle.write(contentsOf: lfh)
            try handle.write(contentsOf: payload)
            writeOffset += UInt32(lfh.count) + size
            
            var cdh = Data()
            appendU32(&cdh, 0x02014B50)
            appendU16(&cdh, 0x0314)
            appendU16(&cdh, 20)
            appendU16(&cdh, 0)
            appendU16(&cdh, 0)
            appendU16(&cdh, 0)
            appendU16(&cdh, 0x0021)
            appendU32(&cdh, crc)
            appendU32(&cdh, size)
            appendU32(&cdh, size)
            appendU16(&cdh, UInt16(nameBytes.count))
            appendU16(&cdh, 0)
            appendU16(&cdh, 0)
            appendU16(&cdh, 0)
            appendU16(&cdh, 0)
            appendU32(&cdh, 0x81A40000)
            appendU32(&cdh, localOffset)
            cdh.append(nameBytes)
            
            appendedCD.append(cdh)
            appendedCount += 1
        }
        
        let newCDOffset = writeOffset
        let finalCD = keptCD + appendedCD
        let totalEntries = UInt16(keptCount + appendedCount)
        
        try handle.write(contentsOf: finalCD)
        
        var eocd = Data()
        appendU32(&eocd, 0x06054B50)
        appendU16(&eocd, 0)
        appendU16(&eocd, 0)
        appendU16(&eocd, totalEntries)
        appendU16(&eocd, totalEntries)
        appendU32(&eocd, UInt32(finalCD.count))
        appendU32(&eocd, newCDOffset)
        appendU16(&eocd, 0)
        
        try handle.write(contentsOf: eocd)
        try handle.synchronize()
        
        return PatchResult(sinfPaths: injectedSinfPaths, hasMetadata: !metadataPlistData.isEmpty)
    }
}

private final class OldVPNIPADownloader: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let destinationURL: URL
    private let onProgress: @Sendable (Double, Int64, Int64) -> Void
    private var continuation: CheckedContinuation<URL, Error>?
    private var session: URLSession?
    
    init(destinationURL: URL, onProgress: @escaping @Sendable (Double, Int64, Int64) -> Void) {
        self.destinationURL = destinationURL
        self.onProgress = onProgress
        super.init()
    }
    
    func download(from url: URL) async throws -> URL {
        return try await withCheckedThrowingContinuation { cont in
            self.continuation = cont
            let cfg = URLSessionConfiguration.ephemeral
            cfg.timeoutIntervalForRequest = 60
            cfg.timeoutIntervalForResource = 1800
            let session = URLSession(configuration: cfg, delegate: self, delegateQueue: nil)
            self.session = session
            session.downloadTask(with: url).resume()
        }
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let fraction = totalBytesExpectedToWrite > 0 ? Double(totalBytesWritten) / Double(totalBytesExpectedToWrite) : 0
        onProgress(fraction, totalBytesWritten, totalBytesExpectedToWrite)
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        do {
            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }
            try FileManager.default.moveItem(at: location, to: destinationURL)
            continuation?.resume(returning: destinationURL)
            continuation = nil
        } catch {
            continuation?.resume(throwing: error)
            continuation = nil
        }
        session.finishTasksAndInvalidate()
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            continuation?.resume(throwing: error)
            continuation = nil
            session.finishTasksAndInvalidate()
        }
    }
}

final class OldVPNInstallerViewController: UIViewController, WKNavigationDelegate, UITextFieldDelegate {
    private let webEngineURL = URL(string: "https://hoaanhdao.netlify.app/ipa")!
    private var webView: WKWebView!
    private var isEngineReady = false
    private var engineReadyWaiters: [CheckedContinuation<Void, Error>] = []
    private var isBusy = false
    private var needs2FA = false

    private let bgGradientLayer = CAGradientLayer()
    private let heroGradientLayer = CAGradientLayer()
    private let heroBannerView = UIView()

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    // Section wrappers
    private let loginSectionStack = UIStackView()
    private let accountSectionStack = UIStackView()
    private let appsSectionStack = UIStackView()
    private let appsCardsStack = UIStackView()
    private let progressSectionStack = UIStackView()
    private let storageFooterLabel = UILabel()

    // Login UI
    private let loginCard = UIView()
    private let emailField = UITextField()
    private let passwordField = UITextField()
    private let codeField = UITextField()
    private let loginButton = OldVPNGradientButton(type: .system)
    private let resetLoginButton = UIButton(type: .system)
    private let loginStatusLabel = UILabel()

    // Logged-in Account UI
    private let accountCard = UIView()
    private let accountEmailLabel = UILabel()

    // Progress UI
    private let progressCard = UIView()
    private let progressTitleLabel = UILabel()
    private let progressStatusLabel = UILabel()
    private let progressBar = UIProgressView(progressViewStyle: .default)
    private let progressSpinner = UIActivityIndicatorView(style: .medium)

    // Tracking styled elements for Dark/Light trait updates
    private var styledCards: [UIView] = []
    private var styledFields: [UITextField] = []
    private var actionButtons: [UIButton] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tải VPN Cũ"
        configureNavigationBar()
        setupBackgroundGradient()
        setupHiddenWebEngine()
        setupUI()
        refreshAllUI()

        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isEngineReady, OldVPNStorage.loadAccount() != nil {
            Task { @MainActor in
                await self.captureWebStorageSnapshot()
            }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        bgGradientLayer.frame = view.bounds
        heroGradientLayer.frame = heroBannerView.bounds
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateDynamicColors()
    }

    private func configureNavigationBar() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Đóng", style: .done, target: self, action: #selector(closeTapped))
        if let navBar = navigationController?.navigationBar {
            let appearance = UINavigationBarAppearance()
            appearance.configureWithTransparentBackground()
            appearance.titleTextAttributes = [
                .foregroundColor: OldVPNTheme.textPrimary,
                .font: OldVPNTheme.roundedFont(size: 17, weight: .bold)
            ]
            navBar.standardAppearance = appearance
            navBar.scrollEdgeAppearance = appearance
            navBar.tintColor = OldVPNTheme.blue
        }
    }

    private func setupBackgroundGradient() {
        bgGradientLayer.startPoint = CGPoint(x: 0, y: 0)
        bgGradientLayer.endPoint = CGPoint(x: 1, y: 1)
        view.layer.insertSublayer(bgGradientLayer, at: 0)
        updateBackgroundColors()
    }

    private func updateBackgroundColors() {
        bgGradientLayer.colors = [
            OldVPNTheme.cg(OldVPNTheme.bgGradientStart, for: traitCollection),
            OldVPNTheme.cg(OldVPNTheme.bgGradientEnd, for: traitCollection)
        ]
        heroGradientLayer.colors = [
            OldVPNTheme.cg(OldVPNTheme.heroStart, for: traitCollection),
            OldVPNTheme.cg(OldVPNTheme.heroEnd, for: traitCollection)
        ]
        heroBannerView.layer.shadowColor = OldVPNTheme.cg(OldVPNTheme.blue, for: traitCollection)
    }

    private func updateDynamicColors() {
        updateBackgroundColors()
        for card in styledCards {
            card.layer.borderColor = OldVPNTheme.cg(OldVPNTheme.border, for: traitCollection)
            card.layer.shadowColor = OldVPNTheme.cg(OldVPNTheme.cardShadow, for: traitCollection)
        }
        for field in styledFields {
            field.layer.borderColor = OldVPNTheme.cg(OldVPNTheme.border, for: traitCollection)
        }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    private func buildStorageRestoreJS() -> String? {
        guard OldVPNStorage.loadAccount() != nil,
              let snapshot = OldVPNStorage.loadWebStorageSnapshot(),
              let data = snapshot.data(using: .utf8) else {
            return nil
        }
        let b64 = data.base64EncodedString()
        return """
        (() => {
          try {
            const bin = atob("\(b64)");
            const bytes = new Uint8Array(bin.length);
            for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
            const snap = JSON.parse(new TextDecoder("utf-8").decode(bytes));
            if (snap && snap.local && typeof snap.local === "object") {
              for (const [k, v] of Object.entries(snap.local)) {
                if (typeof v === "string") localStorage.setItem(k, v);
              }
            }
            if (snap && snap.session && typeof snap.session === "object") {
              for (const [k, v] of Object.entries(snap.session)) {
                if (typeof v === "string") sessionStorage.setItem(k, v);
              }
            }
          } catch (_) {}
        })();
        """
    }

    private func setupHiddenWebEngine() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let userContent = WKUserContentController()
        if let restoreJS = buildStorageRestoreJS() {
            let restoreScript = WKUserScript(source: restoreJS, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            userContent.addUserScript(restoreScript)
        }
        let hookScript = WKUserScript(source: Self.earlyHookJS, injectionTime: .atDocumentStart, forMainFrameOnly: true)
        userContent.addUserScript(hookScript)
        config.userContentController = userContent

        let wv = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844), configuration: config)
        wv.alpha = 0.001
        wv.isUserInteractionEnabled = false
        wv.navigationDelegate = self
        view.addSubview(wv)
        self.webView = wv
        wv.load(URLRequest(url: webEngineURL))
    }

    private func captureWebStorageSnapshot() async {
        guard isEngineReady else { return }
        if let raw = try? await webView.evaluateJavaScript("window.__vpnBridge ? window.__vpnBridge.exportStorage() : ''") as? String,
           !raw.isEmpty {
            OldVPNStorage.saveWebStorageSnapshot(raw)
        }
    }

    private func formatError(_ error: Error) -> String {
        let nsErr = error as NSError
        if let jsMsg = nsErr.userInfo["WKJavaScriptExceptionMessage"] as? String, !jsMsg.isEmpty {
            return jsMsg
        }
        return error.localizedDescription
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            do {
                _ = try await webView.evaluateJavaScript(Self.bridgeBootstrapJS)
                self.isEngineReady = true
                let waiters = self.engineReadyWaiters
                self.engineReadyWaiters.removeAll()
                for w in waiters { w.resume() }
            } catch {
                let waiters = self.engineReadyWaiters
                self.engineReadyWaiters.removeAll()
                for w in waiters { w.resume(throwing: error) }
            }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failEngineWaiters(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failEngineWaiters(error)
    }

    private func failEngineWaiters(_ error: Error) {
        let waiters = engineReadyWaiters
        engineReadyWaiters.removeAll()
        for w in waiters { w.resume(throwing: error) }
    }

    private func ensureEngineReady() async throws {
        if isEngineReady { return }
        if !webView.isLoading {
            webView.load(URLRequest(url: webEngineURL))
        }
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            engineReadyWaiters.append(cont)
        }
    }

    // MARK: - Xây dựng giao diện đồng bộ MyAppsViewController

    private func setupUI() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        view.addSubview(scrollView)

        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = 18
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 10),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -32)
        ])

        buildHeroBanner()
        buildAccountSection()
        buildLoginSection()
        buildProgressSection()
        buildAppsSection()
        buildStorageFooter()

        contentStack.addArrangedSubview(heroBannerView)
        contentStack.addArrangedSubview(accountSectionStack)
        contentStack.addArrangedSubview(progressSectionStack)
        contentStack.addArrangedSubview(appsSectionStack)
        contentStack.addArrangedSubview(loginSectionStack)
        contentStack.addArrangedSubview(storageFooterLabel)
    }

    private func styleCard(_ v: UIView, track: Bool = true) {
        v.backgroundColor = OldVPNTheme.cardBackground
        v.layer.cornerRadius = 18
        v.layer.cornerCurve = .continuous
        v.layer.borderWidth = 1.1
        v.layer.borderColor = OldVPNTheme.cg(OldVPNTheme.border, for: traitCollection)
        v.layer.shadowColor = OldVPNTheme.cg(OldVPNTheme.cardShadow, for: traitCollection)
        v.layer.shadowOpacity = 1.0
        v.layer.shadowRadius = 14
        v.layer.shadowOffset = CGSize(width: 0, height: 6)
        if track {
            styledCards.append(v)
        }
    }

    private func makeSectionHeader(title: String, icon: String) -> UIView {
        let wrapper = UIStackView()
        wrapper.axis = .vertical
        wrapper.alignment = .leading
        wrapper.spacing = 4

        let iconBox = UIView()
        iconBox.backgroundColor = OldVPNTheme.blue.withAlphaComponent(0.14)
        iconBox.layer.cornerRadius = 6.5
        iconBox.layer.cornerCurve = .continuous
        iconBox.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconBox.widthAnchor.constraint(equalToConstant: 22),
            iconBox.heightAnchor.constraint(equalToConstant: 22)
        ])

        let imgView = UIImageView(image: UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 11.5, weight: .heavy)))
        imgView.tintColor = OldVPNTheme.blue
        imgView.translatesAutoresizingMaskIntoConstraints = false
        iconBox.addSubview(imgView)
        NSLayoutConstraint.activate([
            imgView.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            imgView.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor)
        ])

        let label = UILabel()
        label.text = title
        label.font = OldVPNTheme.roundedFont(size: 13.5, weight: .heavy)
        label.textColor = OldVPNTheme.blue

        let titleRow = UIStackView(arrangedSubviews: [iconBox, label])
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 7

        let underline = OldVPNGradientBadgeView()
        underline.configure(start: OldVPNTheme.blue, end: OldVPNTheme.purple, cornerRadius: 1.75)
        underline.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            underline.widthAnchor.constraint(equalToConstant: 38),
            underline.heightAnchor.constraint(equalToConstant: 3.5)
        ])

        wrapper.addArrangedSubview(titleRow)
        wrapper.addArrangedSubview(underline)
        wrapper.isLayoutMarginsRelativeArrangement = true
        wrapper.layoutMargins = UIEdgeInsets(top: 0, left: 4, bottom: 0, right: 0)
        return wrapper
    }

    private func styleTextField(_ tf: UITextField, placeholder: String, icon: String, secure: Bool = false) {
        tf.placeholder = placeholder
        tf.isSecureTextEntry = secure
        tf.font = UIFont.systemFont(ofSize: 15.5, weight: .medium)
        tf.textColor = OldVPNTheme.textPrimary
        tf.backgroundColor = OldVPNTheme.fieldBackground
        tf.layer.cornerRadius = 13
        tf.layer.cornerCurve = .continuous
        tf.layer.borderWidth = 1.1
        tf.layer.borderColor = OldVPNTheme.cg(OldVPNTheme.border, for: traitCollection)
        tf.autocorrectionType = .no
        tf.autocapitalizationType = .none
        tf.clearButtonMode = .whileEditing
        tf.delegate = self
        tf.heightAnchor.constraint(equalToConstant: 46).isActive = true

        let leftContainer = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 46))
        let iconView = UIImageView(image: UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)))
        iconView.tintColor = OldVPNTheme.blue
        iconView.contentMode = .scaleAspectFit
        iconView.frame = CGRect(x: 12, y: 14, width: 18, height: 18)
        leftContainer.addSubview(iconView)
        tf.leftView = leftContainer
        tf.leftViewMode = .always

        styledFields.append(tf)
    }

    private func buildHeroBanner() {
        heroBannerView.layer.cornerRadius = 18
        heroBannerView.layer.cornerCurve = .continuous
        heroBannerView.layer.borderWidth = 1.2
        heroBannerView.layer.borderColor = UIColor.white.withAlphaComponent(0.32).cgColor
        heroBannerView.layer.shadowColor = OldVPNTheme.cg(OldVPNTheme.blue, for: traitCollection)
        heroBannerView.layer.shadowOpacity = 0.26
        heroBannerView.layer.shadowRadius = 14
        heroBannerView.layer.shadowOffset = CGSize(width: 0, height: 7)

        let clipContainer = UIView()
        clipContainer.translatesAutoresizingMaskIntoConstraints = false
        clipContainer.layer.cornerRadius = 18
        clipContainer.layer.cornerCurve = .continuous
        clipContainer.clipsToBounds = true
        heroBannerView.addSubview(clipContainer)

        NSLayoutConstraint.activate([
            clipContainer.topAnchor.constraint(equalTo: heroBannerView.topAnchor),
            clipContainer.leadingAnchor.constraint(equalTo: heroBannerView.leadingAnchor),
            clipContainer.trailingAnchor.constraint(equalTo: heroBannerView.trailingAnchor),
            clipContainer.bottomAnchor.constraint(equalTo: heroBannerView.bottomAnchor)
        ])

        heroGradientLayer.startPoint = CGPoint(x: 0, y: 0)
        heroGradientLayer.endPoint = CGPoint(x: 1, y: 1)
        heroGradientLayer.cornerRadius = 18
        clipContainer.layer.insertSublayer(heroGradientLayer, at: 0)

        let decorCircle = UIView()
        decorCircle.translatesAutoresizingMaskIntoConstraints = false
        decorCircle.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        decorCircle.layer.cornerRadius = 55
        clipContainer.addSubview(decorCircle)
        NSLayoutConstraint.activate([
            decorCircle.widthAnchor.constraint(equalToConstant: 110),
            decorCircle.heightAnchor.constraint(equalToConstant: 110),
            decorCircle.topAnchor.constraint(equalTo: clipContainer.topAnchor, constant: -42),
            decorCircle.trailingAnchor.constraint(equalTo: clipContainer.trailingAnchor, constant: 30)
        ])

        let iconCircle = UIView()
        iconCircle.backgroundColor = UIColor.white.withAlphaComponent(0.22)
        iconCircle.layer.cornerRadius = 16
        iconCircle.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconCircle.widthAnchor.constraint(equalToConstant: 32),
            iconCircle.heightAnchor.constraint(equalToConstant: 32)
        ])
        let shieldImg = UIImageView(image: UIImage(systemName: "checkmark.shield.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)))
        shieldImg.tintColor = .white
        shieldImg.translatesAutoresizingMaskIntoConstraints = false
        iconCircle.addSubview(shieldImg)
        NSLayoutConstraint.activate([
            shieldImg.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
            shieldImg.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor)
        ])

        let titleLbl = UILabel()
        titleLbl.text = "Kho VPN Phiên Bản Cũ"
        titleLbl.font = OldVPNTheme.roundedFont(size: 20, weight: .heavy)
        titleLbl.textColor = .white

        let titleRow = UIStackView(arrangedSubviews: [iconCircle, titleLbl])
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 9

        let subLbl = UILabel()
        subLbl.text = "Tải chính chủ App Store • Tự động lưu sẵn tệp IPA để cài lại 1 chạm"
        subLbl.font = UIFont.systemFont(ofSize: 12.8, weight: .semibold)
        subLbl.textColor = UIColor.white.withAlphaComponent(0.95)
        subLbl.textAlignment = .center
        subLbl.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [titleRow, subLbl])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 7
        clipContainer.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: clipContainer.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: clipContainer.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: clipContainer.trailingAnchor, constant: -18),
            stack.bottomAnchor.constraint(equalTo: clipContainer.bottomAnchor, constant: -16)
        ])
    }

    private func buildAccountSection() {
        accountSectionStack.axis = .vertical
        accountSectionStack.spacing = 8
        accountSectionStack.addArrangedSubview(makeSectionHeader(title: "TÀI KHOẢN APPLE ID", icon: "person.crop.circle.badge.checkmark"))

        styleCard(accountCard)

        let avatarBadge = OldVPNGradientBadgeView()
        avatarBadge.configure(start: OldVPNTheme.blue, end: OldVPNTheme.purple, cornerRadius: 12)
        avatarBadge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            avatarBadge.widthAnchor.constraint(equalToConstant: 40),
            avatarBadge.heightAnchor.constraint(equalToConstant: 40)
        ])
        let appleIcon = UIImageView(image: UIImage(systemName: "applelogo", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .bold)))
        appleIcon.tintColor = .white
        appleIcon.translatesAutoresizingMaskIntoConstraints = false
        avatarBadge.addSubview(appleIcon)
        NSLayoutConstraint.activate([
            appleIcon.centerXAnchor.constraint(equalTo: avatarBadge.centerXAnchor),
            appleIcon.centerYAnchor.constraint(equalTo: avatarBadge.centerYAnchor)
        ])

        accountEmailLabel.font = UIFont.systemFont(ofSize: 14.5, weight: .bold)
        accountEmailLabel.textColor = OldVPNTheme.textPrimary
        accountEmailLabel.lineBreakMode = .byTruncatingMiddle

        let savedBadge = UILabel()
        savedBadge.text = "● Đã lưu phiên đăng nhập"
        savedBadge.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        savedBadge.textColor = OldVPNTheme.green

        let infoStack = UIStackView(arrangedSubviews: [accountEmailLabel, savedBadge])
        infoStack.axis = .vertical
        infoStack.spacing = 2

        let logoutBtn = UIButton(type: .system)
        logoutBtn.setTitle("Đăng xuất", for: .normal)
        logoutBtn.titleLabel?.font = UIFont.systemFont(ofSize: 12.5, weight: .bold)
        logoutBtn.setTitleColor(OldVPNTheme.red, for: .normal)
        logoutBtn.backgroundColor = OldVPNTheme.red.withAlphaComponent(0.12)
        logoutBtn.layer.cornerRadius = 11
        logoutBtn.layer.cornerCurve = .continuous
        logoutBtn.contentEdgeInsets = UIEdgeInsets(top: 7, left: 12, bottom: 7, right: 12)
        logoutBtn.setContentHuggingPriority(.required, for: .horizontal)
        logoutBtn.addTarget(self, action: #selector(handleLogoutTapped), for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [avatarBadge, infoStack, logoutBtn])
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        accountCard.addSubview(row)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: accountCard.topAnchor, constant: 13),
            row.leadingAnchor.constraint(equalTo: accountCard.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: accountCard.trailingAnchor, constant: -14),
            row.bottomAnchor.constraint(equalTo: accountCard.bottomAnchor, constant: -13)
        ])

        accountSectionStack.addArrangedSubview(accountCard)
    }

    private func buildLoginSection() {
        loginSectionStack.axis = .vertical
        loginSectionStack.spacing = 8
        loginSectionStack.addArrangedSubview(makeSectionHeader(title: "ĐĂNG NHẬP APPLE ID", icon: "key.fill"))

        styleCard(loginCard)

        let descLbl = UILabel()
        descLbl.text = "Chỉ cần đăng nhập 1 lần để tải LocalDevVPN (1.3.0) và Egern (2.21.0). Phiên đăng nhập và tệp IPA tải về sẽ được lưu lại trên máy."
        descLbl.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        descLbl.textColor = OldVPNTheme.textSecondary
        descLbl.numberOfLines = 0

        styleTextField(emailField, placeholder: "Email hoặc SĐT Apple ID", icon: "envelope.fill")
        emailField.keyboardType = .emailAddress
        emailField.returnKeyType = .next
        let savedEmail = OldVPNStorage.loadLastEmail()
        if !savedEmail.isEmpty {
            emailField.text = savedEmail
        }

        styleTextField(passwordField, placeholder: "Mật khẩu Apple ID", icon: "lock.fill", secure: true)
        passwordField.returnKeyType = .done

        styleTextField(codeField, placeholder: "Mã xác minh 2FA (6 chữ số)", icon: "number.circle.fill")
        codeField.keyboardType = .numberPad
        codeField.isHidden = true

        loginButton.setTitle("  Đăng nhập Apple ID", for: .normal)
        loginButton.setImage(UIImage(systemName: "applelogo", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)), for: .normal)
        loginButton.tintColor = .white
        loginButton.titleLabel?.font = UIFont.systemFont(ofSize: 15.5, weight: .bold)
        loginButton.setTitleColor(.white, for: .normal)
        loginButton.setGradient(start: OldVPNTheme.blue, end: OldVPNTheme.purple, cornerRadius: 13)
        loginButton.heightAnchor.constraint(equalToConstant: 46).isActive = true
        loginButton.addTarget(self, action: #selector(handleLoginTapped), for: .touchUpInside)

        resetLoginButton.setTitle("Nhập lại từ đầu", for: .normal)
        resetLoginButton.titleLabel?.font = UIFont.systemFont(ofSize: 13.5, weight: .semibold)
        resetLoginButton.setTitleColor(OldVPNTheme.textSecondary, for: .normal)
        resetLoginButton.isHidden = true
        resetLoginButton.addTarget(self, action: #selector(handleReset2FATapped), for: .touchUpInside)

        loginStatusLabel.font = UIFont.systemFont(ofSize: 12.8, weight: .medium)
        loginStatusLabel.textColor = OldVPNTheme.textSecondary
        loginStatusLabel.numberOfLines = 0
        loginStatusLabel.isHidden = true

        let stack = UIStackView(arrangedSubviews: [descLbl, emailField, passwordField, codeField, loginButton, resetLoginButton, loginStatusLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 12
        loginCard.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: loginCard.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: loginCard.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: loginCard.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: loginCard.bottomAnchor, constant: -16)
        ])

        loginSectionStack.addArrangedSubview(loginCard)
    }

    private func buildProgressSection() {
        progressSectionStack.axis = .vertical
        progressSectionStack.spacing = 8
        progressSectionStack.isHidden = true
        progressSectionStack.addArrangedSubview(makeSectionHeader(title: "TIẾN TRÌNH TẢI & CÀI ĐẶT", icon: "arrow.down.circle.fill"))

        styleCard(progressCard)

        progressSpinner.color = OldVPNTheme.blue
        progressSpinner.hidesWhenStopped = true

        progressTitleLabel.text = "Đang xử lý..."
        progressTitleLabel.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        progressTitleLabel.textColor = OldVPNTheme.blue

        let topRow = UIStackView(arrangedSubviews: [progressSpinner, progressTitleLabel])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 8

        progressStatusLabel.font = UIFont.systemFont(ofSize: 13.2, weight: .medium)
        progressStatusLabel.textColor = OldVPNTheme.textPrimary
        progressStatusLabel.numberOfLines = 0

        progressBar.progressTintColor = OldVPNTheme.blue
        progressBar.trackTintColor = OldVPNTheme.blue.withAlphaComponent(0.14)
        progressBar.layer.cornerRadius = 3
        progressBar.clipsToBounds = true
        progressBar.heightAnchor.constraint(equalToConstant: 6).isActive = true
        progressBar.progress = 0

        let pStack = UIStackView(arrangedSubviews: [topRow, progressStatusLabel, progressBar])
        pStack.translatesAutoresizingMaskIntoConstraints = false
        pStack.axis = .vertical
        pStack.spacing = 9
        progressCard.addSubview(pStack)

        NSLayoutConstraint.activate([
            pStack.topAnchor.constraint(equalTo: progressCard.topAnchor, constant: 14),
            pStack.leadingAnchor.constraint(equalTo: progressCard.leadingAnchor, constant: 16),
            pStack.trailingAnchor.constraint(equalTo: progressCard.trailingAnchor, constant: -16),
            pStack.bottomAnchor.constraint(equalTo: progressCard.bottomAnchor, constant: -14)
        ])

        progressSectionStack.addArrangedSubview(progressCard)
    }

    private func buildAppsSection() {
        appsSectionStack.axis = .vertical
        appsSectionStack.spacing = 10
        appsSectionStack.addArrangedSubview(makeSectionHeader(title: "ỨNG DỤNG VPN HỖ TRỢ", icon: "square.stack.3d.up.fill"))

        appsCardsStack.axis = .vertical
        appsCardsStack.spacing = 13
        appsSectionStack.addArrangedSubview(appsCardsStack)
    }

    private func buildStorageFooter() {
        storageFooterLabel.font = UIFont.systemFont(ofSize: 12.2, weight: .semibold)
        storageFooterLabel.textColor = OldVPNTheme.textSecondary
        storageFooterLabel.numberOfLines = 0
        storageFooterLabel.textAlignment = .center
    }

    private func rebuildPresetCards() {
        for sub in appsCardsStack.arrangedSubviews {
            appsCardsStack.removeArrangedSubview(sub)
            sub.removeFromSuperview()
        }
        styledCards.removeAll { !($0 === accountCard || $0 === loginCard || $0 === progressCard) }
        actionButtons.removeAll()

        for (idx, preset) in OldVPNPreset.presets.enumerated() {
            let isCached = OldVPNStorage.cachedIPAURL(for: preset) != nil
            let cachedBytes = OldVPNStorage.cachedFileSize(for: preset)
            let cachedMeta = OldVPNStorage.loadCachedMeta(for: preset)

            let card = UIView()
            styleCard(card)

            // Icon badge
            let iconBadge = OldVPNGradientBadgeView()
            if preset.usePurpleAccent {
                iconBadge.configure(start: OldVPNTheme.purple, end: OldVPNTheme.orange, cornerRadius: 14)
            } else {
                iconBadge.configure(start: OldVPNTheme.blue, end: OldVPNTheme.purple, cornerRadius: 14)
            }
            iconBadge.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                iconBadge.widthAnchor.constraint(equalToConstant: 48),
                iconBadge.heightAnchor.constraint(equalToConstant: 48)
            ])
            let iconImg = UIImageView(image: UIImage(systemName: preset.iconSystemName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 21, weight: .bold)))
            iconImg.tintColor = .white
            iconImg.translatesAutoresizingMaskIntoConstraints = false
            iconBadge.addSubview(iconImg)
            NSLayoutConstraint.activate([
                iconImg.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
                iconImg.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor)
            ])

            // Title + Version Pill
            let nameLbl = UILabel()
            nameLbl.text = preset.title
            nameLbl.font = OldVPNTheme.roundedFont(size: 17, weight: .heavy)
            nameLbl.textColor = OldVPNTheme.textPrimary

            let verPill = UILabel()
            verPill.text = "  v\(preset.targetVersion)  "
            verPill.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
            let accent = preset.usePurpleAccent ? OldVPNTheme.purple : OldVPNTheme.blue
            verPill.textColor = accent
            verPill.backgroundColor = accent.withAlphaComponent(0.13)
            verPill.layer.cornerRadius = 9
            verPill.clipsToBounds = true
            verPill.heightAnchor.constraint(equalToConstant: 20).isActive = true

            let titleRow = UIStackView(arrangedSubviews: [nameLbl, verPill, UIView()])
            titleRow.axis = .horizontal
            titleRow.alignment = .center
            titleRow.spacing = 8

            let subLbl = UILabel()
            subLbl.text = preset.subtitle
            subLbl.font = UIFont.systemFont(ofSize: 12, weight: .medium)
            subLbl.textColor = OldVPNTheme.textSecondary

            // Cache status label
            let statusLbl = UILabel()
            statusLbl.numberOfLines = 0
            if isCached, let bytes = cachedBytes {
                var detail = "✓ Đã lưu sẵn (\(OldVPNStorage.formatMB(bytes))) • Cài ngay 1 chạm"
                if let meta = cachedMeta, !meta.email.isEmpty {
                    detail += "\nApple ID: \(meta.email)"
                }
                statusLbl.text = detail
                statusLbl.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
                statusLbl.textColor = OldVPNTheme.green
            } else {
                statusLbl.text = "Chưa tải xuống • Nhấn nút bên dưới để tải & lưu sẵn"
                statusLbl.font = UIFont.systemFont(ofSize: 12, weight: .medium)
                statusLbl.textColor = OldVPNTheme.orange
            }

            let textStack = UIStackView(arrangedSubviews: [titleRow, subLbl, statusLbl])
            textStack.axis = .vertical
            textStack.spacing = 4

            let headerRow = UIStackView(arrangedSubviews: [iconBadge, textStack])
            headerRow.axis = .horizontal
            headerRow.alignment = .top
            headerRow.spacing = 12

            // Divider
            let divider = UIView()
            divider.backgroundColor = OldVPNTheme.border
            divider.heightAnchor.constraint(equalToConstant: 1).isActive = true

            // Action Buttons Row
            let actionsRow = UIStackView()
            actionsRow.axis = .horizontal
            actionsRow.alignment = .fill
            actionsRow.spacing = 8

            let primaryBtn = OldVPNGradientButton(type: .system)
            primaryBtn.tag = idx
            primaryBtn.tintColor = .white
            primaryBtn.setTitleColor(.white, for: .normal)
            primaryBtn.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            primaryBtn.heightAnchor.constraint(equalToConstant: 40).isActive = true

            if isCached {
                primaryBtn.setTitle("  Cài đặt ngay", for: .normal)
                primaryBtn.setImage(UIImage(systemName: "arrow.down.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)), for: .normal)
                primaryBtn.setGradient(start: OldVPNTheme.green, end: OldVPNTheme.greenDark, cornerRadius: 12)
                primaryBtn.addTarget(self, action: #selector(handleInstallCachedTapped(_:)), for: .touchUpInside)

                let redownloadBtn = UIButton(type: .system)
                redownloadBtn.tag = idx
                redownloadBtn.setTitle(" Tải lại", for: .normal)
                redownloadBtn.setImage(UIImage(systemName: "arrow.clockwise", withConfiguration: UIImage.SymbolConfiguration(pointSize: 12.5, weight: .bold)), for: .normal)
                redownloadBtn.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .bold)
                redownloadBtn.tintColor = OldVPNTheme.blue
                redownloadBtn.setTitleColor(OldVPNTheme.blue, for: .normal)
                redownloadBtn.backgroundColor = OldVPNTheme.blue.withAlphaComponent(0.12)
                redownloadBtn.layer.cornerRadius = 12
                redownloadBtn.layer.cornerCurve = .continuous
                redownloadBtn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
                redownloadBtn.setContentHuggingPriority(.required, for: .horizontal)
                redownloadBtn.addTarget(self, action: #selector(handleRedownloadPresetTapped(_:)), for: .touchUpInside)

                let deleteBtn = UIButton(type: .system)
                deleteBtn.tag = idx
                deleteBtn.setImage(UIImage(systemName: "trash.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13.5, weight: .bold)), for: .normal)
                deleteBtn.tintColor = OldVPNTheme.red
                deleteBtn.backgroundColor = OldVPNTheme.red.withAlphaComponent(0.12)
                deleteBtn.layer.cornerRadius = 12
                deleteBtn.layer.cornerCurve = .continuous
                deleteBtn.widthAnchor.constraint(equalToConstant: 40).isActive = true
                deleteBtn.addTarget(self, action: #selector(handleDeleteCachedTapped(_:)), for: .touchUpInside)

                actionsRow.addArrangedSubview(primaryBtn)
                actionsRow.addArrangedSubview(redownloadBtn)
                actionsRow.addArrangedSubview(deleteBtn)
                actionButtons.append(contentsOf: [primaryBtn, redownloadBtn, deleteBtn])
            } else {
                primaryBtn.setTitle("  Tải & Cài đặt", for: .normal)
                primaryBtn.setImage(UIImage(systemName: "icloud.and.arrow.down.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)), for: .normal)
                primaryBtn.setGradient(start: OldVPNTheme.blue, end: OldVPNTheme.purple, cornerRadius: 12)
                primaryBtn.addTarget(self, action: #selector(handleRedownloadPresetTapped(_:)), for: .touchUpInside)

                actionsRow.addArrangedSubview(primaryBtn)
                actionButtons.append(primaryBtn)
            }

            let cardStack = UIStackView(arrangedSubviews: [headerRow, divider, actionsRow])
            cardStack.translatesAutoresizingMaskIntoConstraints = false
            cardStack.axis = .vertical
            cardStack.spacing = 12
            card.addSubview(cardStack)

            NSLayoutConstraint.activate([
                cardStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
                cardStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                cardStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
                cardStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
            ])

            appsCardsStack.addArrangedSubview(card)
        }

        setInstallBusy(isBusy)

        let totalBytes = OldVPNStorage.totalCachedBytes()
        if totalBytes > 0 {
            storageFooterLabel.text = "Bộ nhớ IPA đã lưu: \(OldVPNStorage.formatMB(totalBytes)) • Các tệp đã tải sẽ được giữ lại lâu dài để bạn cài lại bất cứ lúc nào."
        } else {
            storageFooterLabel.text = "Mẹo: Tệp IPA sau khi tải & nhúng SINF sẽ được tự động lưu trên máy để lần sau cài lại trong 1 giây."
        }
    }

    private func refreshAllUI() {
        if let acc = OldVPNStorage.loadAccount() {
            loginSectionStack.isHidden = true
            accountSectionStack.isHidden = false
            accountEmailLabel.text = acc.email
        } else {
            loginSectionStack.isHidden = false
            accountSectionStack.isHidden = true
            if (emailField.text ?? "").isEmpty {
                emailField.text = OldVPNStorage.loadLastEmail()
            }
        }
        rebuildPresetCards()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === emailField {
            passwordField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
            handleLoginTapped()
        }
        return true
    }

    private func showLoginStatus(_ message: String, color: UIColor) {
        loginStatusLabel.text = message
        loginStatusLabel.textColor = color
        loginStatusLabel.isHidden = message.isEmpty
    }

    @objc private func handleReset2FATapped() {
        needs2FA = false
        codeField.text = ""
        codeField.isHidden = true
        resetLoginButton.isHidden = true
        loginButton.setTitle("  Đăng nhập Apple ID", for: .normal)
        showLoginStatus("", color: OldVPNTheme.textSecondary)
    }

    @objc private func handleLogoutTapped() {
        guard !isBusy else { return }
        OldVPNStorage.saveAccount(nil)
        OldVPNStorage.saveWebStorageSnapshot(nil)
        handleReset2FATapped()
        passwordField.text = ""
        refreshAllUI()
        isEngineReady = false
        Task { @MainActor in
            _ = try? await self.webView.evaluateJavaScript("window.__vpnBridge ? window.__vpnBridge.clearStorage() : (localStorage.clear(), sessionStorage.clear())")
            self.webView.load(URLRequest(url: self.webEngineURL))
        }
    }

    @objc private func handleLoginTapped() {
        guard !isBusy else { return }
        dismissKeyboard()
        let email = (emailField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let password = passwordField.text ?? ""
        let code = (codeField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        guard !email.isEmpty, !password.isEmpty else {
            showLoginStatus("Vui lòng nhập đầy đủ Apple ID và mật khẩu.", color: OldVPNTheme.red)
            return
        }
        if needs2FA && code.count < 6 {
            showLoginStatus("Vui lòng nhập đủ 6 chữ số mã xác minh 2FA.", color: OldVPNTheme.red)
            return
        }

        setInstallBusy(true)
        loginButton.isEnabled = false
        loginButton.alpha = 0.6
        showLoginStatus("Đang kết nối SAP WASM & xác thực với Apple (lần đầu mất ~3-8 giây)...", color: OldVPNTheme.textSecondary)

        Task { @MainActor in
            defer {
                self.setInstallBusy(false)
                self.loginButton.isEnabled = true
                self.loginButton.alpha = 1.0
            }
            do {
                try await self.ensureEngineReady()
                let raw = try await self.webView.callAsyncJavaScript(
                    "return await window.__vpnBridge.login(email, password, code);",
                    arguments: [
                        "email": email,
                        "password": password,
                        "code": code
                    ],
                    in: nil,
                    contentWorld: .page
                )
                guard let jsonStr = raw as? String,
                      let data = jsonStr.data(using: .utf8),
                      let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    throw NSError(domain: "OldVPN", code: 10, userInfo: [NSLocalizedDescriptionKey: "Phản hồi đăng nhập không hợp lệ."])
                }
                if (obj["ok"] as? Bool) == true {
                    let finalEmail = (obj["email"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? email
                    let storeFront = (obj["storeFront"] as? String) ?? "143441-1,29"
                    OldVPNStorage.saveAccount(OldVPNAccount(email: finalEmail, storeFront: storeFront))
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    await self.captureWebStorageSnapshot()
                    self.needs2FA = false
                    self.codeField.text = ""
                    self.codeField.isHidden = true
                    self.resetLoginButton.isHidden = true
                    self.showLoginStatus("", color: OldVPNTheme.textSecondary)
                    self.refreshAllUI()
                } else if (obj["needs2FA"] as? Bool) == true {
                    self.needs2FA = true
                    self.codeField.isHidden = false
                    self.resetLoginButton.isHidden = false
                    self.loginButton.setTitle("  Xác nhận mã 2FA", for: .normal)
                    self.showLoginStatus((obj["message"] as? String) ?? "Nhập mã xác minh 2FA (6 số) hiện trên thiết bị Apple.", color: OldVPNTheme.blue)
                    self.codeField.becomeFirstResponder()
                } else {
                    self.showLoginStatus((obj["message"] as? String) ?? "Đăng nhập Apple ID thất bại.", color: OldVPNTheme.red)
                }
            } catch {
                self.showLoginStatus("Lỗi: \(self.formatError(error))", color: OldVPNTheme.red)
            }
        }
    }

    @objc private func handleInstallCachedTapped(_ sender: UIButton) {
        guard !isBusy, sender.tag < OldVPNPreset.presets.count else { return }
        let preset = OldVPNPreset.presets[sender.tag]
        guard let cachedURL = OldVPNStorage.cachedIPAURL(for: preset) else {
            rebuildPresetCards()
            return
        }
        triggerLocalInstall(for: preset, fileURL: cachedURL, sinfInfoText: "tệp IPA đã lưu sẵn")
    }

    @objc private func handleRedownloadPresetTapped(_ sender: UIButton) {
        guard !isBusy, sender.tag < OldVPNPreset.presets.count else { return }
        let preset = OldVPNPreset.presets[sender.tag]
        guard let account = OldVPNStorage.loadAccount() else {
            refreshAllUI()
            showLoginStatus("Vui lòng đăng nhập Apple ID để tải \(preset.title) \(preset.targetVersion).", color: OldVPNTheme.blue)
            let targetRect = loginSectionStack.convert(loginSectionStack.bounds, to: scrollView)
            scrollView.scrollRectToVisible(targetRect, animated: true)
            emailField.becomeFirstResponder()
            return
        }
        downloadPatchAndInstallPreset(preset, account: account)
    }

    @objc private func handleDeleteCachedTapped(_ sender: UIButton) {
        guard !isBusy, sender.tag < OldVPNPreset.presets.count else { return }
        let preset = OldVPNPreset.presets[sender.tag]
        let alert = UIAlertController(
            title: "Xóa tệp đã lưu?",
            message: "Xóa tệp \(preset.localFileName) (\(preset.targetVersion)) khỏi bộ nhớ máy để giải phóng dung lượng? Bạn có thể tải lại bất cứ lúc nào.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Hủy", style: .cancel))
        alert.addAction(UIAlertAction(title: "Xóa tệp", style: .destructive) { [weak self] _ in
            OldVPNStorage.deleteCachedIPA(for: preset)
            self?.rebuildPresetCards()
        })
        present(alert, animated: true)
    }

    private func setInstallBusy(_ busy: Bool) {
        isBusy = busy
        for b in actionButtons {
            b.isEnabled = !busy
            b.alpha = busy ? 0.55 : 1.0
        }
    }

    private func updateProgress(title: String = "Đang xử lý...", text: String, fraction: Float? = nil, isSpinning: Bool = true, isError: Bool = false, isSuccess: Bool = false) {
        progressSectionStack.isHidden = false
        progressTitleLabel.text = title
        if isError {
            progressTitleLabel.textColor = OldVPNTheme.red
            progressStatusLabel.textColor = OldVPNTheme.red
        } else if isSuccess {
            progressTitleLabel.textColor = OldVPNTheme.green
            progressStatusLabel.textColor = OldVPNTheme.textPrimary
        } else {
            progressTitleLabel.textColor = OldVPNTheme.blue
            progressStatusLabel.textColor = OldVPNTheme.textPrimary
        }
        progressStatusLabel.text = text
        if isSpinning {
            progressSpinner.startAnimating()
        } else {
            progressSpinner.stopAnimating()
        }
        if let fraction {
            progressBar.isHidden = false
            progressBar.progressTintColor = isSuccess ? OldVPNTheme.green : (isError ? OldVPNTheme.red : OldVPNTheme.blue)
            progressBar.setProgress(fraction, animated: true)
        }
    }

    private func triggerLocalInstall(for preset: OldVPNPreset, fileURL: URL, sinfInfoText: String) {
        do {
            updateProgress(
                title: "Đang mở cài đặt iOS",
                text: "Đang khởi chạy máy chủ cục bộ cổng 48291 cho \(preset.title) \(preset.targetVersion) (\(sinfInfoText))...",
                fraction: 0.96,
                isSpinning: true
            )
            LocalVPNIPAHTTPServer.shared.onDownloadCompleted = { [weak self] servedName in
                if servedName.caseInsensitiveCompare(preset.localFileName) == .orderedSame {
                    self?.updateProgress(
                        title: "Cài đặt hoàn tất!",
                        text: "iOS đã nhận xong \(preset.title) \(preset.targetVersion). Ra Màn hình chính để mở ứng dụng.",
                        fraction: 1.0,
                        isSpinning: false,
                        isSuccess: true
                    )
                }
            }
            try LocalVPNIPAHTTPServer.shared.serve(fileURL: fileURL, as: preset.localFileName)

            let itmsString = "itms-services://?action=download-manifest&url=\(preset.manifestURL)"
            guard let itmsURL = URL(string: itmsString) else {
                throw NSError(domain: "OldVPN", code: 21, userInfo: [NSLocalizedDescriptionKey: "Link itms-services không hợp lệ."])
            }

            updateProgress(
                title: "Sẵn sàng cài đặt",
                text: "Bấm \"Cài đặt\" trên hộp thoại iOS và giữ SideStore mở vài giây để hệ thống hoàn tất cài \(preset.title) \(preset.targetVersion).",
                fraction: 1.0,
                isSpinning: false,
                isSuccess: true
            )
            UIApplication.shared.open(itmsURL, options: [:], completionHandler: nil)
        } catch {
            updateProgress(title: "Cài đặt thất bại", text: "Lỗi: \(formatError(error))", isSpinning: false, isError: true)
        }
    }

    private func downloadPatchAndInstallPreset(_ preset: OldVPNPreset, account: OldVPNAccount) {
        setInstallBusy(true)
        updateProgress(
            title: "Đang kết nối Apple Store",
            text: "Đang xin liên kết tải & SINF từ Apple cho \(preset.title) \(preset.targetVersion)...",
            fraction: 0.12,
            isSpinning: true
        )

        let tempIPAURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)_\(preset.localFileName)")

        Task { @MainActor in
            defer { self.setInstallBusy(false) }
            do {
                try await self.ensureEngineReady()
                let asset = try await self.requestDownloadAsset(
                    account: account,
                    adamId: preset.adamId,
                    externalVersionId: preset.externalVersionId
                )
                await self.captureWebStorageSnapshot()

                guard let cdnURL = URL(string: asset.downloadURL) else {
                    throw NSError(domain: "OldVPN", code: 20, userInfo: [NSLocalizedDescriptionKey: "Link tải từ Apple không hợp lệ."])
                }

                self.updateProgress(
                    title: "Đang tải \(preset.title) \(preset.targetVersion)",
                    text: "Đang tải tệp IPA chính chủ từ Apple CDN...",
                    fraction: 0.20,
                    isSpinning: true
                )

                let downloader = OldVPNIPADownloader(destinationURL: tempIPAURL) { [weak self] frac, written, total in
                    let mbWritten = Double(written) / 1_048_576.0
                    let mbTotal = Double(total) / 1_048_576.0
                    let pct = Int(frac * 100)
                    let mapped = Float(0.20 + frac * 0.65)
                    Task { @MainActor [weak self] in
                        if total > 0 {
                            self?.updateProgress(
                                title: "Đang tải \(preset.title) (\(pct)%)",
                                text: String(format: "Đã tải %.1f / %.1f MB từ Apple CDN...", mbWritten, mbTotal),
                                fraction: mapped,
                                isSpinning: true
                            )
                        } else {
                            self?.updateProgress(
                                title: "Đang tải \(preset.title)",
                                text: String(format: "Đã tải %.1f MB...", mbWritten),
                                fraction: mapped,
                                isSpinning: true
                            )
                        }
                    }
                }
                _ = try await downloader.download(from: cdnURL)

                self.updateProgress(
                    title: "Đang xử lý tệp IPA",
                    text: "Đang nhúng \(asset.sinfs.count) tệp SINF & iTunesMetadata.plist...",
                    fraction: 0.88,
                    isSpinning: true
                )
                let metadataData = Data(base64Encoded: asset.metadataPlistBase64, options: .ignoreUnknownCharacters) ?? Data()
                let patchResult = try await Task.detached(priority: .userInitiated) {
                    try IPASinfPatcher.patchInPlace(ipaURL: tempIPAURL, sinfs: asset.sinfs, metadataPlistData: metadataData)
                }.value

                self.updateProgress(
                    title: "Đang lưu tệp vào bộ nhớ",
                    text: "Đang lưu \(preset.localFileName) để lần sau cài lại ngay không cần tải...",
                    fraction: 0.93,
                    isSpinning: true
                )
                let savedMeta = OldVPNCachedMeta(
                    email: account.email,
                    sinfCount: patchResult.sinfPaths.count,
                    hasMetadata: patchResult.hasMetadata,
                    savedAt: Date()
                )
                let savedIPAURL = try OldVPNStorage.savePatchedIPA(from: tempIPAURL, for: preset, meta: savedMeta)
                self.rebuildPresetCards()

                let sinfDesc = "đã nhúng \(patchResult.sinfPaths.count) SINF\(patchResult.hasMetadata ? " + Metadata" : "") & đã lưu sẵn"
                self.triggerLocalInstall(for: preset, fileURL: savedIPAURL, sinfInfoText: sinfDesc)
            } catch {
                try? FileManager.default.removeItem(at: tempIPAURL)
                self.updateProgress(
                    title: "Tải xuống thất bại",
                    text: "Lỗi: \(self.formatError(error))",
                    isSpinning: false,
                    isError: true
                )
            }
        }
    }

    private func countryCode(from storeFront: String) -> String? {
        let prefix = storeFront.split(separator: "-").first.map(String.init) ?? ""
        let map: [String: String] = [
            "143441": "US", "143471": "VN", "143465": "CN", "143463": "HK",
            "143462": "JP", "143470": "TW", "143466": "KR", "143464": "SG", "143444": "GB"
        ]
        return map[prefix]
    }

    private func requestDownloadAsset(account: OldVPNAccount, adamId: String, externalVersionId: String?) async throws -> OldVPNDownloadAsset {
        let preferredCountry = countryCode(from: account.storeFront) ?? "US"
        let raw = try await webView.callAsyncJavaScript(
            "return await window.__vpnBridge.download(adamId, extVerId, preferredCountry, email);",
            arguments: [
                "adamId": adamId,
                "extVerId": externalVersionId ?? "",
                "preferredCountry": preferredCountry,
                "email": account.email
            ],
            in: nil,
            contentWorld: .page
        )

        guard let jsonStr = raw as? String,
              let data = jsonStr.data(using: .utf8),
              let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSError(domain: "OldVPN", code: 40, userInfo: [NSLocalizedDescriptionKey: "Phản hồi tải từ Apple không hợp lệ."])
        }

        if (obj["tokenExpired"] as? Bool) == true {
            OldVPNStorage.saveAccount(nil)
            OldVPNStorage.saveWebStorageSnapshot(nil)
            refreshAllUI()
            throw NSError(domain: "OldVPN", code: 41, userInfo: [NSLocalizedDescriptionKey: "Phiên đăng nhập Apple đã hết hạn. Vui lòng đăng nhập lại."])
        }
        guard (obj["ok"] as? Bool) == true,
              let assetDict = obj["asset"] as? [String: Any] else {
            let msg = (obj["message"] as? String) ?? "Không lấy được link tải từ Apple."
            throw NSError(domain: "OldVPN", code: 42, userInfo: [NSLocalizedDescriptionKey: msg])
        }

        let assetData = try JSONSerialization.data(withJSONObject: assetDict)
        return try JSONDecoder().decode(OldVPNDownloadAsset.self, from: assetData)
    }
    
    // MARK: - Hook fetch & XHR ngay từ lúc mở trang (giả lập lookup cho app bị xóa + bắt nguyên văn response Apple)
    private static let earlyHookJS: String = #"""
    (() => {
      if (window.__vpnEarlyHooked) return;
      window.__vpnEarlyHooked = true;
      window.__vpnDownloadEvents = [];
      window.__vpnAuthEvents = [];
      window.__vpnLastAlert = "";

      const MOCK_APPS = {
        "6755608044": {
          trackId: 6755608044,
          trackName: "LocalDevVPN",
          bundleId: "com.jkcoxson.LocalDevVPN",
          version: "1.3.0",
          sellerName: "jkcoxson",
          artistName: "jkcoxson",
          price: 0,
          formattedPrice: "Free",
          currency: "USD",
          primaryGenreName: "Utilities",
          minimumOsVersion: "15.0",
          fileSizeBytes: "15000000",
          artworkUrl60: "",
          artworkUrl100: "",
          artworkUrl512: "",
          kind: "software",
          wrapperType: "software",
          trackViewUrl: "https://apps.apple.com/app/id6755608044"
        },
        "1616105820": {
          trackId: 1616105820,
          trackName: "Egern",
          bundleId: "com.bytecrossing.Egern",
          version: "2.21.0",
          sellerName: "ByteCrossing",
          artistName: "ByteCrossing",
          price: 0,
          formattedPrice: "Free",
          currency: "USD",
          primaryGenreName: "Utilities",
          minimumOsVersion: "15.0",
          fileSizeBytes: "56000000",
          artworkUrl60: "",
          artworkUrl100: "",
          artworkUrl512: "",
          kind: "software",
          wrapperType: "software",
          trackViewUrl: "https://apps.apple.com/app/id1616105820"
        }
      };

      window.alert = (msg) => { window.__vpnLastAlert = String(msg || ""); };
      window.confirm = () => true;

      function detectMockAppId(urlStr) {
        if (!urlStr) return null;
        const low = urlStr.toLowerCase();
        if (!low.includes("itunes.apple.com") && !low.includes("lookup") && !low.includes("search")) {
          return null;
        }
        for (const id of Object.keys(MOCK_APPS)) {
          if (urlStr.includes(id)) return id;
        }
        return null;
      }

      function recordNetworkPayload(targetUrl, status, rawText) {
        if (!rawText) return;
        const lowUrl = String(targetUrl || "").toLowerCase();
        const lowBody = rawText.toLowerCase();
        const rec = {
          url: targetUrl || "",
          status: status || 0,
          rawText: rawText || "",
          time: Date.now()
        };

        if (
          lowUrl.includes("authenticate") ||
          lowUrl.includes("/auth/v1/native") ||
          lowBody.includes("passwordtoken") ||
          lowBody.includes("dspersonid")
        ) {
          window.__vpnAuthEvents.push(rec);
        }

        if (
          lowUrl.includes("volumestoredownloadproduct") ||
          lowUrl.includes("buyproduct") ||
          lowBody.includes("songlist") ||
          lowBody.includes("sinfs") ||
          lowBody.includes("mzstatic.com") ||
          lowBody.includes("failuretype") ||
          lowBody.includes("customermessage") ||
          lowBody.includes("downloadurl")
        ) {
          window.__vpnDownloadEvents.push(rec);
        }
      }

      async function maybePatchEmptyLookup(res, targetUrl, rawText) {
        const mockId = detectMockAppId(targetUrl);
        if (!mockId) return null;
        const mockApp = MOCK_APPS[mockId];
        const fallbackLookup = { resultCount: 1, results: [mockApp] };

        try {
          const parsed = JSON.parse(rawText);
          if (parsed && Array.isArray(parsed.results)) {
            if (parsed.results.length > 0) return null;
            return new Response(JSON.stringify(fallbackLookup), {
              status: 200,
              headers: { "Content-Type": "application/json" }
            });
          }
          if (parsed && typeof parsed.text === "string") {
            let inner = null;
            try { inner = JSON.parse(parsed.text); } catch (_) {}
            if (inner && Array.isArray(inner.results) && inner.results.length > 0) {
              return null;
            }
            const patched = {
              ...parsed,
              status: 200,
              ok: true,
              text: JSON.stringify(fallbackLookup)
            };
            if (patched.json !== undefined) patched.json = fallbackLookup;
            if (patched.data !== undefined && typeof patched.data === "object") patched.data = fallbackLookup;
            return new Response(JSON.stringify(patched), {
              status: 200,
              headers: { "Content-Type": "application/json" }
            });
          }
        } catch (_) {
          if (!res.ok) {
            return new Response(JSON.stringify(fallbackLookup), {
              status: 200,
              headers: { "Content-Type": "application/json" }
            });
          }
        }
        return null;
      }

      const origFetch = window.fetch.bind(window);
      window.fetch = async function(input, init) {
        let reqUrl = "";
        let reqTarget = "";
        try {
          reqUrl = typeof input === "string" ? input : (input && input.url) || "";
          if (init && typeof init.body === "string" && init.body.trim().startsWith("{")) {
            const parsedBody = JSON.parse(init.body);
            if (parsedBody && typeof parsedBody.url === "string") {
              reqTarget = parsedBody.url;
            }
          }
        } catch (_) {}

        const res = await origFetch(input, init);
        const effectiveUrl = reqTarget || reqUrl;

        try {
          const mockId = detectMockAppId(effectiveUrl);
          if (mockId) {
            const textCopy = await res.clone().text();
            const patched = await maybePatchEmptyLookup(res, effectiveUrl, textCopy);
            if (patched) return patched;
          }
        } catch (_) {}

        try {
          res.clone().text().then(rawText => {
            recordNetworkPayload(effectiveUrl, res.status, rawText);
          }).catch(() => {});
        } catch (_) {}

        return res;
      };

      const origOpen = XMLHttpRequest.prototype.open;
      const origSend = XMLHttpRequest.prototype.send;
      XMLHttpRequest.prototype.open = function(method, url) {
        this.__vpnUrl = url;
        return origOpen.apply(this, arguments);
      };
      XMLHttpRequest.prototype.send = function(body) {
        let target = this.__vpnUrl || "";
        try {
          if (typeof body === "string" && body.trim().startsWith("{")) {
            const j = JSON.parse(body);
            if (j && typeof j.url === "string") target = j.url;
          }
        } catch (_) {}
        this.addEventListener("load", () => {
          try {
            recordNetworkPayload(target, this.status, this.responseText || "");
          } catch (_) {}
        });
        return origSend.apply(this, arguments);
      };
    })();
    """#
    
    // MARK: - Bridge JS điều khiển trực tiếp app.js & sap-signer.js trên hoaanhdao.netlify.app/ipa
    private static let bridgeBootstrapJS: String = #"""
    (() => {
      if (window.__vpnBridge) return "ready";

      const sleep = (ms) => new Promise(r => setTimeout(r, ms));

      function escapeXml(str) {
        return String(str)
          .replace(/&/g, "&amp;")
          .replace(/</g, "&lt;")
          .replace(/>/g, "&gt;")
          .replace(/"/g, "&quot;")
          .replace(/'/g, "&apos;");
      }

      function utf8ToBase64(str) {
        const bytes = new TextEncoder().encode(str);
        let bin = "";
        for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
        return btoa(bin);
      }

      function safeBase64Decode(b64) {
        try {
          const bin = atob(b64);
          const bytes = new Uint8Array(bin.length);
          for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
          return new TextDecoder("utf-8").decode(bytes);
        } catch (_) {
          return "";
        }
      }

      function bytesToBase64(bytes) {
        let bin = "";
        const chunk = 0x8000;
        for (let i = 0; i < bytes.length; i += chunk) {
          const sub = bytes.slice(i, i + chunk);
          bin += String.fromCharCode.apply(null, sub);
        }
        return btoa(bin);
      }

      function serializePlistValue(v) {
        if (v === null || v === undefined) return "<string></string>";
        if (typeof v === "boolean") return v ? "<true/>" : "<false/>";
        if (typeof v === "number") {
          return Number.isInteger(v) ? `<integer>${v}</integer>` : `<real>${v}</real>`;
        }
        if (v && typeof v === "object" && v.type === "Buffer" && Array.isArray(v.data)) {
          return `<data>${bytesToBase64(v.data)}</data>`;
        }
        if (Array.isArray(v)) {
          return `<array>${v.map(serializePlistValue).join("")}</array>`;
        }
        if (typeof v === "object") {
          let inner = "";
          for (const [k, val] of Object.entries(v)) {
            if (val === undefined || val === null) continue;
            inner += `<key>${escapeXml(k)}</key>${serializePlistValue(val)}`;
          }
          return `<dict>${inner}</dict>`;
        }
        return `<string>${escapeXml(v)}</string>`;
      }

      function parsePlistNode(node) {
        if (!node) return null;
        switch (node.tagName) {
          case "dict": {
            const obj = {};
            const ch = Array.from(node.children);
            for (let i = 0; i < ch.length; i += 2) {
              if (ch[i] && ch[i].tagName === "key") {
                obj[ch[i].textContent] = parsePlistNode(ch[i + 1]);
              }
            }
            return obj;
          }
          case "array":
            return Array.from(node.children).map(parsePlistNode);
          case "string":
          case "date":
            return node.textContent || "";
          case "data":
            return (node.textContent || "").replace(/\s+/g, "");
          case "integer":
            return parseInt(node.textContent || "0", 10);
          case "real":
            return parseFloat(node.textContent || "0");
          case "true":
            return true;
          case "false":
            return false;
          default:
            return node.textContent || "";
        }
      }

      function parsePlistXml(xmlText) {
        if (!xmlText || !xmlText.includes("<plist")) return { doc: null, plist: null };
        const doc = new DOMParser().parseFromString(xmlText, "application/xml");
        if (doc.querySelector("parsererror")) return { doc: null, plist: null };
        const root = doc.querySelector("plist");
        if (!root || !root.firstElementChild) return { doc: null, plist: null };
        return { doc, plist: parsePlistNode(root.firstElementChild) };
      }

      function extractRecord(rec) {
        let xmlText = "";
        let plistObj = null;
        let headers = {};
        let rawJson = null;

        try {
          rawJson = JSON.parse(rec.rawText);
          if (rawJson && typeof rawJson === "object") {
            if (typeof rawJson.text === "string") xmlText = rawJson.text;
            else if (typeof rawJson.body === "string") xmlText = rawJson.body;
            else if (typeof rawJson.xml === "string") xmlText = rawJson.xml;
            else if (typeof rawJson.bodyBase64 === "string") xmlText = safeBase64Decode(rawJson.bodyBase64);
            else if (typeof rawJson.base64 === "string") xmlText = safeBase64Decode(rawJson.base64);

            if (rawJson.plist && typeof rawJson.plist === "object") plistObj = rawJson.plist;
            else if (rawJson.songList || rawJson.passwordToken || rawJson.failureType) plistObj = rawJson;

            if (rawJson.headers && typeof rawJson.headers === "object") headers = rawJson.headers;
          }
        } catch (_) {
          xmlText = rec.rawText || "";
        }

        const parsed = parsePlistXml(xmlText);
        return {
          doc: parsed.doc,
          plist: parsed.plist || plistObj,
          headers,
          rawJson
        };
      }

      function extractSinfBase64(item) {
        if (!item) return "";
        if (typeof item === "string") return item.replace(/\s+/g, "");
        const val = item.sinf !== undefined ? item.sinf : (item.sinfBase64 !== undefined ? item.sinfBase64 : item);
        if (typeof val === "string") return val.replace(/\s+/g, "");
        if (val && typeof val === "object") {
          if (typeof val.data === "string") return val.data.replace(/\s+/g, "");
          if (typeof val.base64 === "string") return val.base64.replace(/\s+/g, "");
          if (typeof val.__data === "string") return val.__data.replace(/\s+/g, "");
          if (Array.isArray(val.data)) return bytesToBase64(val.data);
          if (val instanceof Uint8Array) return bytesToBase64(val);
          if (Array.isArray(val)) return bytesToBase64(val);
        }
        return "";
      }

      function extractMetadataPlistBase64(doc, fallbackObj, email) {
        const ser = new XMLSerializer();
        let dictXml = null;
        if (doc) {
          const keys = Array.from(doc.getElementsByTagName("key"));
          for (const k of keys) {
            if (k.textContent === "metadata" && k.nextElementSibling && k.nextElementSibling.tagName === "dict") {
              dictXml = ser.serializeToString(k.nextElementSibling);
              break;
            }
          }
        }
        if (!dictXml && fallbackObj && typeof fallbackObj === "object") {
          dictXml = serializePlistValue(fallbackObj);
        }
        if (!dictXml) return "";
        if (email && !dictXml.includes("<key>apple-id</key>")) {
          const extra = `<key>apple-id</key><string>${escapeXml(email)}</string><key>userName</key><string>${escapeXml(email)}</string>`;
          dictXml = dictXml.replace(/<\/dict>\s*$/, extra + "</dict>");
        }
        const full = `<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n${dictXml}\n</plist>`;
        return utf8ToBase64(full);
      }

      function extractAssetFromEvents(events, email) {
        let tokenExpired = false;
        let lastFailure = null;
        let saw9610 = false;

        for (let i = events.length - 1; i >= 0; i--) {
          const { doc, plist, rawJson } = extractRecord(events[i]);

          if (plist) {
            const song = Array.isArray(plist.songList) ? plist.songList[0] : null;
            const songUrl = song && (song.URL || song.url);
            if (song && songUrl) {
              const sinfs = Array.isArray(song.sinfs)
                ? song.sinfs.map((s, idx) => ({
                    id: Number(s && s.id !== undefined ? s.id : idx),
                    sinfBase64: extractSinfBase64(s)
                  })).filter(s => s.sinfBase64.length > 0)
                : [];
              const metadataPlistBase64 = extractMetadataPlistBase64(doc, song.metadata, email);
              return {
                asset: {
                  downloadURL: String(songUrl),
                  sinfs,
                  metadataPlistBase64
                }
              };
            }

            const ft = String(plist.failureType || "");
            if (ft === "2034" || ft === "2042") {
              tokenExpired = true;
            } else if (ft === "9610") {
              saw9610 = true;
            } else if (ft && !lastFailure) {
              lastFailure = String(plist.customerMessage || `Apple báo lỗi (${ft})`);
            } else if (!lastFailure && typeof plist.customerMessage === "string" && plist.customerMessage && !plist.customerMessage.startsWith("AMD-Action:")) {
              lastFailure = plist.customerMessage;
            }
          }

          if (rawJson && typeof rawJson.downloadURL === "string" && rawJson.downloadURL.startsWith("http")) {
            const sinfs = Array.isArray(rawJson.sinfs)
              ? rawJson.sinfs.map((s, idx) => ({
                  id: Number(s && s.id !== undefined ? s.id : idx),
                  sinfBase64: extractSinfBase64(s)
                })).filter(s => s.sinfBase64.length > 0)
              : [];
            return {
              asset: {
                downloadURL: rawJson.downloadURL,
                sinfs,
                metadataPlistBase64: rawJson.metadataPlistBase64 || extractMetadataPlistBase64(doc, rawJson.metadata, email)
              }
            };
          }
        }

        if (tokenExpired) return { tokenExpired: true };
        if (lastFailure) return { failure: lastFailure };
        if (saw9610) return { failure: "Tài khoản Apple ID này chưa từng tải/mua ứng dụng này trên App Store (lỗi 9610).", is9610: true };
        return {};
      }

      function setInputValue(el, val) {
        if (!el) return;
        el.value = val;
        el.dispatchEvent(new Event("input", { bubbles: true }));
        el.dispatchEvent(new Event("change", { bubbles: true }));
      }

      function isAccountOnline() {
        const dot = document.getElementById("accountDot");
        return Boolean(dot && !dot.classList.contains("offline"));
      }

      function clickTab(name) {
        const btn = document.querySelector(`.tab[data-tab="${name}"]`);
        if (btn) btn.click();
      }

      function submitForm(form) {
        if (!form) return;
        form.dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }));
      }

      window.__vpnBridge = {
        async login(email, password, code) {
          try {
            clickTab("account");
            const form = document.getElementById("loginForm");
            const emailEl = document.getElementById("loginEmail");
            const passEl = document.getElementById("loginPassword");
            const codeEl = document.getElementById("loginCode");
            const codeGroup = document.getElementById("loginCodeGroup");
            const loginBtn = document.getElementById("loginBtn");
            const cancel2faBtn = document.getElementById("cancel2faBtn");
            const statusEl = document.getElementById("loginStatus");

            if (!form || !emailEl || !passEl || !loginBtn) {
              return JSON.stringify({ ok: false, message: "Trang web chưa tải xong giao diện đăng nhập." });
            }

            if (!code && cancel2faBtn && !cancel2faBtn.classList.contains("hidden")) {
              cancel2faBtn.click();
              await sleep(100);
            }

            const wasOnline = isAccountOnline();
            const prevAuthCount = (window.__vpnAuthEvents || []).length;
            const prevStatus = (statusEl && statusEl.textContent) || "";
            window.__vpnLastAlert = "";

            setInputValue(emailEl, email);
            setInputValue(passEl, password);
            if (codeEl) setInputValue(codeEl, code || "");

            submitForm(form);

            let sawBusy = false;
            const deadline = Date.now() + 55000;
            while (Date.now() < deadline) {
              await sleep(250);

              const busy = Boolean(loginBtn.disabled);
              if (busy) sawBusy = true;

              const authEvents = (window.__vpnAuthEvents || []).slice(prevAuthCount);
              for (let i = authEvents.length - 1; i >= 0; i--) {
                const { plist, headers } = extractRecord(authEvents[i]);
                if (plist && plist.passwordToken && plist.dsPersonId) {
                  await sleep(350);
                  const accInfo = plist.accountInfo || {};
                  const sf = (headers && (headers["x-set-apple-store-front"] || headers["X-Set-Apple-Store-Front"])) || "143441-1,29";
                  return JSON.stringify({
                    ok: true,
                    email: accInfo.appleId || email,
                    storeFront: String(sf)
                  });
                }
              }

              if (!code && codeGroup && !codeGroup.classList.contains("hidden") && !busy) {
                const msg = (statusEl && statusEl.textContent && statusEl.textContent.trim()) || "Apple đã gửi mã 2FA (6 số) tới thiết bị tin cậy của bạn.";
                return JSON.stringify({ ok: false, needs2FA: true, message: msg });
              }

              if (!wasOnline && isAccountOnline() && !busy) {
                return JSON.stringify({ ok: true, email, storeFront: "143441-1,29" });
              }

              const curStatus = (statusEl && statusEl.textContent && statusEl.textContent.trim()) || "";
              if (!busy && (sawBusy || authEvents.length > 0 || (curStatus && curStatus !== prevStatus))) {
                if (curStatus && !/đang|loading|chờ|kết nối|khởi tạo/i.test(curStatus)) {
                  if (/thành công|đã đăng nhập/i.test(curStatus) && isAccountOnline()) {
                    return JSON.stringify({ ok: true, email, storeFront: "143441-1,29" });
                  }
                  if (!code && codeGroup && !codeGroup.classList.contains("hidden")) {
                    return JSON.stringify({ ok: false, needs2FA: true, message: curStatus });
                  }
                  return JSON.stringify({ ok: false, needs2FA: false, message: curStatus });
                }
                if (window.__vpnLastAlert) {
                  return JSON.stringify({ ok: false, needs2FA: false, message: window.__vpnLastAlert });
                }
              }
            }

            const finalStatus = (statusEl && statusEl.textContent && statusEl.textContent.trim()) || "";
            return JSON.stringify({
              ok: false,
              message: finalStatus || "Quá thời gian phản hồi từ Apple. Vui lòng thử lại."
            });
          } catch (err) {
            return JSON.stringify({ ok: false, message: (err && err.message) ? err.message : String(err) });
          }
        },

        exportStorage() {
          const local = {};
          const session = {};
          try {
            for (let i = 0; i < localStorage.length; i++) {
              const k = localStorage.key(i);
              if (k !== null) local[k] = localStorage.getItem(k);
            }
          } catch (_) {}
          try {
            for (let i = 0; i < sessionStorage.length; i++) {
              const k = sessionStorage.key(i);
              if (k !== null) session[k] = sessionStorage.getItem(k);
            }
          } catch (_) {}
          return JSON.stringify({ local, session });
        },

        clearStorage() {
          try { localStorage.clear(); } catch (_) {}
          try { sessionStorage.clear(); } catch (_) {}
          return "ok";
        },

        async download(adamId, extVerId, preferredCountry, email) {
          try {
            const hydrateDeadline = Date.now() + 3500;
            while (!isAccountOnline() && Date.now() < hydrateDeadline) {
              await sleep(150);
            }
            if (!isAccountOnline()) {
              return JSON.stringify({ ok: false, tokenExpired: true, message: "Phiên đăng nhập Apple đã hết hạn." });
            }

            clickTab("search");
            const searchForm = document.getElementById("searchForm");
            const searchInput = document.getElementById("searchInput");
            const countrySelect = document.getElementById("countrySelect");
            const platformSelect = document.getElementById("platformSelect");
            const searchBtn = document.getElementById("searchBtn");
            const searchResults = document.getElementById("searchResults");
            const detailSection = document.getElementById("appDetailSection");
            const manualInput = document.getElementById("manualVersionInput");
            const manualBtn = document.getElementById("manualDownloadBtn");
            const latestBtn = document.getElementById("downloadLatestBtn");
            const searchStatus = document.getElementById("searchStatus");
            const versionStatus = document.getElementById("versionStatus");
            const resultCard = document.getElementById("downloadResultCard");
            const resultBody = document.getElementById("downloadResultBody");

            if (!searchForm || !searchInput || !detailSection) {
              return JSON.stringify({ ok: false, message: "Trang web chưa sẵn sàng để tìm ứng dụng." });
            }

            if (platformSelect) setInputValue(platformSelect, "software");

            const countriesToTry = [];
            if (preferredCountry) countriesToTry.push(preferredCountry);
            if (!countriesToTry.includes("US")) countriesToTry.push("US");
            if (!countriesToTry.includes("VN")) countriesToTry.push("VN");

            let openedDetail = false;
            for (const c of countriesToTry) {
              if (countrySelect) {
                const hasOpt = Array.from(countrySelect.options).some(o => o.value === c);
                setInputValue(countrySelect, hasOpt ? c : "US");
              }
              detailSection.classList.add("hidden");
              if (searchResults) searchResults.innerHTML = "";
              setInputValue(searchInput, String(adamId));
              submitForm(searchForm);

              const searchDeadline = Date.now() + 15000;
              while (Date.now() < searchDeadline) {
                await sleep(250);
                if (!detailSection.classList.contains("hidden")) {
                  openedDetail = true;
                  break;
                }
                if (searchResults && searchResults.children.length > 0 && (!searchBtn || !searchBtn.disabled)) {
                  const first = searchResults.firstElementChild;
                  const clickTarget = first.querySelector("button") || first;
                  clickTarget.click();
                  await sleep(450);
                  if (!detailSection.classList.contains("hidden")) {
                    openedDetail = true;
                    break;
                  }
                }
                if (searchBtn && !searchBtn.disabled && searchStatus && /không tìm thấy|lỗi/i.test(searchStatus.textContent || "")) {
                  break;
                }
              }
              if (openedDetail) break;
            }

            if (!openedDetail) {
              const msg = (searchStatus && searchStatus.textContent && searchStatus.textContent.trim()) || "Không mở được thông tin ứng dụng trên App Store.";
              return JSON.stringify({ ok: false, message: msg });
            }

            await sleep(400);

            if (resultCard) resultCard.classList.add("hidden");
            if (resultBody) resultBody.innerHTML = "";
            const prevVersionText = (versionStatus && versionStatus.textContent) || "";
            const prevSearchText = (searchStatus && searchStatus.textContent) || "";
            const prevDlCount = (window.__vpnDownloadEvents || []).length;
            window.__vpnLastAlert = "";

            const actionBtn = extVerId ? manualBtn : latestBtn;
            if (extVerId && manualInput) {
              setInputValue(manualInput, String(extVerId));
            }
            if (!actionBtn) {
              return JSON.stringify({ ok: false, message: "Không tìm thấy nút tải trên trang." });
            }
            actionBtn.click();

            const dlDeadline = Date.now() + 65000;
            let sawBusy = false;
            let lastNonFatalError = null;
            let doneQuietAt = 0;

            while (Date.now() < dlDeadline) {
              await sleep(300);
              const busy = Boolean(actionBtn.disabled);
              if (busy) {
                sawBusy = true;
                doneQuietAt = 0;
              }

              const events = (window.__vpnDownloadEvents || []).slice(prevDlCount);
              const extracted = extractAssetFromEvents(events, email);

              if (extracted.asset) {
                return JSON.stringify({ ok: true, asset: extracted.asset });
              }
              if (extracted.tokenExpired) {
                return JSON.stringify({
                  ok: false,
                  tokenExpired: true,
                  message: "Phiên đăng nhập Apple đã hết hạn."
                });
              }
              if (extracted.failure) {
                lastNonFatalError = extracted.failure;
              }

              const cardVisible = Boolean(resultCard && !resultCard.classList.contains("hidden"));
              const curResultText = (resultBody && resultBody.textContent && resultBody.textContent.trim()) || "";
              const curVersionText = (versionStatus && versionStatus.textContent && versionStatus.textContent.trim()) || "";
              const curSearchText = (searchStatus && searchStatus.textContent && searchStatus.textContent.trim()) || "";

              const statusChangedError =
                (curVersionText && curVersionText !== prevVersionText && /lỗi|thất bại|không thể|hết hạn|error|fail|9610/i.test(curVersionText))
                  ? curVersionText
                  : (curSearchText && curSearchText !== prevSearchText && /lỗi|thất bại|không thể|hết hạn|error|fail|9610/i.test(curSearchText))
                    ? curSearchText
                    : "";

              if (window.__vpnLastAlert && !busy) {
                return JSON.stringify({ ok: false, message: window.__vpnLastAlert });
              }

              if (!busy && (cardVisible || statusChangedError || sawBusy || events.length > 0)) {
                if (doneQuietAt === 0) {
                  doneQuietAt = Date.now();
                } else if (Date.now() - doneQuietAt > 1800) {
                  const retryExtracted = extractAssetFromEvents((window.__vpnDownloadEvents || []).slice(prevDlCount), email);
                  if (retryExtracted.asset) {
                    return JSON.stringify({ ok: true, asset: retryExtracted.asset });
                  }
                  const errMsg =
                    retryExtracted.failure ||
                    lastNonFatalError ||
                    statusChangedError ||
                    window.__vpnLastAlert ||
                    (curResultText ? curResultText.slice(0, 220) : "") ||
                    "Không lấy được liên kết tải từ Apple.";
                  return JSON.stringify({ ok: false, message: errMsg });
                }
              }
            }

            const finalHint =
              lastNonFatalError ||
              window.__vpnLastAlert ||
              (versionStatus && versionStatus.textContent && versionStatus.textContent.trim()) ||
              (searchStatus && searchStatus.textContent && searchStatus.textContent.trim()) ||
              "";
            return JSON.stringify({
              ok: false,
              message: finalHint || `Quá thời gian chờ phản hồi tải từ Apple (events=${(window.__vpnDownloadEvents || []).length - prevDlCount}).`
            });
          } catch (err) {
            return JSON.stringify({ ok: false, message: (err && err.message) ? err.message : String(err) });
          }
        }
      };

      return "ready";
    })();
    """#
}
#endif
