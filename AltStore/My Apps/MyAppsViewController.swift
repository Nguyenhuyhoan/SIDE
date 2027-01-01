
//
//  MyAppsViewController.swift
//  AltStore
//

@preconcurrency import UIKit
@preconcurrency import Intents
import SideSign
import SwiftUI
import MobileCoreServices
import Combine
import CoreData
import UniformTypeIdentifiers
import SemanticVersion
import ObjectiveC
#if !os(tvOS)
import WebKit
#endif
import Network
import Compression

import Nuke

private let maximumCollapsedUpdatesCount = 2
private var hasAppliedStaticWhiteCardThemeKey: UInt8 = 0

private struct CSSTheme {
    static func dynamic(light: UIColor, dark: UIColor) -> UIColor {
        return UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        }
    }
    
    static func cg(_ color: UIColor, for traitCollection: UITraitCollection) -> CGColor {
        return color.resolvedColor(with: traitCollection).cgColor
    }
    
    static let pureWhite = UIColor.white
    
    static let white = dynamic(
        light: .white,
        dark: UIColor(red: 27/255, green: 31/255, blue: 48/255, alpha: 1.0)
    )
    static let light = dynamic(
        light: UIColor(red: 248/255, green: 249/255, blue: 250/255, alpha: 1.0),
        dark: UIColor(red: 36/255, green: 42/255, blue: 62/255, alpha: 1.0)
    )
    static let border = dynamic(
        light: UIColor(red: 230/255, green: 235/255, blue: 242/255, alpha: 1.0),
        dark: UIColor(white: 1.0, alpha: 0.11)
    )
    static let blue = dynamic(
        light: UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 1.0)
    )
    static let pillSolidBlue = dynamic(
        light: UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 24/255, green: 119/255, blue: 242/255, alpha: 1.0)
    )
    static let pillBg = dynamic(
        light: UIColor(red: 238/255, green: 245/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 0.16)
    )
    static let pillBorder = dynamic(
        light: UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 0.22),
        dark: UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 0.34)
    )
    static let purple = dynamic(
        light: UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0),
        dark: UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 1.0)
    )
    static let purplePillBg = dynamic(
        light: UIColor(red: 244/255, green: 238/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 0.16)
    )
    static let purplePillBorder = dynamic(
        light: UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.28),
        dark: UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 0.36)
    )
    static let green = dynamic(
        light: UIColor(red: 36/255, green: 162/255, blue: 68/255, alpha: 1.0),
        dark: UIColor(red: 56/255, green: 212/255, blue: 96/255, alpha: 1.0)
    )
    static let red = dynamic(
        light: UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 88/255, blue: 104/255, alpha: 1.0)
    )
    static let redBg = dynamic(
        light: UIColor(red: 255/255, green: 240/255, blue: 242/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 88/255, blue: 104/255, alpha: 0.16)
    )
    static let magenta = dynamic(
        light: UIColor(red: 228/255, green: 30/255, blue: 99/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 82/255, blue: 142/255, alpha: 1.0)
    )
    static let textPrimary = dynamic(
        light: UIColor(red: 15/255, green: 20/255, blue: 32/255, alpha: 1.0),
        dark: UIColor(red: 243/255, green: 246/255, blue: 252/255, alpha: 1.0)
    )
    static let textSecondary = dynamic(
        light: UIColor(red: 82/255, green: 92/255, blue: 112/255, alpha: 1.0),
        dark: UIColor(red: 175/255, green: 186/255, blue: 210/255, alpha: 1.0)
    )
    
    static let bgGradientStartColor = dynamic(
        light: UIColor(red: 243/255, green: 226/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 17/255, green: 19/255, blue: 31/255, alpha: 1.0)
    )
    static let bgGradientEndColor = dynamic(
        light: UIColor(red: 224/255, green: 246/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 12/255, green: 23/255, blue: 38/255, alpha: 1.0)
    )
    
    static let heroStartColor = dynamic(
        light: UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.95),
        dark: UIColor(red: 22/255, green: 106/255, blue: 228/255, alpha: 0.92)
    )
    static let heroEndColor = dynamic(
        light: UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.92),
        dark: UIColor(red: 98/255, green: 54/255, blue: 184/255, alpha: 0.90)
    )
    static let heroActionBg = dynamic(
        light: .white,
        dark: UIColor(red: 27/255, green: 31/255, blue: 48/255, alpha: 0.92)
    )
    static let cardShadow = dynamic(
        light: UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 1.0),
        dark: .black
    )
    
    static let cornerRadius: CGFloat = 16.0
}

private final class MyAppsGradientBackgroundView: UIView {
    override class var layerClass: AnyClass {
        return CAGradientLayer.self
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupGradient()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupGradient()
    }
    
    private func setupGradient() {
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        refreshGradient(for: self.traitCollection)
    }
    
    func refreshGradient(for traits: UITraitCollection) {
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.colors = [
            CSSTheme.cg(CSSTheme.bgGradientStartColor, for: traits),
            CSSTheme.cg(CSSTheme.bgGradientEndColor, for: traits)
        ]
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if self.traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            refreshGradient(for: self.traitCollection)
        }
    }
}

extension MyAppsViewController
{
    private enum Section: Int, CaseIterable
    {
        case noUpdates
        case updates
        case activeApps
        case inactiveApps
    }
}

@objc(MyAppsViewController)
class MyAppsViewController: UICollectionViewController
{
    private let coordinator = NSFileCoordinator()
    private let operationQueue = OperationQueue()
    
    private lazy var dataSource = self.makeDataSource()
    private lazy var noUpdatesDataSource = self.makeNoUpdatesDataSource()
    private lazy var updatesDataSource = self.makeUpdatesDataSource()
    private lazy var activeAppsDataSource = self.makeActiveAppsDataSource()
    private lazy var inactiveAppsDataSource = self.makeInactiveAppsDataSource()
    private lazy var unsupportedUpdates = Set<StoreApp>()
    
    private var prototypeUpdateCell: UpdateCollectionViewCell!
    private var sideloadingProgressView: UIProgressView!
    
    private var isUpdateSectionCollapsed = true
    private var expandedAppUpdates = Set<String>()
    private var isRefreshingAllApps = false
    private var refreshGroup: RefreshGroup?
    private var sideloadingProgress: Progress?
    private var dropDestinationIndexPath: IndexPath?
    private var isCheckingForUpdates = false
    private var didChangeActiveApps = false
    private var previousInactiveAppsCount = 0
    private var statusDotView: UIView?
    
    private var heroContainerView: UIView?
    private var heroCardView: UIView?
    private var heroGradientLayer: CAGradientLayer?
    private var heroSideloadButton: UIButton?
    private var heroSideloadSpinner: UIActivityIndicatorView?
    private var heroLiveContainerButton: UIButton?
    private var heroDoctorButton: UIButton?
    private var heroOldVPNButton: UIButton?
    private var floatingBackButton: UIButton?
    private let heroTopSpace: CGFloat = 136.0
    
    private var _imagePickerInstalledApp: InstalledApp?
    private var _viewDidAppear = false
    private var pendingImportURL: URL?
    
    private var minimuxerStatusCheckTask: Task<Void, Never>?
    
    private var cachedUpdateSizes = [String: CGSize]()
    private var lastAppIDsFetchDate: Date?
    private var isFetchingAppIDs = false
    private let appIDsFetchCooldown: TimeInterval = 15 * 60
    
    private var cachedTeamIdentifiers: [String] = []
    private var cachedCleanBundleIDs: [String: String] = [:]
    
    private var activeTeam: ALTTeam? {
        didSet {
            if oldValue?.identifier != activeTeam?.identifier {
                self.refreshCachedTeamIdentifiers()
            }
        }
    }
    
    private func refreshCachedTeamIdentifiers()
    {
        let context = DatabaseManager.shared.viewContext
        var identifiers = [String]()
        
        if let activeID = self.activeTeam?.identifier, !activeID.isEmpty {
            identifiers.append(activeID)
        }
        
        let allTeams = Team.all(in: context)
        for team in allTeams where !team.identifier.isEmpty {
            if !identifiers.contains(where: { $0.caseInsensitiveCompare(team.identifier) == .orderedSame }) {
                identifiers.append(team.identifier)
            }
        }
        
        self.cachedTeamIdentifiers = identifiers
        self.cachedCleanBundleIDs.removeAll(keepingCapacity: true)
    }
    
    private func resolveCurrentManagedTeam() -> Team?
    {
        let context = DatabaseManager.shared.viewContext
        if let activeTeam = self.activeTeam
        {
            if let team = Team.first(satisfying: NSPredicate(format: "%K == %@", #keyPath(Team.identifier), activeTeam.identifier), in: context)
            {
                return team
            }
        }
        return DatabaseManager.shared.activeTeam(in: context)
    }
    
    #if !os(tvOS)
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return self.traitCollection.userInterfaceStyle == .dark ? .lightContent : .darkContent
    }
    #endif
    
    required init?(coder aDecoder: NSCoder)
    {
        super.init(coder: aDecoder)
        
        NotificationCenter.default.addObserver(self, selector: #selector(MyAppsViewController.didFetchSource(_:)), name: AppManager.didFetchSourceNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(MyAppsViewController.importApp(_:)), name: AppDelegate.importAppDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(MyAppsViewController.appIDsViewControllerDidDismiss(_:)), name: AppIDsViewController.didDismissNotification, object: nil)
    }
    
    deinit {
        minimuxerStatusCheckTask?.cancel()
        minimuxerStatusCheckTask = nil
    }
    
    override func viewDidLoad()
    {
        super.viewDidLoad()
        
        self.refreshCachedTeamIdentifiers()
        
        if self.navigationItem.leftBarButtonItems == nil {
            self.navigationItem.leftBarButtonItems = []
        }
        
        self.title = nil
        self.navigationItem.title = nil
        self.navigationController?.delegate = self
        self.navigationController?.setNavigationBarHidden(true, animated: false)
        #if !os(tvOS)
        self.navigationItem.largeTitleDisplayMode = .never
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        #endif
        
        self.updatesDataSource.fetchedResultsController.delegate = self
        self.activeAppsDataSource.fetchedResultsController.delegate = self
        self.inactiveAppsDataSource.fetchedResultsController.delegate = self
        
        self.collectionView.dataSource = self.dataSource
        self.collectionView.prefetchDataSource = self.dataSource
        self.dataSource.contentView = self.collectionView
        #if !os(tvOS)
        self.collectionView.dragDelegate = self
        self.collectionView.dropDelegate = self
        self.collectionView.dragInteractionEnabled = false
        #endif
                
        self.prototypeUpdateCell = UpdateCollectionViewCell.instantiate(with: UpdateCollectionViewCell.nib)
        self.prototypeUpdateCell.contentView.translatesAutoresizingMaskIntoConstraints = false
        
        self.collectionView.register(UpdateCollectionViewCell.nib, forCellWithReuseIdentifier: "UpdateCell")
        self.collectionView.register(UpdatesCollectionHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "UpdatesHeader")
        self.collectionView.register(InstalledAppsCollectionHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "ActiveAppsHeader")
        self.collectionView.register(InstalledAppsCollectionHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "InactiveAppsHeader")
        
        #if !os(tvOS)
        let refreshControl = UIRefreshControl()
        refreshControl.tintColor = CSSTheme.blue
        refreshControl.addTarget(self, action: #selector(MyAppsViewController.checkForUpdates(_:)), for: .primaryActionTriggered)
        self.collectionView.refreshControl = refreshControl
        #endif
        
        #if !os(tvOS)
        self.sideloadingProgressView = UIProgressView(progressViewStyle: .bar)
        #else
        self.sideloadingProgressView = UIProgressView(progressViewStyle: .default)
        #endif
        self.sideloadingProgressView.translatesAutoresizingMaskIntoConstraints = false
        self.sideloadingProgressView.progressTintColor = CSSTheme.green
        self.sideloadingProgressView.trackTintColor = UIColor.white.withAlphaComponent(0.25)
        self.sideloadingProgressView.progress = 0
        self.sideloadingProgressView.isHidden = true
        
        self.applySmartWebCSSTheme()
        
        #if !os(tvOS)
        self.registerForPreviewing(with: self, sourceView: self.collectionView)
        #endif
        
        NotificationCenter.default.addObserver(self, selector: #selector(MyAppsViewController.didChangeAppIcon(_:)), name: UIApplication.didChangeAppIconNotification, object: nil)
        
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            let team = try? await AuthManager.shared.getAuthenticatedTeam()
            if self.activeTeam != team
            {
                self.activeTeam = team
                self.collectionView.collectionViewLayout.invalidateLayout()
                self.collectionView.reloadData()
            }
        }
    }
    
    override func viewWillAppear(_ animated: Bool)
    {
        super.viewWillAppear(animated)
        self.navigationController?.setNavigationBarHidden(true, animated: animated)
        self.refreshAppearanceForCurrentTraitCollection()
        
        self.startMinimuxerStatusMonitoring()
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?)
    {
        super.traitCollectionDidChange(previousTraitCollection)
        guard self.traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) else { return }
        self.cachedUpdateSizes.removeAll()
        self.refreshAppearanceForCurrentTraitCollection()
    }
    
    override func viewIsAppearing(_ animated: Bool)
    {
        super.viewIsAppearing(animated)
        
        self.navigationController?.setNavigationBarHidden(true, animated: false)
        self.refreshCachedTeamIdentifiers()
        
        let shouldVerifyTeam: Bool = {
            guard self.activeTeam != nil else { return true }
            guard let lastFetch = self.lastAppIDsFetchDate else { return true }
            return Date().timeIntervalSince(lastFetch) >= self.appIDsFetchCooldown
        }()
        
        if shouldVerifyTeam
        {
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                let team = try? await AuthManager.shared.getAuthenticatedTeam()
                if self.activeTeam != team
                {
                    self.activeTeam = team
                    self.collectionView.collectionViewLayout.invalidateLayout()
                    self.collectionView.reloadData()
                }
            }
        }
        
        self.collectionView.collectionViewLayout.invalidateLayout()
        self.collectionView.reloadData()
        
        self.update()
        
        self.fetchAppIDs(force: false)
        
        self.previousInactiveAppsCount = self.inactiveAppsDataSource.itemCount
    }
    
    override func viewDidLayoutSubviews()
    {
        super.viewDidLayoutSubviews()
        if let heroContainer = self.heroContainerView {
            heroContainer.frame = CGRect(x: 0, y: -self.heroTopSpace, width: self.collectionView.bounds.width, height: self.heroTopSpace)
        }
        if let heroCard = self.heroCardView {
            self.heroGradientLayer?.frame = heroCard.bounds
        }
    }
    
    override func viewDidAppear(_ animated: Bool)
    {
        super.viewDidAppear(animated)
        
        _viewDidAppear = true

        if let pendingURL = self.pendingImportURL {
            self.pendingImportURL = nil
            self.presentImportDialog(for: pendingURL)
        }
    }
    
    override func viewWillDisappear(_ animated: Bool)
    {
        super.viewWillDisappear(animated)
        
        self.stopMinimuxerStatusMonitoring()
    }
    
    private func startMinimuxerStatusMonitoring()
    {
        guard minimuxerStatusCheckTask == nil else { return }
        
        minimuxerStatusCheckTask = Task { [weak self] in
            let status = await isMinimuxerReady()
            guard !Task.isCancelled else { return }
            self?.updateStatusDot(isReady: status.isSuccess)
            
            for await result in minimuxerStatusPublisher.values {
                guard !Task.isCancelled, let self = self else { break }
                self.updateStatusDot(isReady: result.isSuccess)
            }
        }
    }
    
    private func stopMinimuxerStatusMonitoring()
    {
        minimuxerStatusCheckTask?.cancel()
        minimuxerStatusCheckTask = nil
    }
    
    private func updateStatusDot(isReady: Bool)
    {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let dot = self.statusDotView else { return }
            
            let targetColor: UIColor = isReady ? CSSTheme.green : CSSTheme.magenta
            
            if dot.alpha == 0.0 {
                dot.backgroundColor = targetColor
                UIView.animate(withDuration: 0.35, delay: 0.1, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.8, options: [], animations: {
                    dot.transform = .identity
                    dot.alpha = 1.0
                }, completion: nil)
            } else if dot.backgroundColor != targetColor {
                UIView.animate(withDuration: 0.25, delay: 0.0, options: [.beginFromCurrentState, .curveEaseInOut]) {
                    dot.backgroundColor = targetColor
                    dot.transform = CGAffineTransform(scaleX: 1.3, y: 1.3)
                } completion: { _ in
                    UIView.animate(withDuration: 0.15, delay: 0.0, options: .curveEaseInOut) {
                        dot.transform = .identity
                    }
                }
            }
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?)
    {
        let controller = segue.destination
        controller.title = nil
        controller.navigationItem.title = nil
        #if !os(tvOS)
        controller.navigationItem.largeTitleDisplayMode = .never
        #endif
        
        guard let identifier = segue.identifier else { return }
        
        switch identifier
        {
        case "showApp", "showUpdate":
            guard let cell = sender as? UICollectionViewCell, let indexPath = self.collectionView.indexPath(for: cell) else { return }
            
            let installedApp = self.dataSource.item(at: indexPath)
            
            let appViewController = segue.destination as! AppViewController
            appViewController.app = installedApp.storeApp
            
        case "showAppIDs":
            let navigationController = segue.destination as? UINavigationController
            let appIDsViewController = navigationController?.viewControllers.first as? AppIDsViewController
            appIDsViewController?.activeTeam = self.activeTeam ?? self.resolveCurrentManagedTeam()?.altTeam
            
        default: break
        }
    }
    
    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool
    {
        guard identifier == "showApp" else { return true }
        
        guard let cell = sender as? UICollectionViewCell, let indexPath = self.collectionView.indexPath(for: cell) else { return true }
        
        let installedApp = self.dataSource.item(at: indexPath)
        return !installedApp.isSideloaded
    }
    
    @IBAction func unwindToMyAppsViewController(_ segue: UIStoryboardSegue)
    {
    }
}

extension MyAppsViewController: UINavigationControllerDelegate, UIGestureRecognizerDelegate {
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        navigationController.setNavigationBarHidden(true, animated: false)
        viewController.title = nil
        viewController.navigationItem.title = nil
        #if !os(tvOS)
        viewController.navigationItem.largeTitleDisplayMode = .never
        #endif
        
        let isRoot = (viewController === navigationController.viewControllers.first)
        let isDiagnosticScreen = (viewController is SystemDiagnosticViewController)
        updateFloatingBackButton(in: navigationController, show: !isRoot && !isDiagnosticScreen)
    }
    
    private func updateFloatingBackButton(in nav: UINavigationController, show: Bool) {
        if self.floatingBackButton == nil {
            let btn = UIButton(type: .system)
            btn.translatesAutoresizingMaskIntoConstraints = false
            
            let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
            btn.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
            btn.tintColor = CSSTheme.blue
            btn.backgroundColor = CSSTheme.white.withAlphaComponent(0.92)
            
            btn.layer.cornerRadius = 17
            btn.layer.borderWidth = 1.0
            btn.layer.shadowColor = UIColor.black.cgColor
            btn.layer.shadowOffset = CGSize(width: 0, height: 2)
            btn.layer.shadowRadius = 6
            
            btn.addTarget(self, action: #selector(handleFloatingBackTap), for: .touchUpInside)
            nav.view.addSubview(btn)
            
            NSLayoutConstraint.activate([
                btn.leadingAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
                btn.topAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.topAnchor, constant: 6),
                btn.widthAnchor.constraint(equalToConstant: 34),
                btn.heightAnchor.constraint(equalToConstant: 34)
            ])
            
            self.floatingBackButton = btn
        }
        
        guard let btn = self.floatingBackButton else { return }
        let isDark = nav.traitCollection.userInterfaceStyle == .dark
        btn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: nav.traitCollection)
        btn.layer.shadowOpacity = isDark ? 0.38 : 0.15
        nav.view.bringSubviewToFront(btn)
        
        UIView.animate(withDuration: 0.2) {
            btn.alpha = show ? 1.0 : 0.0
            btn.isHidden = !show
        }
    }
    
    @objc private func handleFloatingBackTap() {
        self.navigationController?.popViewController(animated: true)
    }
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        #if !os(tvOS)
        if gestureRecognizer === self.navigationController?.interactivePopGestureRecognizer {
            return (self.navigationController?.viewControllers.count ?? 0) > 1
        }
        #endif
        return true
    }
}

private extension MyAppsViewController {
    
    func applySmartWebCSSTheme() {
        let bgView = MyAppsGradientBackgroundView(frame: UIScreen.main.bounds)
        bgView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.collectionView.backgroundView = bgView
        self.collectionView.backgroundColor = .clear
        
        self.collectionView.contentInset.top = self.heroTopSpace
        self.collectionView.contentInset.bottom = 40
        
        setupCSSHeroBanner()
        
        #if !os(tvOS)
        if let tabAppearance = self.tabBarController?.tabBar.standardAppearance {
            tabAppearance.stackedLayoutAppearance.normal.badgeBackgroundColor = CSSTheme.blue
            self.navigationController?.tabBarItem.scrollEdgeAppearance = tabAppearance
        }
        #endif
        self.navigationController?.tabBarItem.title = "Ứng dụng"
    }
    
    func refreshHeroBannerColors() {
        let traits = self.traitCollection
        let isDark = traits.userInterfaceStyle == .dark
        
        if let heroCard = self.heroCardView {
            heroCard.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadow, for: traits)
            heroCard.layer.shadowOpacity = isDark ? 0.42 : 0.25
        }
        if let gradient = self.heroGradientLayer {
            gradient.colors = [
                CSSTheme.cg(CSSTheme.heroStartColor, for: traits),
                CSSTheme.cg(CSSTheme.heroEndColor, for: traits)
            ]
            gradient.borderColor = CSSTheme.pureWhite.withAlphaComponent(isDark ? 0.20 : 0.32).cgColor
        }
        if let addBtn = self.heroSideloadButton {
            addBtn.layer.borderWidth = isDark ? 1.0 : 0.0
            addBtn.layer.borderColor = CSSTheme.pureWhite.withAlphaComponent(0.32).cgColor
        }
    }
    
    func setupCSSHeroBanner() {
        let headerContainer = UIView(frame: CGRect(x: 0, y: -self.heroTopSpace, width: self.collectionView.bounds.width, height: self.heroTopSpace))
        headerContainer.backgroundColor = .clear
        headerContainer.autoresizingMask = [.flexibleWidth]
        self.heroContainerView = headerContainer
        
        let heroCard = UIView()
        heroCard.translatesAutoresizingMaskIntoConstraints = false
        heroCard.layer.cornerRadius = CSSTheme.cornerRadius
        heroCard.layer.masksToBounds = false
        heroCard.layer.shadowOffset = CGSize(width: 0, height: 6)
        heroCard.layer.shadowRadius = 16
        self.heroCardView = heroCard
        
        let gradient = CAGradientLayer()
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.cornerRadius = CSSTheme.cornerRadius
        gradient.borderWidth = 1.1
        heroCard.layer.insertSublayer(gradient, at: 0)
        self.heroGradientLayer = gradient
        
        let titleStack = UIStackView()
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleStack.axis = .horizontal
        titleStack.alignment = .center
        titleStack.spacing = 6
        
        let appIconView = UIImageView(image: UIImage(named: "AppIcon60x60") ?? UIImage(systemName: "square.stack.3d.up.fill"))
        appIconView.tintColor = CSSTheme.pureWhite
        appIconView.contentMode = .scaleAspectFill
        appIconView.layer.cornerRadius = 7
        appIconView.layer.masksToBounds = true
        appIconView.layer.borderWidth = 1.0
        appIconView.layer.borderColor = CSSTheme.pureWhite.withAlphaComponent(0.6).cgColor
        appIconView.translatesAutoresizingMaskIntoConstraints = false
        
        let titleLabel = UILabel()
        titleLabel.text = "Ứng dụng của tôi"
        titleLabel.font = UIFont.systemFont(ofSize: 19, weight: .heavy)
        titleLabel.textColor = CSSTheme.pureWhite
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOffset = CGSize(width: 1, height: 2)
        titleLabel.layer.shadowRadius = 4
        titleLabel.layer.shadowOpacity = 0.35
        
        let dot = UIView()
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.layer.cornerRadius = 4.5
        dot.backgroundColor = CSSTheme.green
        dot.layer.borderWidth = 1.5
        dot.layer.borderColor = CSSTheme.pureWhite.cgColor
        dot.transform = CGAffineTransform(scaleX: 0.01, y: 0.01)
        dot.alpha = 0.0
        self.statusDotView = dot
        
        NSLayoutConstraint.activate([
            appIconView.widthAnchor.constraint(equalToConstant: 24),
            appIconView.heightAnchor.constraint(equalToConstant: 24),
            dot.widthAnchor.constraint(equalToConstant: 9),
            dot.heightAnchor.constraint(equalToConstant: 9)
        ])
        
        titleStack.addArrangedSubview(appIconView)
        titleStack.addArrangedSubview(titleLabel)
        titleStack.addArrangedSubview(dot)
        
        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = "Quản lý, cài đặt tệp .ipa & gia hạn ứng dụng dễ dàng"
        subLabel.font = UIFont.systemFont(ofSize: 12.2, weight: .medium)
        subLabel.textColor = CSSTheme.pureWhite.withAlphaComponent(0.95)
        subLabel.textAlignment = .center
        subLabel.numberOfLines = 1
        subLabel.adjustsFontSizeToFitWidth = true
        
        let addBtn = UIButton(type: .system)
        addBtn.translatesAutoresizingMaskIntoConstraints = false
        let plusConfig = UIImage.SymbolConfiguration(pointSize: 11.5, weight: .bold)
        addBtn.setImage(UIImage(systemName: "plus.circle.fill", withConfiguration: plusConfig), for: .normal)
        addBtn.setTitle(" IPA", for: .normal)
        addBtn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
        addBtn.tintColor = CSSTheme.blue
        addBtn.setTitleColor(CSSTheme.blue, for: .normal)
        addBtn.backgroundColor = CSSTheme.heroActionBg
        addBtn.layer.cornerRadius = 14
        addBtn.contentEdgeInsets = UIEdgeInsets(top: 5, left: 9, bottom: 5, right: 10)
        addBtn.layer.shadowColor = UIColor.black.cgColor
        addBtn.layer.shadowOffset = CGSize(width: 0, height: 2)
        addBtn.layer.shadowRadius = 4
        addBtn.layer.shadowOpacity = 0.18
        addBtn.addTarget(self, action: #selector(handleHeroSideloadButtonTap(_:)), for: .touchUpInside)
        self.heroSideloadButton = addBtn
        
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.color = CSSTheme.blue
        spinner.hidesWhenStopped = true
        addBtn.addSubview(spinner)
        self.heroSideloadSpinner = spinner
        
        let lcBtn = UIButton(type: .system)
        lcBtn.translatesAutoresizingMaskIntoConstraints = false
        let lcIconConfig = UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)
        let lcIcon = UIImage(systemName: "escape", withConfiguration: lcIconConfig)
            ?? UIImage(systemName: "arrow.up.forward.app.fill", withConfiguration: lcIconConfig)
        lcBtn.setImage(lcIcon, for: .normal)
        lcBtn.setTitle(nil, for: .normal)
        lcBtn.tintColor = CSSTheme.pureWhite
        lcBtn.backgroundColor = CSSTheme.pureWhite.withAlphaComponent(0.24)
        lcBtn.layer.cornerRadius = 14
        lcBtn.layer.borderWidth = 1.0
        lcBtn.layer.borderColor = CSSTheme.pureWhite.withAlphaComponent(0.55).cgColor
        lcBtn.layer.shadowColor = UIColor.black.cgColor
        lcBtn.layer.shadowOffset = CGSize(width: 0, height: 2)
        lcBtn.layer.shadowRadius = 4
        lcBtn.layer.shadowOpacity = 0.12
        lcBtn.accessibilityLabel = "Chuyển qua LiveContainer"
        lcBtn.addTarget(self, action: #selector(handleHeroLiveContainerTap(_:)), for: .touchUpInside)
        self.heroLiveContainerButton = lcBtn
        
        let doctorBtn = UIButton(type: .system)
        doctorBtn.translatesAutoresizingMaskIntoConstraints = false
        let docIconCfg = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        doctorBtn.setImage(UIImage(systemName: "stethoscope", withConfiguration: docIconCfg), for: .normal)
        doctorBtn.setTitle(" Bác Sĩ Hệ Thống", for: .normal)
        doctorBtn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
        doctorBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        doctorBtn.titleLabel?.minimumScaleFactor = 0.8
        doctorBtn.tintColor = CSSTheme.pureWhite
        doctorBtn.setTitleColor(CSSTheme.pureWhite, for: .normal)
        doctorBtn.backgroundColor = CSSTheme.pureWhite.withAlphaComponent(0.20)
        doctorBtn.layer.cornerRadius = 13.5
        doctorBtn.layer.borderWidth = 1.0
        doctorBtn.layer.borderColor = CSSTheme.pureWhite.withAlphaComponent(0.48).cgColor
        doctorBtn.contentEdgeInsets = UIEdgeInsets(top: 5, left: 10, bottom: 5, right: 10)
        doctorBtn.addTarget(self, action: #selector(openSystemDiagnostic(_:)), for: .touchUpInside)
        self.heroDoctorButton = doctorBtn
        
        let oldVPNBtn = UIButton(type: .system)
        oldVPNBtn.translatesAutoresizingMaskIntoConstraints = false
        let vpnIconCfg = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        oldVPNBtn.setImage(UIImage(systemName: "arrow.down.circle.fill", withConfiguration: vpnIconCfg), for: .normal)
        oldVPNBtn.setTitle(" Tải VPN Cũ", for: .normal)
        oldVPNBtn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
        oldVPNBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        oldVPNBtn.titleLabel?.minimumScaleFactor = 0.8
        oldVPNBtn.tintColor = CSSTheme.pureWhite
        oldVPNBtn.setTitleColor(CSSTheme.pureWhite, for: .normal)
        oldVPNBtn.backgroundColor = CSSTheme.pureWhite.withAlphaComponent(0.24)
        oldVPNBtn.layer.cornerRadius = 13.5
        oldVPNBtn.layer.borderWidth = 1.0
        oldVPNBtn.layer.borderColor = CSSTheme.pureWhite.withAlphaComponent(0.55).cgColor
        oldVPNBtn.contentEdgeInsets = UIEdgeInsets(top: 5, left: 10, bottom: 5, right: 10)
        oldVPNBtn.addTarget(self, action: #selector(openOldVPNInstaller(_:)), for: .touchUpInside)
        self.heroOldVPNButton = oldVPNBtn
        
        let bottomButtonsStack = UIStackView(arrangedSubviews: [doctorBtn, oldVPNBtn])
        bottomButtonsStack.translatesAutoresizingMaskIntoConstraints = false
        bottomButtonsStack.axis = .horizontal
        bottomButtonsStack.alignment = .fill
        bottomButtonsStack.distribution = .fillEqually
        bottomButtonsStack.spacing = 8
        
        self.refreshHeroBannerColors()
        
        self.sideloadingProgressView.layer.cornerRadius = 2
        self.sideloadingProgressView.clipsToBounds = true
        
        heroCard.addSubview(titleStack)
        heroCard.addSubview(subLabel)
        heroCard.addSubview(addBtn)
        heroCard.addSubview(lcBtn)
        heroCard.addSubview(bottomButtonsStack)
        heroCard.addSubview(self.sideloadingProgressView)
        headerContainer.addSubview(heroCard)
        self.collectionView.addSubview(headerContainer)
        
        NSLayoutConstraint.activate([
            heroCard.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor, constant: 16),
            heroCard.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor, constant: -16),
            heroCard.topAnchor.constraint(equalTo: headerContainer.topAnchor, constant: 4),
            heroCard.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -6),
            
            addBtn.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 10),
            addBtn.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 11),
            addBtn.heightAnchor.constraint(equalToConstant: 28),
            
            spinner.centerXAnchor.constraint(equalTo: addBtn.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: addBtn.centerYAnchor),
            
            lcBtn.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -10),
            lcBtn.centerYAnchor.constraint(equalTo: addBtn.centerYAnchor),
            lcBtn.widthAnchor.constraint(equalToConstant: 30),
            lcBtn.heightAnchor.constraint(equalToConstant: 28),
            
            titleStack.centerXAnchor.constraint(equalTo: heroCard.centerXAnchor),
            titleStack.centerYAnchor.constraint(equalTo: addBtn.centerYAnchor),
            titleStack.leadingAnchor.constraint(greaterThanOrEqualTo: addBtn.trailingAnchor, constant: 8),
            titleStack.trailingAnchor.constraint(lessThanOrEqualTo: lcBtn.leadingAnchor, constant: -8),
            
            subLabel.topAnchor.constraint(equalTo: addBtn.bottomAnchor, constant: 8),
            subLabel.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 12),
            subLabel.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -12),
            
            bottomButtonsStack.topAnchor.constraint(equalTo: subLabel.bottomAnchor, constant: 8),
            bottomButtonsStack.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 10),
            bottomButtonsStack.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -10),
            bottomButtonsStack.heightAnchor.constraint(equalToConstant: 27),
            
            self.sideloadingProgressView.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 12),
            self.sideloadingProgressView.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -12),
            self.sideloadingProgressView.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor, constant: -3),
            self.sideloadingProgressView.heightAnchor.constraint(equalToConstant: 3)
        ])
        
        heroCard.alpha = 0
        heroCard.transform = CGAffineTransform(translationX: 0, y: -10)
        UIView.animate(withDuration: 0.5, delay: 0.05, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            heroCard.alpha = 1
            heroCard.transform = .identity
        }
    }
    
    func setSideloadingActivity(_ isIndicating: Bool) {
        self.navigationItem.leftBarButtonItem?.isIndicatingActivity = isIndicating
        guard let btn = self.heroSideloadButton, let spinner = self.heroSideloadSpinner else { return }
        if isIndicating {
            btn.setTitle("         ", for: .normal)
            btn.setImage(nil, for: .normal)
            spinner.startAnimating()
            btn.isUserInteractionEnabled = false
        } else {
            spinner.stopAnimating()
            let plusConfig = UIImage.SymbolConfiguration(pointSize: 11.5, weight: .bold)
            btn.setImage(UIImage(systemName: "plus.circle.fill", withConfiguration: plusConfig), for: .normal)
            btn.setTitle(" IPA", for: .normal)
            btn.isUserInteractionEnabled = true
        }
    }
    
    @objc func handleHeroSideloadButtonTap(_ sender: UIButton) {
        animateButtonBounce(sender)
        let barButton = self.navigationItem.leftBarButtonItem ?? UIBarButtonItem()
        self.sideloadApp(barButton)
    }
    
    @objc func openSystemDiagnostic(_ sender: UIButton) {
        animateButtonBounce(sender)
        let diagnosticVC = SystemDiagnosticViewController()
        if let nav = self.navigationController {
            nav.pushViewController(diagnosticVC, animated: true)
        } else {
            let nav = UINavigationController(rootViewController: diagnosticVC)
            nav.modalPresentationStyle = .pageSheet
            self.present(nav, animated: true)
        }
    }
    
    @objc func openOldVPNInstaller(_ sender: UIButton) {
        animateButtonBounce(sender)
        #if !os(tvOS)
        let vc = OldVPNInstallerViewController()
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .pageSheet
        self.present(nav, animated: true)
        #else
        ToastView(text: "Không hỗ trợ trên tvOS", detailText: nil).show(in: self)
        #endif
    }
    
    @objc func handleHeroLiveContainerTap(_ sender: UIButton) {
        animateButtonBounce(sender)
        
        let escapeSelector = NSSelectorFromString("escapeButtonTapped:")
        if self.responds(to: escapeSelector) {
            _ = self.perform(escapeSelector, with: sender)
            return
        }
        
        if let leftItems = self.navigationItem.leftBarButtonItems {
            for item in leftItems where item.action == escapeSelector {
                if let target = item.target as? NSObject, target.responds(to: escapeSelector) {
                    _ = target.perform(escapeSelector, with: item)
                    return
                }
            }
        }
        
        if let lcSharedUtilsClass = NSClassFromString("LCSharedUtils") as? NSObject.Type {
            let launchSelector = NSSelectorFromString("launchToGuestAppWithClassicMode:")
            if lcSharedUtilsClass.responds(to: launchSelector) {
                typealias LaunchFunc = @convention(c) (AnyClass, Selector, Int) -> Void
                let imp = lcSharedUtilsClass.method(for: launchSelector)
                let launch = unsafeBitCast(imp, to: LaunchFunc.self)
                launch(lcSharedUtilsClass, launchSelector, 0)
                return
            }
        }
        
        if let lcURL = URL(string: "livecontainer://") {
            UIApplication.shared.open(lcURL, options: [:]) { [weak self] success in
                if !success, let self = self {
                    ToastView(text: "Không tìm thấy LiveContainer", detailText: "Bản cài đặt này chưa được gộp hoặc chưa cài đặt LiveContainer.").show(in: self)
                }
            }
        }
    }
    
    func animateButtonBounce(_ sender: UIView) {
        UIView.animate(withDuration: 0.12, animations: {
            sender.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
        }) { _ in
            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.5, options: .curveEaseOut) {
                sender.transform = .identity
            }
        }
    }
    
    private static let staticTranslationMap: [String: String] = [
        "Expires in": "Hết hạn sau",
        "Expired": "Đã hết hạn",
        "EXPIRED": "ĐÃ HẾT HẠN",
        "Revoked": "Đã thu hồi",
        "REVOKED": "ĐÃ THU HỒI",
        "ACTIVATE": "KÍCH HOẠT",
        "Activate": "Kích hoạt",
        "UPDATE": "CẬP NHẬT",
        "Update": "Cập nhật",
        "OPEN": "MỞ",
        "Open": "Mở",
        "MORE": "THÊM",
        "More": "Xem thêm",
        "LESS": "THU GỌN",
        "Less": "Thu gọn",
        "View App IDs": "Xem danh sách App ID"
    ]
    
    func translateDynamicAppText(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return text }
        
        if let mapped = Self.staticTranslationMap[trimmed] {
            return mapped
        }
        
        var result = trimmed
        result = result.replacingOccurrences(of: "DAYS", with: "NGÀY")
        result = result.replacingOccurrences(of: "DAY", with: "NGÀY")
        result = result.replacingOccurrences(of: "days", with: "ngày")
        result = result.replacingOccurrences(of: "day", with: "ngày")
        result = result.replacingOccurrences(of: "HRS", with: "GIỜ")
        result = result.replacingOccurrences(of: "HR", with: "GIỜ")
        result = result.replacingOccurrences(of: "hours", with: "giờ")
        result = result.replacingOccurrences(of: "hour", with: "giờ")
        result = result.replacingOccurrences(of: "MINS", with: "PHÚT")
        result = result.replacingOccurrences(of: "MIN", with: "PHÚT")
        result = result.replacingOccurrences(of: "minutes", with: "phút")
        result = result.replacingOccurrences(of: "minute", with: "phút")
        return result
    }
    
    func stylePillButton(_ pillButton: PillButton) {
        let titleText = (pillButton.title(for: .normal) ?? "").uppercased()
        let isWarning = titleText.contains("HẾT HẠN") || titleText.contains("THU HỒI") || titleText.contains("EXPIRED") || titleText.contains("REVOKED")
        let bgColor = isWarning ? CSSTheme.red : CSSTheme.pillSolidBlue
        
        pillButton.backgroundColor = bgColor
        pillButton.tintColor = bgColor
        pillButton.layer.backgroundColor = CSSTheme.cg(bgColor, for: pillButton.traitCollection)
        pillButton.layer.borderWidth = 0.0
        
        pillButton.setTitleColor(CSSTheme.pureWhite, for: .normal)
        pillButton.setTitleColor(CSSTheme.pureWhite.withAlphaComponent(0.85), for: .highlighted)
        pillButton.setTitleColor(CSSTheme.pureWhite, for: .selected)
        pillButton.setTitleColor(CSSTheme.pureWhite.withAlphaComponent(0.75), for: .disabled)
        
        pillButton.titleLabel?.textColor = CSSTheme.pureWhite
        pillButton.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .bold)
        pillButton.activityIndicatorView.color = CSSTheme.pureWhite
        
        for subview in pillButton.subviews {
            if let label = subview as? UILabel {
                label.textColor = CSSTheme.pureWhite
            }
        }
    }
    
    private static let upperAlphanumericSet = CharacterSet.uppercaseLetters.union(.decimalDigits)
    
    func cleanSignedBundleID(from rawSignedBundleID: String) -> String {
        let trimmed = rawSignedBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return trimmed }
        
        if let cached = self.cachedCleanBundleIDs[trimmed] {
            return cached
        }
        
        let lowerTrimmed = trimmed.lowercased()
        
        // Sử dụng danh sách teamIdentifiers đã được cache trên bộ nhớ, KHÔNG gọi CoreData ở đây
        for teamID in self.cachedTeamIdentifiers where !teamID.isEmpty {
            let suffix = "." + teamID.lowercased()
            if lowerTrimmed.hasSuffix(suffix) {
                let cleaned = String(trimmed.dropLast(suffix.count))
                self.cachedCleanBundleIDs[trimmed] = cleaned
                return cleaned
            }
        }
        
        let parts = trimmed.components(separatedBy: ".")
        if parts.count > 2, let lastComponent = parts.last, lastComponent.count == 10 {
            let isUpperAlphanumeric = lastComponent.unicodeScalars.allSatisfy { Self.upperAlphanumericSet.contains($0) }
            let hasDigit = lastComponent.unicodeScalars.contains { CharacterSet.decimalDigits.contains($0) }
            if isUpperAlphanumeric && hasDigit {
                let cleaned = parts.dropLast().joined(separator: ".")
                self.cachedCleanBundleIDs[trimmed] = cleaned
                return cleaned
            }
        }
        
        self.cachedCleanBundleIDs[trimmed] = trimmed
        return trimmed
    }
    
    func trackingIdentifier(for installedApp: InstalledApp) -> String {
        let signedID = installedApp.resignedBundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        return signedID.isEmpty ? installedApp.bundleIdentifier : signedID
    }
    
    func cleanSignedBundleID(for installedApp: InstalledApp) -> String {
        let signedID = installedApp.resignedBundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        if !signedID.isEmpty {
            return cleanSignedBundleID(from: signedID)
        }
        return cleanSignedBundleID(from: installedApp.bundleIdentifier)
    }
    
    func applyAppSubtitleWithBundleID(on banner: AppBannerView, bundleID: String, primarySubtitle: String? = nil) {
        let displayBundleID = cleanSignedBundleID(from: bundleID)
        guard !displayBundleID.isEmpty else { return }
        
        let rawFirstLine: String
        if let primarySubtitle = primarySubtitle {
            rawFirstLine = primarySubtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            let existing = (banner.subtitleLabel.text ?? "")
                .components(separatedBy: .newlines)
                .first?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            rawFirstLine = existing
        }
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 1.5
        paragraphStyle.lineBreakMode = .byTruncatingMiddle
        
        let attributed = NSMutableAttributedString()
        
        if !rawFirstLine.isEmpty && rawFirstLine.caseInsensitiveCompare(displayBundleID) != .orderedSame {
            attributed.append(NSAttributedString(string: rawFirstLine, attributes: [
                .font: UIFont.systemFont(ofSize: 12.0, weight: .medium),
                .foregroundColor: CSSTheme.textSecondary,
                .paragraphStyle: paragraphStyle
            ]))
            attributed.append(NSAttributedString(string: "\n", attributes: [
                .font: UIFont.systemFont(ofSize: 10.0)
            ]))
        }
        
        let bundleFont: UIFont
        if #available(iOS 13.0, *) {
            bundleFont = UIFont.monospacedSystemFont(ofSize: 11.0, weight: .semibold)
        } else {
            bundleFont = UIFont.systemFont(ofSize: 11.0, weight: .semibold)
        }
        
        attributed.append(NSAttributedString(string: displayBundleID, attributes: [
            .font: bundleFont,
            .foregroundColor: CSSTheme.blue.withAlphaComponent(0.88),
            .paragraphStyle: paragraphStyle
        ]))
        
        banner.subtitleLabel.numberOfLines = 2
        banner.subtitleLabel.adjustsFontSizeToFitWidth = true
        banner.subtitleLabel.minimumScaleFactor = 0.78
        banner.subtitleLabel.lineBreakMode = .byTruncatingMiddle
        banner.subtitleLabel.attributedText = attributed
    }
    
    func applyWhiteCardAndBlackTextOnce(in rootView: UIView, preservingSubtitleLabel: UILabel? = nil) {
        if (objc_getAssociatedObject(rootView, &hasAppliedStaticWhiteCardThemeKey) as? Bool) == true {
            return
        }
        applyWhiteCardAndBlackText(in: rootView, preservingSubtitleLabel: preservingSubtitleLabel)
        objc_setAssociatedObject(rootView, &hasAppliedStaticWhiteCardThemeKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
    
    func applyWhiteCardAndBlackText(in rootView: UIView, preservingSubtitleLabel: UILabel? = nil) {
        for subview in rootView.subviews {
            if let effectView = subview as? UIVisualEffectView {
                effectView.effect = nil
                effectView.backgroundColor = .clear
                effectView.contentView.backgroundColor = .clear
                effectView.isHidden = true
                effectView.alpha = 0
                continue
            }
            
            if let pillButton = subview as? PillButton {
                stylePillButton(pillButton)
                continue
            }
            
            if let button = subview as? UIButton {
                button.tintColor = CSSTheme.blue
                button.setTitleColor(CSSTheme.blue, for: .normal)
                button.setTitleColor(CSSTheme.blue.withAlphaComponent(0.7), for: .highlighted)
                button.setTitleColor(CSSTheme.blue, for: .selected)
                button.titleLabel?.textColor = CSSTheme.blue
                button.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .bold)
                continue
            }
            
            if !(subview is UIControl) && !(subview is UIImageView) && !(subview is UILabel) && !(subview is UITextView) && !(subview is UIStackView) {
                if subview.backgroundColor != nil && subview.backgroundColor != .clear && subview.backgroundColor != CSSTheme.white {
                    subview.backgroundColor = .clear
                }
            }
            
            if let label = subview as? UILabel {
                if label !== preservingSubtitleLabel {
                    label.textColor = CSSTheme.textPrimary
                }
            } else if let textView = subview as? UITextView {
                textView.textColor = CSSTheme.textSecondary
                textView.backgroundColor = .clear
            }
            
            applyWhiteCardAndBlackText(in: subview, preservingSubtitleLabel: preservingSubtitleLabel)
        }
    }
    
    func styleAppCardCell(_ cell: UICollectionViewCell) {
        let isAlreadyStaticStyled = (objc_getAssociatedObject(cell, &hasAppliedStaticWhiteCardThemeKey) as? Bool) == true
        let traits = cell.traitCollection
        let isDark = traits.userInterfaceStyle == .dark
        
        if !isAlreadyStaticStyled {
            cell.backgroundColor = .clear
            cell.contentView.backgroundColor = .clear
            cell.backgroundView = nil
            cell.selectedBackgroundView = nil
            
            cell.layer.masksToBounds = false
            cell.layer.shadowOffset = CGSize(width: 0, height: 5)
            cell.layer.shadowRadius = 12
        }
        
        cell.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadow, for: traits)
        cell.layer.shadowOpacity = isDark ? 0.34 : 0.08
        
        if let appCell = cell as? InstalledAppCollectionViewCell {
            let banner = appCell.bannerView!
            if !isAlreadyStaticStyled {
                banner.backgroundColor = CSSTheme.white
                banner.tintColor = CSSTheme.blue
                banner.layer.cornerRadius = CSSTheme.cornerRadius
                banner.layer.cornerCurve = .continuous
                banner.layer.masksToBounds = true
                
                applyWhiteCardAndBlackTextOnce(in: banner, preservingSubtitleLabel: banner.subtitleLabel)
                
                banner.titleLabel.textColor = CSSTheme.textPrimary
                banner.titleLabel.font = UIFont.systemFont(ofSize: 15.5, weight: .bold)
                banner.buttonLabel.textColor = CSSTheme.textSecondary
                banner.buttonLabel.font = UIFont.systemFont(ofSize: 10.5, weight: .semibold)
                
                banner.iconImageView.backgroundColor = CSSTheme.light
                banner.iconImageView.layer.cornerRadius = 13.5
                banner.iconImageView.layer.cornerCurve = .continuous
                banner.iconImageView.layer.masksToBounds = true
                banner.iconImageView.layer.borderWidth = 0.8
                
                objc_setAssociatedObject(cell, &hasAppliedStaticWhiteCardThemeKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
            
            banner.layer.borderWidth = isDark ? 1.1 : 1.0
            banner.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traits)
            banner.iconImageView.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traits)
            
            if let btnTitle = banner.button.title(for: .normal) {
                let translated = translateDynamicAppText(btnTitle)
                if translated != btnTitle {
                    banner.button.setTitle(translated, for: .normal)
                }
            }
            stylePillButton(banner.button)
            
            if (appCell.bundleIdentifier ?? "").isEmpty {
                banner.subtitleLabel.textColor = CSSTheme.textSecondary
                banner.subtitleLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .medium)
            }
            
        } else if let updateCell = cell as? UpdateCollectionViewCell {
            let banner = updateCell.bannerView!
            if !isAlreadyStaticStyled {
                updateCell.contentView.backgroundColor = CSSTheme.white
                updateCell.contentView.layer.cornerRadius = CSSTheme.cornerRadius
                updateCell.contentView.layer.cornerCurve = .continuous
                updateCell.contentView.layer.masksToBounds = true
                
                banner.backgroundColor = CSSTheme.white
                banner.tintColor = CSSTheme.blue
                banner.layer.cornerRadius = CSSTheme.cornerRadius
                banner.layer.cornerCurve = .continuous
                banner.layer.masksToBounds = true
                banner.layer.borderWidth = 0.0
                
                applyWhiteCardAndBlackTextOnce(in: updateCell.contentView, preservingSubtitleLabel: banner.subtitleLabel)
                
                banner.titleLabel.textColor = CSSTheme.textPrimary
                banner.titleLabel.font = UIFont.systemFont(ofSize: 15.5, weight: .bold)
                
                banner.iconImageView.backgroundColor = CSSTheme.light
                banner.iconImageView.layer.cornerRadius = 13.5
                banner.iconImageView.layer.cornerCurve = .continuous
                banner.iconImageView.layer.masksToBounds = true
                banner.iconImageView.layer.borderWidth = 0.8
                
                updateCell.versionDescriptionTextView.toggleButton.setTitleColor(CSSTheme.blue, for: .normal)
                
                objc_setAssociatedObject(cell, &hasAppliedStaticWhiteCardThemeKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            }
            
            updateCell.contentView.layer.borderWidth = isDark ? 1.1 : 1.0
            updateCell.contentView.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traits)
            banner.iconImageView.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traits)
            
            for subview in updateCell.versionDescriptionTextView.subviews {
                if let innerTextView = subview as? UITextView {
                    innerTextView.textColor = CSSTheme.textSecondary
                    innerTextView.backgroundColor = .clear
                }
            }
            
            if let btnTitle = banner.button.title(for: .normal) {
                let translated = translateDynamicAppText(btnTitle)
                if translated != btnTitle {
                    banner.button.setTitle(translated, for: .normal)
                }
            }
            if let toggleTitle = updateCell.versionDescriptionTextView.toggleButton.title(for: .normal) {
                let translated = translateDynamicAppText(toggleTitle)
                if translated != toggleTitle {
                    updateCell.versionDescriptionTextView.toggleButton.setTitle(translated, for: .normal)
                }
            }
            stylePillButton(banner.button)
            
            if (updateCell.bundleIdentifier ?? "").isEmpty {
                banner.subtitleLabel.textColor = CSSTheme.textSecondary
                banner.subtitleLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .medium)
            }
        }
    }
    
    func styleSectionHeader(_ headerView: InstalledAppsCollectionHeaderView, showDoctorShortcut: Bool = false) {
        headerView.textLabel.textColor = CSSTheme.blue
        headerView.textLabel.font = UIFont.systemFont(ofSize: 16, weight: .heavy)
        
        let underlineTag = 9991
        if headerView.viewWithTag(underlineTag) == nil {
            let underline = UIView()
            underline.tag = underlineTag
            underline.backgroundColor = CSSTheme.blue
            underline.layer.cornerRadius = 1.5
            underline.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview(underline)
            
            NSLayoutConstraint.activate([
                underline.leadingAnchor.constraint(equalTo: headerView.textLabel.leadingAnchor),
                underline.topAnchor.constraint(equalTo: headerView.textLabel.bottomAnchor, constant: 2),
                underline.widthAnchor.constraint(equalToConstant: 38),
                underline.heightAnchor.constraint(equalToConstant: 3)
            ])
        }
        
        let doctorHeaderTag = 9995
        if showDoctorShortcut {
            let docBtn: UIButton
            if let existing = headerView.viewWithTag(doctorHeaderTag) as? UIButton {
                docBtn = existing
            } else {
                let newBtn = UIButton(type: .system)
                newBtn.tag = doctorHeaderTag
                newBtn.translatesAutoresizingMaskIntoConstraints = false
                newBtn.setTitle("  🩺 Bác Sĩ  ", for: .normal)
                newBtn.setTitleColor(CSSTheme.purple, for: .normal)
                newBtn.titleLabel?.font = UIFont.systemFont(ofSize: 12.0, weight: .bold)
                newBtn.backgroundColor = CSSTheme.purplePillBg
                newBtn.layer.cornerRadius = 12
                newBtn.layer.borderWidth = 1.0
                newBtn.addTarget(self, action: #selector(openSystemDiagnostic(_:)), for: .touchUpInside)
                headerView.addSubview(newBtn)
                
                NSLayoutConstraint.activate([
                    newBtn.trailingAnchor.constraint(equalTo: headerView.button.leadingAnchor, constant: -6),
                    newBtn.centerYAnchor.constraint(equalTo: headerView.button.centerYAnchor),
                    newBtn.heightAnchor.constraint(equalTo: headerView.button.heightAnchor),
                    newBtn.leadingAnchor.constraint(greaterThanOrEqualTo: headerView.textLabel.trailingAnchor, constant: 8)
                ])
                docBtn = newBtn
            }
            docBtn.layer.borderColor = CSSTheme.cg(CSSTheme.purplePillBorder, for: headerView.traitCollection)
        } else {
            headerView.viewWithTag(doctorHeaderTag)?.removeFromSuperview()
        }
    }
    
    func styleCompactAppIDsFooter(_ footerView: InstalledAppsCollectionFooterView) {
        footerView.isHidden = false
        footerView.textLabel.textColor = CSSTheme.textSecondary
        footerView.textLabel.font = UIFont.systemFont(ofSize: 12.0, weight: .semibold)
        
        guard let btn = footerView.button else { return }
        btn.isHidden = false
        btn.tintColor = CSSTheme.blue
        
        let vietnameseTitle = "Xem danh sách App ID"
        if #available(iOS 15.0, *), var config = btn.configuration {
            var attrTitle = AttributedString(vietnameseTitle)
            attrTitle.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
            attrTitle.foregroundColor = CSSTheme.blue
            config.attributedTitle = attrTitle
            config.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12)
            config.background.backgroundColor = CSSTheme.white.withAlphaComponent(0.92)
            config.background.strokeColor = CSSTheme.pillBorder
            config.background.strokeWidth = 1.0
            config.background.cornerRadius = 13
            btn.configuration = config
        } else {
            btn.setTitle(vietnameseTitle, for: .normal)
            btn.setTitleColor(CSSTheme.blue, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
            btn.contentEdgeInsets = UIEdgeInsets(top: 4, left: 12, bottom: 4, right: 12)
            btn.backgroundColor = CSSTheme.white.withAlphaComponent(0.92)
            btn.layer.cornerRadius = 13
            btn.layer.borderWidth = 1.0
            btn.layer.borderColor = CSSTheme.cg(CSSTheme.pillBorder, for: footerView.traitCollection)
        }
        
        let compactTag = 9992
        if btn.viewWithTag(compactTag) == nil {
            let marker = UIView(frame: .zero)
            marker.tag = compactTag
            marker.isHidden = true
            btn.addSubview(marker)
            
            for constraint in footerView.constraints {
                if (constraint.firstItem as? UIView) === btn || (constraint.secondItem as? UIView) === btn {
                    if constraint.firstAttribute == .leading || constraint.firstAttribute == .trailing || constraint.firstAttribute == .width {
                        constraint.priority = UILayoutPriority(250)
                    }
                }
            }
            for constraint in btn.constraints where constraint.firstAttribute == .height || constraint.firstAttribute == .width {
                constraint.priority = UILayoutPriority(250)
            }
            
            btn.translatesAutoresizingMaskIntoConstraints = false
            let centerX = btn.centerXAnchor.constraint(equalTo: footerView.centerXAnchor)
            centerX.priority = .required
            let heightConstraint = btn.heightAnchor.constraint(equalToConstant: 26)
            heightConstraint.priority = .required
            NSLayoutConstraint.activate([centerX, heightConstraint])
        }
    }
    
    func refreshAppearanceForCurrentTraitCollection() {
        #if !os(tvOS)
        self.setNeedsStatusBarAppearanceUpdate()
        #endif
        
        (self.collectionView.backgroundView as? MyAppsGradientBackgroundView)?.refreshGradient(for: self.traitCollection)
        self.refreshHeroBannerColors()
        
        if let nav = self.navigationController, let btn = self.floatingBackButton {
            let isDark = nav.traitCollection.userInterfaceStyle == .dark
            btn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: nav.traitCollection)
            btn.layer.shadowOpacity = isDark ? 0.38 : 0.15
        }
        
        for cell in self.collectionView.visibleCells {
            self.styleAppCardCell(cell)
        }
        
        for header in self.collectionView.visibleSupplementaryViews(ofKind: UICollectionView.elementKindSectionHeader) {
            if let updatesHeader = header as? UpdatesCollectionHeaderView {
                updatesHeader.button.layer.borderColor = CSSTheme.cg(CSSTheme.pillBorder, for: updatesHeader.traitCollection)
            } else if let appsHeader = header as? InstalledAppsCollectionHeaderView {
                if appsHeader.button.layer.borderWidth > 0 {
                    appsHeader.button.layer.borderColor = CSSTheme.cg(CSSTheme.pillBorder, for: appsHeader.traitCollection)
                }
                if let docBtn = appsHeader.viewWithTag(9995) {
                    docBtn.layer.borderColor = CSSTheme.cg(CSSTheme.purplePillBorder, for: appsHeader.traitCollection)
                }
            }
        }
        
        for footer in self.collectionView.visibleSupplementaryViews(ofKind: UICollectionView.elementKindSectionFooter) {
            if let appsFooter = footer as? InstalledAppsCollectionFooterView {
                self.styleCompactAppIDsFooter(appsFooter)
            }
        }
    }
}

private extension MyAppsViewController
{
    func makeDataSource() -> CompositeCollectionViewPrefetchingDataSource<InstalledApp, UIImage>
    {
        let dataSource = CompositeCollectionViewPrefetchingDataSource<InstalledApp, UIImage>(dataSources: [self.noUpdatesDataSource, self.updatesDataSource, self.activeAppsDataSource, self.inactiveAppsDataSource])
        dataSource.proxy = self
        return dataSource
    }
    
    func makeNoUpdatesDataSource() -> DynamicCollectionViewDataSource<InstalledApp>
    {
        let dynamicDataSource = DynamicCollectionViewDataSource<InstalledApp>()
        dynamicDataSource.numberOfSectionsHandler = { 1 }
        dynamicDataSource.numberOfItemsHandler = { _ in 0 }
        dynamicDataSource.cellIdentifierHandler = { _ in "NoUpdatesCell" }
        dynamicDataSource.dynamicCellConfigurationHandler = { _, _ in }
        return dynamicDataSource
    }
    
    func makeUpdatesDataSource() -> FetchedResultsCollectionViewPrefetchingDataSource<InstalledApp, UIImage>
    {
        let fetchRequest = InstalledApp.supportedUpdatesFetchRequest()
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \InstalledApp.storeApp?.latestSupportedVersion?.date, ascending: false),
                                        NSSortDescriptor(keyPath: \InstalledApp.name, ascending: true)]
        fetchRequest.returnsObjectsAsFaults = false
        
        let dataSource = FetchedResultsCollectionViewPrefetchingDataSource<InstalledApp, UIImage>(fetchRequest: fetchRequest, managedObjectContext: DatabaseManager.shared.viewContext)
        dataSource.liveFetchLimit = maximumCollapsedUpdatesCount
        dataSource.cellIdentifierHandler = { _ in "UpdateCell" }
        dataSource.cellConfigurationHandler = { [weak self] (cell, installedApp, indexPath) in
            guard let self = self else { return }
            guard let app = installedApp.storeApp, let latestSupportedVersion = app.latestSupportedVersion else { return }
            
            let cell = cell as! UpdateCollectionViewCell
            cell.layoutMargins.left = self.view.layoutMargins.left
            cell.layoutMargins.right = self.view.layoutMargins.right
            
            cell.tintColor = CSSTheme.blue
            cell.versionDescriptionTextView.maximumNumberOfLines = 3
            cell.versionDescriptionTextView.text = latestSupportedVersion.localizedDescription ?? "Không có mô tả chi tiết cho bản cập nhật này."
            
            let trackingID = self.trackingIdentifier(for: installedApp)
            let signedCleanID = self.cleanSignedBundleID(for: installedApp)
            if cell.bundleIdentifier != trackingID
            {
                cell.bundleIdentifier = trackingID
                cell.bannerView.iconImageView.image = nil
                cell.bannerView.iconImageView.isIndicatingActivity = true
            }
            
            cell.bannerView.button.isIndicatingActivity = false
            cell.bannerView.configure(for: app, action: .update)
            cell.bannerView.button.setTitle("CẬP NHẬT", for: .normal)
            
            var versionText = latestSupportedVersion.localizedVersion

            if app.bundleIdentifier == Bundle.Info.appbundleIdentifier,
               let version = SemanticVersion(latestSupportedVersion.version)
            {
                versionText = SemanticVersion(version.major, version.minor, version.patch, version.preRelease).description
            }
            
            let versionLine = String(format: "Phiên bản %@", versionText)
            self.applyAppSubtitleWithBundleID(on: cell.bannerView, bundleID: signedCleanID, primarySubtitle: versionLine)

            let appName: String
            
            if ReleaseTrackType.betaTracks.contains(latestSupportedVersion.channel)
            {
                appName = String(format: "%@ (Thử nghiệm)", app.name)
            }
            else
            {
                appName = app.name
            }
            
            let versionDate = Date().relativeDateString(since: latestSupportedVersion.date)
            cell.bannerView.accessibilityLabel = String(format: "Bản cập nhật %@ %@. Phát hành vào %@.", appName, latestSupportedVersion.localizedVersion, versionDate)
            
            cell.bannerView.button.removeTarget(self, action: nil, for: .primaryActionTriggered)
            cell.bannerView.button.addTarget(self, action: #selector(MyAppsViewController.updateApp(_:)), for: .primaryActionTriggered)
            cell.bannerView.button.accessibilityLabel = String(format: "Cập nhật %@", installedApp.name)
            
            if self.expandedAppUpdates.contains(trackingID)
            {
                cell.mode = .expanded
            }
            else
            {
                cell.mode = .collapsed
            }
            
            cell.versionDescriptionTextView.toggleButton.removeTarget(self, action: nil, for: .primaryActionTriggered)
            cell.versionDescriptionTextView.toggleButton.addTarget(self, action: #selector(MyAppsViewController.toggleUpdateCellMode(_:)), for: .primaryActionTriggered)

            self.styleAppCardCell(cell)
        }
        dataSource.prefetchHandler = { (installedApp, indexPath) in
            guard let iconURL = installedApp.storeApp?.iconURL else { return nil }
            return try await ImagePipeline.shared.image(for: iconURL)
        }
        dataSource.prefetchCompletionHandler = { (cell, image, indexPath, error) in
            let cell = cell as! UpdateCollectionViewCell
            cell.bannerView.iconImageView.isIndicatingActivity = false
            cell.bannerView.iconImageView.image = image
            
            if let error = error
            {
                debugLog("Error loading image: \(error)")
            }
        }
        
        return dataSource
    }
    
    func makeActiveAppsDataSource() -> FetchedResultsCollectionViewPrefetchingDataSource<InstalledApp, UIImage>
    {
        let fetchRequest = InstalledApp.activeAppsFetchRequest()
        fetchRequest.relationshipKeyPathsForPrefetching = [#keyPath(InstalledApp.storeApp)]
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \InstalledApp.expirationDate, ascending: true),
                                        NSSortDescriptor(keyPath: \InstalledApp.refreshedDate, ascending: false),
                                        NSSortDescriptor(keyPath: \InstalledApp.name, ascending: true)]
        fetchRequest.returnsObjectsAsFaults = false
        
        let dataSource = FetchedResultsCollectionViewPrefetchingDataSource<InstalledApp, UIImage>(fetchRequest: fetchRequest, managedObjectContext: DatabaseManager.shared.viewContext)
        dataSource.cellIdentifierHandler = { _ in "AppCell" }
        dataSource.cellConfigurationHandler = { [weak self] (cell, installedApp, indexPath) in
            guard let self = self else { return }
            
            let cell = cell as! InstalledAppCollectionViewCell
            cell.layoutMargins.left = self.view.layoutMargins.left
            cell.layoutMargins.right = self.view.layoutMargins.right
            cell.tintColor = CSSTheme.blue
            
            cell.deactivateBadge?.isHidden = false
            
            if let dropIndexPath = self.dropDestinationIndexPath, dropIndexPath.section == Section.activeApps.rawValue && dropIndexPath.item == indexPath.item
            {
                cell.bannerView.alpha = 0.4
                
                cell.deactivateBadge?.alpha = 1.0
                cell.deactivateBadge?.transform = .identity
            }
            else
            {
                cell.bannerView.alpha = 1.0
                
                cell.deactivateBadge?.alpha = 0.0
                cell.deactivateBadge?.transform = CGAffineTransform.identity.scaledBy(x: 0.33, y: 0.33)
            }
            
            cell.bannerView.button.configure(for: installedApp)
            let rawButtonTitle = cell.bannerView.button.title(for: .normal) ?? ""
            let translatedButtonTitle = self.translateDynamicAppText(rawButtonTitle)
            cell.bannerView.button.isIndicatingActivity = false
            cell.bannerView.configure(for: installedApp, action: .custom(translatedButtonTitle))
            
            let trackingID = self.trackingIdentifier(for: installedApp)
            let signedCleanID = self.cleanSignedBundleID(for: installedApp)
            if cell.bundleIdentifier != trackingID
            {
                cell.bundleIdentifier = trackingID
                cell.bannerView.iconImageView.image = nil
                cell.bannerView.iconImageView.isIndicatingActivity = true
            }
            
            let defaultDeveloperSubtitle = cell.bannerView.subtitleLabel.text
            self.applyAppSubtitleWithBundleID(on: cell.bannerView, bundleID: signedCleanID, primarySubtitle: defaultDeveloperSubtitle)
            
            let currentDate = Date()
            let isExpired = currentDate > installedApp.expirationDate
            cell.bannerView.buttonLabel.isHidden = isExpired || installedApp.certificateStatus == .revoked
            cell.bannerView.buttonLabel.text = "Hết hạn sau"
            
            cell.bannerView.button.removeTarget(self, action: nil, for: .primaryActionTriggered)
            cell.bannerView.button.addTarget(self, action: #selector(MyAppsViewController.refreshApp(_:)), for: .primaryActionTriggered)
            
            cell.bannerView.button.accessibilityLabel = String(format: "Làm mới %@", installedApp.name)
            
            if let storeApp = installedApp.storeApp, storeApp.isPledgeRequired, !storeApp.isPledged
            {
                cell.bannerView.button.isEnabled = false
                cell.bannerView.button.alpha = 0.5
            }
            else
            {
                cell.bannerView.button.isEnabled = true
                cell.bannerView.button.alpha = 1.0
            }
            
            if let progress = AppManager.shared.refreshProgress(for: installedApp), progress.fractionCompleted < 1.0
            {
                cell.bannerView.button.progress = progress
            }
            else
            {
                cell.bannerView.button.progress = nil
            }
            
            self.styleAppCardCell(cell)
        }
        dataSource.prefetchHandler = { (item, indexPath) in
            return try await item.loadIcon()
        }
        dataSource.prefetchCompletionHandler = { (cell, image, indexPath, error) in
            let cell = cell as! InstalledAppCollectionViewCell
            cell.bannerView.iconImageView.image = image
            cell.bannerView.iconImageView.isIndicatingActivity = false
        }
        
        return dataSource
    }
    
    func makeInactiveAppsDataSource() -> FetchedResultsCollectionViewPrefetchingDataSource<InstalledApp, UIImage>
    {
        let fetchRequest = InstalledApp.fetchRequest() as NSFetchRequest<InstalledApp>
        fetchRequest.relationshipKeyPathsForPrefetching = [#keyPath(InstalledApp.storeApp)]
        fetchRequest.predicate = NSPredicate(format: "%K == NO", #keyPath(InstalledApp.isActive))
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \InstalledApp.expirationDate, ascending: true),
                                        NSSortDescriptor(keyPath: \InstalledApp.refreshedDate, ascending: false),
                                        NSSortDescriptor(keyPath: \InstalledApp.name, ascending: true)]
        fetchRequest.returnsObjectsAsFaults = false
        
        let dataSource = FetchedResultsCollectionViewPrefetchingDataSource<InstalledApp, UIImage>(fetchRequest: fetchRequest, managedObjectContext: DatabaseManager.shared.viewContext)
        dataSource.cellIdentifierHandler = { _ in "AppCell" }
        dataSource.cellConfigurationHandler = { [weak self] (cell, installedApp, indexPath) in
            guard let self = self else { return }
            
            let cell = cell as! InstalledAppCollectionViewCell
            cell.layoutMargins.left = self.view.layoutMargins.left
            cell.layoutMargins.right = self.view.layoutMargins.right
            cell.tintColor = CSSTheme.blue
            
            let trackingID = self.trackingIdentifier(for: installedApp)
            let signedCleanID = self.cleanSignedBundleID(for: installedApp)
            if cell.bundleIdentifier != trackingID
            {
                cell.bundleIdentifier = trackingID
                cell.bannerView.iconImageView.image = nil
                cell.bannerView.iconImageView.isIndicatingActivity = true
            }
            cell.bannerView.buttonLabel.isHidden = true
            cell.bannerView.alpha = 1.0
            
            cell.deactivateBadge?.isHidden = true
            cell.deactivateBadge?.alpha = 0.0
            cell.deactivateBadge?.transform = CGAffineTransform.identity.scaledBy(x: 0.5, y: 0.5)
            
            cell.bannerView.button.isIndicatingActivity = false
            cell.bannerView.configure(for: installedApp, action: .custom("KÍCH HOẠT"))
            
            let defaultDeveloperSubtitle = cell.bannerView.subtitleLabel.text
            self.applyAppSubtitleWithBundleID(on: cell.bannerView, bundleID: signedCleanID, primarySubtitle: defaultDeveloperSubtitle)
            
            cell.bannerView.button.tintColor = CSSTheme.blue
            cell.bannerView.button.removeTarget(self, action: nil, for: .primaryActionTriggered)
            cell.bannerView.button.addTarget(self, action: #selector(MyAppsViewController.activateApp(_:)), for: .primaryActionTriggered)
            cell.bannerView.button.accessibilityLabel = String(format: "Kích hoạt %@", installedApp.name)
            
            if let storeApp = installedApp.storeApp, storeApp.isPledgeRequired, !storeApp.isPledged
            {
                cell.bannerView.button.isEnabled = false
                cell.bannerView.button.alpha = 0.5
            }
            else
            {
                cell.bannerView.button.isEnabled = true
                cell.bannerView.button.alpha = 1.0
            }
            
            if let progress = AppManager.shared.refreshProgress(for: installedApp), progress.fractionCompleted < 1.0
            {
                cell.bannerView.button.progress = progress
            }
            else
            {
                cell.bannerView.button.progress = nil
            }
            
            self.styleAppCardCell(cell)
        }
        dataSource.prefetchHandler = { (item, indexPath) in
            return try await item.loadIcon()
        }
        dataSource.prefetchCompletionHandler = { (cell, image, indexPath, error) in
            let cell = cell as! InstalledAppCollectionViewCell
            cell.bannerView.iconImageView.image = image
            cell.bannerView.iconImageView.isIndicatingActivity = false
        }
        
        return dataSource
    }
    
    func updateDataSource()
    {
        do
        {
            if self.updatesDataSource.fetchedResultsController.fetchedObjects == nil
            {
                try self.updatesDataSource.fetchedResultsController.performFetch()
            }
        }
        catch
        {
            debugLog("[SideStore] Failed to fetch updates: \(error)")
        }
    }
}

private extension MyAppsViewController
{
    func update()
    {
        self.updateUnsupportedUpdates()
        
        if self.updatesDataSource.itemCount > 0
        {
            self.navigationController?.tabBarItem.badgeValue = String(describing: self.updatesDataSource.itemCount)
            UIApplication.shared.applicationIconBadgeNumber = Int(self.updatesDataSource.itemCount)
        }
        else
        {
            self.navigationController?.tabBarItem.badgeValue = nil
            UIApplication.shared.applicationIconBadgeNumber = 0
        }
    }
    
    func updateUnsupportedUpdates()
    {
        let predicate = NSPredicate(format: "%K == YES AND %K != nil", #keyPath(InstalledApp.isActive), #keyPath(InstalledApp.storeApp))
        let activeSourceApps = InstalledApp.all(satisfying: predicate, in: DatabaseManager.shared.viewContext)
                    
        let unsupportedUpdates = activeSourceApps.compactMap { (installedApp) -> StoreApp? in
            guard let storeApp = installedApp.storeApp, let appVersion = storeApp.latestAvailableVersion, !appVersion.isSupported else { return nil }
            return storeApp
        }
        
        self.unsupportedUpdates = Set(unsupportedUpdates)
    }
    
    func fetchAppIDs(force: Bool = false)
    {
        guard !self.isFetchingAppIDs else { return }
        
        if !force, let lastFetch = self.lastAppIDsFetchDate, Date().timeIntervalSince(lastFetch) < self.appIDsFetchCooldown
        {
            return
        }
        
        self.isFetchingAppIDs = true
        
        AppManager.shared.syncAppIDs { [weak self] (result) in
            do
            {
                _ = try result.get()
                Task { @MainActor [weak self] in
                    guard let self = self else { return }
                    self.isFetchingAppIDs = false
                    self.lastAppIDsFetchDate = Date()
                    
                    if self.activeTeam == nil
                    {
                        self.activeTeam = try? await AuthManager.shared.getAuthenticatedTeam()
                    }
                    self.refreshCachedTeamIdentifiers()
                    self.collectionView.collectionViewLayout.invalidateLayout()
                    self.collectionView.reloadData()
                }
            }
            catch
            {
                Task { @MainActor [weak self] in
                    self?.isFetchingAppIDs = false
                }
                debugLog("Failed to fetch App IDs. \(error)")
            }
        }
    }
    
    @objc private func appIDsViewControllerDidDismiss(_ notification: Notification)
    {
        DispatchQueue.main.async {
            self.refreshCachedTeamIdentifiers()
            self.collectionView.collectionViewLayout.invalidateLayout()
            self.collectionView.reloadData()
            self.fetchAppIDs(force: true)
        }
    }
    
    func refresh(_ installedApps: [InstalledApp], completionHandler: @escaping ([String : Result<InstalledApp, Error>]) -> Void)
    {
        let group = AppManager.shared.refresh(installedApps, presentingViewController: self, group: self.isRefreshingAllApps ? self.refreshGroup : nil)
        group.completionHandler = { (results) in
            DispatchQueue.main.async {
                let failures = results.compactMapValues { (result) -> Error? in
                    switch result
                    {
                    case .failure(let error) where error is CancellationError: return nil
                    case .failure(let error): return error
                    case .success: return nil
                    }
                }
                
                guard !failures.isEmpty else { return }
                
                if let failure = failures.first, results.count == 1
                {
                    ToastView(error: failure.value).show(in: self)
                }
                else
                {
                    let localizedText: String
                    
                    if failures.count == 1
                    {
                        localizedText = "Không thể làm mới 1 ứng dụng."
                    }
                    else
                    {
                        localizedText = String(format: "Không thể làm mới %@ ứng dụng.", NSNumber(value: failures.count))
                    }
                    
                    let error = failures.first?.value as NSError?
                    let detailText = error?.localizedFailure ?? error?.localizedFailureReason ?? error?.localizedDescription
                    
                    let toastView = ToastView(text: localizedText, detailText: detailText, opensLog: true)
                    toastView.preferredDuration = 4.0
                    toastView.show(in: self)
                }
            }
            
            self.refreshGroup = nil
            completionHandler(results)
        }
        
        self.refreshGroup = group
        self.reconfigureVisibleCells()
    }
}

private extension MyAppsViewController
{
    @IBAction func toggleAppUpdates(_ sender: UIButton)
    {
        let visibleCells = self.collectionView.visibleCells
        
        self.collectionView.performBatchUpdates({
            
            self.isUpdateSectionCollapsed.toggle()
            
            UIView.animate(withDuration: 0.3, animations: {
                if self.isUpdateSectionCollapsed
                {
                    self.updatesDataSource.liveFetchLimit = maximumCollapsedUpdatesCount
                    self.expandedAppUpdates.removeAll()
                    
                    for case let cell as UpdateCollectionViewCell in visibleCells
                    {
                        cell.mode = .collapsed
                    }
                    
                    self.cachedUpdateSizes.removeAll()
                    
                    sender.titleLabel?.transform = .identity
                }
                else
                {
                    self.updatesDataSource.liveFetchLimit = 0
                    
                    sender.titleLabel?.transform = CGAffineTransform.identity.rotated(by: .pi)
                }
            })
            
            self.collectionView.collectionViewLayout.invalidateLayout()
            
        }, completion: nil)
    }
    
    @IBAction func toggleUpdateCellMode(_ sender: UIButton)
    {
        let point = self.collectionView.convert(sender.center, from: sender.superview)
        guard let indexPath = self.collectionView.indexPathForItem(at: point) else { return }
        
        let installedApp = self.dataSource.item(at: indexPath)
        
        let cell = self.collectionView.cellForItem(at: indexPath) as? UpdateCollectionViewCell
        
        let trackingID = self.trackingIdentifier(for: installedApp)
        if self.expandedAppUpdates.contains(trackingID)
        {
            self.expandedAppUpdates.remove(trackingID)
            cell?.mode = .collapsed
        }
        else
        {
            self.expandedAppUpdates.insert(trackingID)
            cell?.mode = .expanded
        }
        
        self.cachedUpdateSizes[trackingID] = nil
        
        UIView.animate(withDuration: 0.25) {
            self.collectionView.performBatchUpdates({
                self.collectionView.collectionViewLayout.invalidateLayout()
            }, completion: nil)
        }
    }
    
    @IBAction func refreshApp(_ sender: UIButton)
    {
        let point = self.collectionView.convert(sender.center, from: sender.superview)
        guard let indexPath = self.collectionView.indexPathForItem(at: point) else { return }
        
        let installedApp = self.dataSource.item(at: indexPath)
        self.refresh(installedApp)
    }
    
    @IBAction func refreshAllApps(_ sender: UIBarButtonItem)
    {
        Task { @MainActor in
            let installedApps = InstalledApp.fetchAppsForRefreshingAll(in: DatabaseManager.shared.viewContext)
            guard !installedApps.isEmpty else {
                let error: Error
                
                if let altstoreApp = InstalledApp.fetchAltStore(in: DatabaseManager.shared.viewContext),
                   let storeApp = altstoreApp.storeApp, storeApp.isPledgeRequired && !storeApp.isPledged
                {
                    error = OperationError.pledgeInactive(appName: altstoreApp.name)
                }
                else
                {
                    error = OperationError.noInstalledApps
                }
                
                let toastView = ToastView(error: error)
                toastView.show(in: self)
                return
            }
            
            self.isRefreshingAllApps = true
            if let activeAppsHeader = self.collectionView.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: Section.activeApps.rawValue)) as? InstalledAppsCollectionHeaderView {
                activeAppsHeader.button.isIndicatingActivity = true
                activeAppsHeader.button.accessibilityLabel = "Đang làm mới"
            }
            self.reconfigureVisibleCells()
            
            self.refresh(installedApps) { (result) in
                DispatchQueue.main.async {
                    self.isRefreshingAllApps = false
                    if let activeAppsHeader = self.collectionView.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: Section.activeApps.rawValue)) as? InstalledAppsCollectionHeaderView {
                        activeAppsHeader.button.isIndicatingActivity = false
                        activeAppsHeader.button.accessibilityLabel = nil
                    }
                    self.reconfigureVisibleCells()
                }
            }
            
            #if !os(tvOS)
            let interaction = INInteraction.refreshAllApps()
            do {
                try await interaction.donate()
            } catch {
                debugLog("Donate intent failed \(interaction.intent). \(error)")
            }
            #endif
        }
    }
    
    @IBAction func updateApp(_ sender: UIButton)
    {
        let point = self.collectionView.convert(sender.center, from: sender.superview)
        guard let indexPath = self.collectionView.indexPathForItem(at: point) else { return }
        
        let installedApp = self.dataSource.item(at: indexPath)
        
        let previousProgress = AppManager.shared.installationProgress(for: installedApp)
        guard previousProgress == nil else {
            previousProgress?.cancel()
            return
        }
        
        let progress = AppManager.shared.update(installedApp, presentingViewController: self) { (result) in
            DispatchQueue.main.async {
                switch result
                {
                case .failure(let error) where error is CancellationError:
                    self.collectionView.reloadItems(at: [indexPath])
                    
                case .failure(let error):
                    ToastView(error: error, opensLog: true).show(in: self)
                    
                    self.collectionView.reloadItems(at: [indexPath])
                    
                case .success:
                    debugLog("Updated app: \(installedApp.bundleIdentifier)")
                }
                
                self.update()
            }
        }
        
        if let pillButton = sender as? PillButton
        {
            pillButton.progress = progress
            self.stylePillButton(pillButton)
        }
    }
    
    @IBAction func sideloadApp(_ sender: UIBarButtonItem)
    {
        InstallAppDialog.presentSourceSelection(
            from: self,
            barButtonItem: sender,
            onChooseFiles: { [weak self] in
                #if !os(tvOS)
                self?.presentDocumentPicker()
                #else
                self?.presentTVWebTransfer()
                #endif
            },
            onConfirm: { [weak self] url in
                self?.sideloadApp(at: url) { _ in }
            }
        )
    }
    
    #if !os(tvOS)
    private func presentDocumentPicker()
    {
        let supportedTypes = UTType.types(tag: "ipa", tagClass: .filenameExtension, conformingTo: nil)
        
        let documentPickerViewController = UIDocumentPickerViewController(forOpeningContentTypes: supportedTypes, asCopy: true)
        documentPickerViewController.delegate = self
        self.present(documentPickerViewController, animated: true, completion: nil)
    }
    #else
    private func presentTVWebTransfer()
    {
        TVWebFileTransferManager.shared.startImport(
            acceptedExtensions: ["ipa"],
            title: "Cài đặt tệp IPA",
            presentingVC: self
        ) { [weak self] fileURL in
            guard let fileURL = fileURL, let self else { return }
            InstallAppDialog.present(ipaURL: fileURL, from: self) { [weak self] in
                self?.sideloadApp(at: fileURL) { result in
                    debugLog("Sideloaded app at \(fileURL) with result: \(result)")
                }
            }
        }
    }
    #endif
    
    func sideloadApp(at url: URL, completion: @escaping (Result<Void, Error>) -> Void)
    {
        self.pendingImportURL = nil
        self.setSideloadingActivity(true)
        
        let group = AppManager.shared.install(.url(url), presentingViewController: self) { [weak self] result in
            Task { @MainActor in
                self?.setSideloadingActivity(false)
                self?.sideloadingProgressView.observedProgress = nil
                self?.sideloadingProgressView.setHidden(true, animated: true)
                
                switch result {
                case .success(let installedApp):
                    completion(.success(()))
                    installedApp.managedObjectContext?.perform {
                        debugLog("Successfully installed app: \(installedApp.bundleIdentifier)")
                    }
                    self?.fetchAppIDs(force: true)
                case .failure(let error):
                    if error is CancellationError {
                        completion(.failure(OperationError.cancelled))
                    } else {
                        if let self {
                            ToastView(error: error, opensLog: true).show(in: self)
                        }
                        completion(.failure(error))
                    }
                }
            }
        }
        
        self.sideloadingProgress = group.progress
        self.sideloadingProgressView.progress = 0
        self.sideloadingProgressView.isHidden = false
        self.sideloadingProgressView.observedProgress = group.progress
    }
    
    @IBAction func activateApp(_ sender: UIButton)
    {
        let point = self.collectionView.convert(sender.center, from: sender.superview)
        guard let indexPath = self.collectionView.indexPathForItem(at: point) else { return }
        
        let installedApp = self.dataSource.item(at: indexPath)
        self.activate(installedApp)
    }
    
    @IBAction func deactivateApp(_ sender: UIButton)
    {
        let point = self.collectionView.convert(sender.center, from: sender.superview)
        guard let indexPath = self.collectionView.indexPathForItem(at: point) else { return }
        
        let installedApp = self.dataSource.item(at: indexPath)
        self.deactivate(installedApp)
    }
    
    @objc func presentInactiveAppsAlert()
    {
        var message: String
        
        if UserDefaults.standard.activeAppLimitIncludesExtensions
        {
            message = "Tài khoản ID Apple miễn phí chỉ được phép kích hoạt tối đa 3 ứng dụng và tiện ích mở rộng (App Extensions) cùng lúc. Các ứng dụng không hoạt động sẽ không tính vào giới hạn này, nhưng bạn cần kích hoạt lại chúng khi muốn mở."
        }
        else
        {
            message = "Tài khoản ID Apple miễn phí chỉ được phép kích hoạt tối đa 3 ứng dụng cùng lúc. Các ứng dụng không hoạt động sẽ được tự động sao lưu dữ liệu và tạm gỡ khỏi màn hình chính để nhường chỗ, và sẽ được cài đặt lại nguyên vẹn dữ liệu khi bạn kích hoạt lại."
            
            if UserDefaults.standard.isAppLimitDisabled
            {
                message += "\n\n"
                message += "Nếu bạn đang bật tính năng mở khóa giới hạn 3 ứng dụng (MacDirtyCow / SparseRestore), bạn có thể kích hoạt tối đa lên đến 10 ứng dụng và tiện ích mở rộng."
            }
        }
                
        let alertController = UIAlertController(title: "Ứng dụng không hoạt động là gì?", message: message, preferredStyle: .alert)
        alertController.addAction(.ok)
        self.present(alertController, animated: true, completion: nil)
    }
    
    func updateCell(at indexPath: IndexPath)
    {
        guard let cell = collectionView.cellForItem(at: indexPath) as? InstalledAppCollectionViewCell else { return }
        
        let installedApp = self.dataSource.item(at: indexPath)
        self.dataSource.cellConfigurationHandler(cell, installedApp, indexPath)
        
        cell.bannerView.iconImageView.isIndicatingActivity = false
    }
    
    func reconfigureVisibleCells()
    {
        for indexPath in self.collectionView.indexPathsForVisibleItems
        {
            guard let section = Section(rawValue: indexPath.section) else { continue }
            switch section
            {
            case .activeApps, .inactiveApps:
                self.updateCell(at: indexPath)
            default:
                break
            }
        }
    }
    
    @objc func showHiddenUpdatesAlert(_ sender: UIButton)
    {
        guard !self.unsupportedUpdates.isEmpty else { return }
        
        let sortedHiddenUpdates = self.unsupportedUpdates.sorted(by: { $0.name.localizedStandardCompare($1.name) == .orderedAscending })
        
        let title = sortedHiddenUpdates.count == 1 ? "Có 1 bản cập nhật không tương thích" : String(format: "Có %@ bản cập nhật không tương thích", sortedHiddenUpdates.count as NSNumber)
        var message = String(format: "Các bản cập nhật dưới đây không hỗ trợ phiên bản iOS %@. Vui lòng cập nhật thiết bị lên phiên bản iOS phù hợp để cài đặt chúng.", ProcessInfo.processInfo.operatingSystemVersion.stringValue)
        message += "\n"
        
        for storeApp in sortedHiddenUpdates
        {
            var title = storeApp.name
            if let appVersion = storeApp.latestAvailableVersion
            {
                title += " " + appVersion.localizedVersion
                
                var osVersion: String? = nil
                if let minOSVersion = appVersion.minOSVersion, !ProcessInfo.processInfo.isOperatingSystemAtLeast(minOSVersion)
                {
                    osVersion = String(format: "Yêu cầu iOS %@ trở lên", minOSVersion.stringValue)
                }
                else if let maxOSVersion = appVersion.maxOSVersion, ProcessInfo.processInfo.operatingSystemVersion > maxOSVersion
                {
                    osVersion = String(format: "Yêu cầu iOS %@ trở xuống", maxOSVersion.stringValue)
                }
                
                if let osVersion
                {
                    title += " (" + osVersion + ")"
                }
            }
            
            message += "\n• " + title
        }
        
        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alertController.addAction(.ok)
        
        self.present(alertController, animated: true)
    }
}

private extension MyAppsViewController
{
    func open(_ installedApp: InstalledApp)
    {
        UIApplication.shared.open(installedApp.openAppURL) { success in
            guard !success else { return }
            
            ToastView(error: OperationError.openAppFailed(name: installedApp.name), opensLog: true).show(in: self)
        }
    }
    
    func refresh(_ installedApp: InstalledApp)
    {
        Task { @MainActor in
            let previousProgress = AppManager.shared.refreshProgress(for: installedApp)
            guard previousProgress == nil else { return }
            
            self.refresh([installedApp]) { (results) in
                DispatchQueue.main.async {
                    self.reconfigureVisibleCells()
                }
                
                debugLog("Finished refreshing with results: \(results.map { ($0, $1.error?.localizedDescription ?? "success") })")
            }
        }
    }
    
    func resign(_ installedApp: InstalledApp, alternateIconMode: AlternateIconMode = .preserve)
    {
        Task { @MainActor in
            let previousProgress = AppManager.shared.refreshProgress(for: installedApp)
            guard previousProgress == nil else { return }
            
            AppManager.shared.resign(installedApp, alternateIconMode: alternateIconMode, presentingViewController: self) { (result) in
                switch result
                {
                case .failure(let error) where error is CancellationError:
                    debugLog("Resign app cancelled by user.")
                    DispatchQueue.main.async {
                        self.reconfigureVisibleCells()
                    }
                case .failure(let error):
                    debugLog("Failed to resign app: \(error)")
                    DispatchQueue.main.async {
                        ToastView(error: error, opensLog: true).show(in: self)
                        self.reconfigureVisibleCells()
                    }
                case .success(let app):
                    debugLog("Successfully resigned app: \(app.name)")
                }
            }
        }
    }
    
    func reinstallFromCache(_ installedApp: InstalledApp)
    {
        InstallAppDialog.present(installedApp: installedApp, from: self) { [weak self] in
            guard let self else { return }
            Task { @MainActor in
                let previousProgress = AppManager.shared.installationProgress(for: installedApp)
                guard previousProgress == nil else {
                    previousProgress?.cancel()
                    return
                }
                
                AppManager.shared.reinstall(installedApp, presentingViewController: self) { [weak self] (result) in
                    Task { @MainActor in
                        switch result
                        {
                        case .failure(let error) where error is CancellationError:
                            debugLog("Reinstall from cache cancelled.")
                            self?.reconfigureVisibleCells()
                        case .failure(let error):
                            debugLog("Failed to reinstall from cache: \(error)")
                            if let self {
                                ToastView(error: error, opensLog: true).show(in: self)
                            }
                            self?.reconfigureVisibleCells()
                        case .success(let app):
                            debugLog("Successfully reinstalled app from cache: \(app.name)")
                            self?.reconfigureVisibleCells()
                        }
                    }
                }
                self.reconfigureVisibleCells()
            }
        }
    }
    
    func reinstallFromSource(_ storeApp: StoreApp)
    {
        InstallAppDialog.present(storeApp: storeApp, from: self) { [weak self] in
            guard let self else { return }
            Task { @MainActor in
                let previousProgress = AppManager.shared.installationProgress(for: storeApp)
                guard previousProgress == nil else {
                    previousProgress?.cancel()
                    return
                }
                
                _ = AppManager.shared.install(.app(storeApp), presentingViewController: self) { [weak self] (result) in
                    Task { @MainActor in
                        switch result
                        {
                        case .failure(let error) where error is CancellationError:
                            debugLog("Reinstall from source cancelled.")
                            self?.reconfigureVisibleCells()
                        case .failure(let error):
                            debugLog("Failed to reinstall from source: \(error)")
                            if let self {
                                ToastView(error: error, opensLog: true).show(in: self)
                            }
                            self?.reconfigureVisibleCells()
                        case .success(let app):
                            debugLog("Successfully reinstalled app from source: \(app.name)")
                            self?.reconfigureVisibleCells()
                        }
                    }
                }
                self.reconfigureVisibleCells()
            }
        }
    }
    
    func activate(_ installedApp: InstalledApp)
    {
        Task { @MainActor in
            func finish(_ result: Result<InstalledApp, Error>)
            {
                do
                {
                    let app = try result.get()
                    app.managedObjectContext?.perform {
                        app.isActive = true
                        try? app.managedObjectContext?.save()
                    }
                }
                catch is CancellationError
                {
                }
                catch
                {
                    debugLog("Failed to activate app: \(error)")
                    
                    DispatchQueue.main.async {
                        ToastView(error: error, opensLog: true).show(in: self)
                    }
                }
            }
                    
            if !UserDefaults.standard.isAppLimitDisabled && UserDefaults.standard.activeAppsLimit != nil
            {
                self.promptToDeactivateApp(for: installedApp) { result in
                    installedApp.managedObjectContext?.perform {
                        switch result
                        {
                        case .failure(let error):
                            finish(.failure(error))
                            
                        case .success:
                            AppManager.shared.activate(installedApp, presentingViewController: self, completionHandler: finish(_:))
                        }
                    }
                }
            }
            else
            {
                AppManager.shared.activate(installedApp, presentingViewController: self, completionHandler: finish(_:))
            }
        }
    }

    private func promptToDeactivateApp(for installedApp: InstalledApp, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let deactivationCandidates = AppManager.shared.appsToDeactivate(for: installedApp) else {
            return completion(.success(()))
        }

        let title: String
        let message: String

        if UserDefaults.standard.activeAppLimitIncludesExtensions {
            if installedApp.appExtensions.isEmpty {
                title = "Không thể kích hoạt quá 3 ứng dụng"
                message = "Tài khoản ID Apple miễn phí bị giới hạn tối đa 3 ứng dụng và tiện ích mở rộng hoạt động cùng lúc. Vui lòng chọn một ứng dụng bên dưới để tạm ngưng kích hoạt."
            } else {
                title = "Vượt quá giới hạn 3 ứng dụng & tiện ích"
                let extCount = installedApp.appExtensions.count
                message = String(format: "Tài khoản ID Apple miễn phí chỉ cho phép tối đa 3 ứng dụng và tiện ích mở rộng hoạt động, trong khi \"%@\" bao gồm thêm %@ tiện ích mở rộng. Vui lòng chọn ứng dụng để tạm ngưng kích hoạt.", installedApp.name, NSNumber(value: extCount))
            }
        } else {
            title = "Không thể kích hoạt quá 3 ứng dụng"
            message = "Tài khoản ID Apple miễn phí bị giới hạn tối đa 3 ứng dụng hoạt động cùng lúc. Vui lòng chọn một ứng dụng bên dưới để tạm ngưng kích hoạt."
        }

        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: "Hủy", style: .cancel) { _ in
            completion(.failure(OperationError.cancelled))
        })

        for activeApp in deactivationCandidates {
            alertController.addAction(UIAlertAction(title: activeApp.name, style: .default) { [weak self] _ in
                guard let self else { return }
                activeApp.isActive = false

                AppManager.shared.deactivate(activeApp, presentingViewController: self) { result in
                    switch result {
                    case .failure(let error):
                        activeApp.managedObjectContext?.perform {
                            activeApp.isActive = true
                            completion(.failure(error))
                        }
                    case .success:
                        self.promptToDeactivateApp(for: installedApp, completion: completion)
                    }
                }
            })
        }

        self.present(alertController, animated: true)
    }

    func deactivate(_ installedApp: InstalledApp, completionHandler: ((Result<InstalledApp, Error>) -> Void)? = nil)
    {
        guard installedApp.isActive else { return }
        
        Task { @MainActor in
            AppManager.shared.deactivate(installedApp, presentingViewController: self) { (result) in
                do
                {
                    let app = try result.get()
                    try? app.managedObjectContext?.save()
                    
                    debugLog("Finished deactivating app: \(app.bundleIdentifier)")
                }
                catch is CancellationError
                {
                }
                catch
                {
                    debugLog("Failed to deactivate app: \(error)")
                    
                    DispatchQueue.main.async {
                        ToastView(error: error, opensLog: true).show(in: self)
                    }
                }
                
                completionHandler?(result)
            }
        }
    }
    
    func deleteApp(_ installedApp: InstalledApp, completionHandler: ((Result<InstalledApp, Error>) -> Void)? = nil)
    {
        guard installedApp.isActive else { return }
        
        let appName = installedApp.name
        let title = String(format: "Xóa ứng dụng “%@”?", appName)
        
        let message = String(format: "Thao tác này sẽ gỡ “%@” khỏi SideStore và xóa toàn bộ dữ liệu sao lưu của ứng dụng này.", appName)
        
        let contentVC = DeleteAppAlertViewController()
        
        let alertController = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )
        
        alertController.setValue(contentVC, forKey: "contentViewController")
        
        let cancelAction = UIAlertAction(title: "Hủy", style: .cancel, handler: nil)
        
        let actionTitleForState: (Bool) -> String = { isChecked in
            isChecked ? "Xóa hoàn toàn" : "Gỡ khỏi danh sách"
        }
        
        let confirmAction = UIAlertAction(title: actionTitleForState(contentVC.isChecked), style: .destructive) { [weak self] _ in
            guard let self else { return }
            let deleteFromDevice = contentVC.isChecked
            
            Task { @MainActor in
                if deleteFromDevice {
                    AppManager.shared.deleteApp(installedApp, presentingViewController: self) { (result) in
                        do
                        {
                            let app = try result.get()
                            try? app.managedObjectContext?.save()
                            
                            debugLog("Finished deleting app: \(app.bundleIdentifier)")
                        }
                        catch is CancellationError
                        {
                        }
                        catch
                        {
                            debugLog("Failed to delete app: \(error)")
                            
                            DispatchQueue.main.async {
                                ToastView(error: error, opensLog: true).show(in: self)
                            }
                        }
                        
                        completionHandler?(result)
                    }
                } else {
                    AppManager.shared.removeApp(installedApp, presentingViewController: self) { (result) in
                        switch result
                        {
                        case .success:
                            debugLog("Finished removing app: \(installedApp.bundleIdentifier)")
                            completionHandler?(.success(installedApp))
                        case .failure(let error):
                            debugLog("Failed to remove app: \(error)")
                            
                            DispatchQueue.main.async {
                                ToastView(error: error, opensLog: true).show(in: self)
                            }
                            completionHandler?(.failure(error))
                        }
                    }
                }
            }
        }
        
        contentVC.onToggle = { [weak confirmAction] isChecked in
            confirmAction?.setValue(actionTitleForState(isChecked), forKey: "title")
        }
        
        alertController.addAction(cancelAction)
        alertController.addAction(confirmAction)
        
        self.present(alertController, animated: true, completion: nil)
    }
    
    func remove(_ installedApp: InstalledApp)
    {
        let title = String(format: "Gỡ “%@” khỏi SideStore?", installedApp.name)
        let message: String
        
        if UserDefaults.standard.isLegacyDeactivationSupported
        {
            message = "Bạn cũng cần xóa biểu tượng ứng dụng trên Màn hình chính để gỡ cài đặt hoàn toàn."
        }
        else
        {
            message = "Thao tác này cũng sẽ xóa toàn bộ dữ liệu sao lưu của ứng dụng này."
        }

        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: "Hủy", style: .cancel))
        alertController.addAction(UIAlertAction(title: "Gỡ bỏ", style: .destructive, handler: { (action) in
            AppManager.shared.removeDeactivatedApp(installedApp) { (result) in
                switch result
                {
                case .success: break
                case .failure(let error):
                    DispatchQueue.main.async {
                        ToastView(error: error, opensLog: true).show(in: self)
                    }
                }
            }
        }))
        
        self.present(alertController, animated: true, completion: nil)
    }
    
    func backup(_ installedApp: InstalledApp)
    {
        debugLog("[UI] User clicked 'Back Up' for app: \(installedApp.bundleIdentifier)")
        Task { @MainActor in
            let title = "Bắt đầu sao lưu?"
            let message = "Thao tác này sẽ ghi đè lên bản sao lưu trước đó. Vui lòng giữ SideStore luôn mở cho đến khi quá trình sao lưu hoàn tất."

            let alertController = UIAlertController(title: title, message: message, preferredStyle: .actionSheet)
            alertController.addAction(UIAlertAction(title: "Hủy", style: .cancel))
            
            let actionTitle = String(format: "Sao lưu %@", installedApp.name)
            alertController.addAction(UIAlertAction(title: actionTitle, style: .default, handler: { (action) in
                debugLog("[UI] User confirmed backup dialog for app: \(installedApp.bundleIdentifier). Triggering AppManager.shared.backup.")
                AppManager.shared.backup(installedApp, presentingViewController: self) { (result) in
                    do
                    {
                        let app = try result.get()
                        try? app.managedObjectContext?.save()
                        
                        debugLog("Finished backing up app: \(app.bundleIdentifier)")
                    }
                    catch
                    {
                        debugLog("Failed to back up app: \(error)")
                        
                        DispatchQueue.main.async {
                            ToastView(error: error, opensLog: true).show(in: self)

                            self.reconfigureVisibleCells()
                        }
                    }
                }
                
                DispatchQueue.main.async {
                    self.reconfigureVisibleCells()
                }
            }))
            
            if let popoverController = alertController.popoverPresentationController {
                popoverController.sourceView = self.view
                popoverController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
            }
            
            self.present(alertController, animated: true, completion: nil)
        }
    }
    
    func importBackup(for installedApp: InstalledApp, isZip: Bool = false){
        ImportExport.importBackup(presentingViewController: self, for: installedApp, isZip: isZip) { result in
            var toast: ToastView
            switch(result){
            case .failure(let error):
                toast = ToastView(error: error, opensLog: false)
                break
            case .success:
                toast = ToastView(text: "Đã nhập bản sao lưu cho \(installedApp.name)",
                                  detailText: "Sử dụng tùy chọn 'Khôi phục bản sao lưu' để nạp dữ liệu vừa nhập vào ứng dụng.")
            }
            DispatchQueue.main.async {
                toast.show(in: self)
            }
        }
    }
    
    private func getPreviousBackupURL(_ installedApp: InstalledApp) -> URL
    {
        let backupURL = FileManager.default.backupDirectoryURL(for: installedApp)!
        let backupBakURL = ImportExport.getPreviousBackupURL(backupURL)
        return backupBakURL
    }
    
    func restorePreviousBackup(for installedApp: InstalledApp){
        let backupURL = FileManager.default.backupDirectoryURL(for: installedApp)!
        let backupBakURL = ImportExport.getPreviousBackupURL(backupURL)
        
        if(FileManager.default.fileExists(atPath: backupURL.path)){
            try! FileManager.default.removeItem(at: backupURL)
        }
        
        try! FileManager.default.copyItem(at: backupBakURL, to: backupURL)
        
        restore(installedApp)
    }
    
    func restore(_ installedApp: InstalledApp)
    {
        Task { @MainActor in
            let message = String(format: "Thao tác này sẽ thay thế toàn bộ dữ liệu hiện tại trong ứng dụng %@.", installedApp.name)
            let alertController = UIAlertController(title: "Bạn có chắc chắn muốn khôi phục bản sao lưu này không?", message: message, preferredStyle: .actionSheet)
            alertController.addAction(UIAlertAction(title: "Hủy", style: .cancel))
            alertController.addAction(UIAlertAction(title: "Khôi phục bản sao lưu", style: .destructive, handler: { (action) in
                AppManager.shared.restore(installedApp, presentingViewController: self) { (result) in
                    do
                    {
                        let app = try result.get()
                        try? app.managedObjectContext?.save()
                        
                        debugLog("Finished restoring app: \(app.bundleIdentifier)")
                    }
                    catch
                    {
                        debugLog("Failed to restore app: \(error)")
                        
                        DispatchQueue.main.async {
                            ToastView(error: error, opensLog: true).show(in: self)
                        }
                    }
                }
                
                DispatchQueue.main.async {
                    self.collectionView.reloadSections([Section.activeApps.rawValue])
                }
            }))
            
            if let popoverController = alertController.popoverPresentationController {
                popoverController.sourceView = self.view
                popoverController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
            }
            
            self.present(alertController, animated: true, completion: nil)
        }
    }
    
    func exportBackup(for installedApp: InstalledApp, asZip: Bool = false)
    {
        guard let backupURL = FileManager.default.backupDirectoryURL(for: installedApp) else { return }
        
        #if !os(tvOS)
        let exportURL: URL
        if asZip {
            let zipURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(installedApp.name) Backup.zip")
            do {
                try FileManager.default.zipDirectory(at: backupURL, to: zipURL)
                exportURL = zipURL
            } catch {
                ToastView(error: error, opensLog: true).show(in: self)
                return
            }
        } else {
            exportURL = backupURL
        }
        
        let documentPicker = UIDocumentPickerViewController(forExporting: [exportURL], asCopy: true)
        self.present(documentPicker, animated: true, completion: nil)
        #else
        TVWebFileTransferManager.shared.startExport(fileURL: backupURL, title: "Xuất bản sao lưu ứng dụng", presentingVC: self)
        #endif
    }
    
    func deleteBackup(for installedApp: InstalledApp)
    {
        let alertController = UIAlertController(
            title: String(format: "Xóa bản sao lưu của “%@”?", installedApp.name),
            message: "Bạn có chắc chắn muốn xóa bản sao lưu của ứng dụng này không? Hành động này không thể hoàn tác.",
            preferredStyle: .alert
        )
        alertController.addAction(UIAlertAction(title: "Hủy", style: .cancel))
        alertController.addAction(UIAlertAction(title: "Xóa bản sao lưu", style: .destructive) { [weak self] _ in
            guard let self = self else { return }
            do
            {
                try FileManager.default.deleteBackup(for: installedApp)
                self.collectionView.reloadData()
            }
            catch
            {
                debugLog("Failed to delete backup for \(installedApp.bundleIdentifier): \(error)")
                ToastView(error: error, opensLog: true).show(in: self)
            }
        })
        self.present(alertController, animated: true)
    }
    
    func showAppInfo(_ installedApp: InstalledApp)
    {
        let appInfoView = AppInfoView(installedApp: installedApp)
        let hostingController = UIHostingController(rootView: appInfoView)
        hostingController.overrideUserInterfaceStyle = self.traitCollection.userInterfaceStyle
        self.present(hostingController, animated: true, completion: nil)
    }
    
    func chooseIcon(for installedApp: InstalledApp)
    {
        #if !os(tvOS)
        self._imagePickerInstalledApp = installedApp
        
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.allowsEditing = true
        self.present(imagePicker, animated: true, completion: nil)
        #else
        TVWebFileTransferManager.shared.startImport(
            acceptedExtensions: ["png", "jpg", "jpeg"],
            title: "Tải lên biểu tượng ứng dụng tùy chỉnh",
            presentingVC: self
        ) { [weak self] fileURL in
            guard let self = self, let fileURL = fileURL else { return }
            if let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) {
                DispatchQueue.main.async {
                    self.changeIcon(for: installedApp, to: image)
                }
            }
        }
        #endif
    }
    
    func changeIcon(for installedApp: InstalledApp, to image: UIImage?)
    {
        self.activeAppsDataSource.prefetchItemCache.removeObject(forKey: installedApp)
        self.inactiveAppsDataSource.prefetchItemCache.removeObject(forKey: installedApp)
        
        if let image = image
        {
            guard let icon = image.resizing(toFill: CGSize(width: 256, height: 256)),
                  let iconData = icon.pngData()
            else { return }
            
            let trackingID = self.trackingIdentifier(for: installedApp)
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("Staged_\(trackingID)_Icon.png")
            do
            {
                try iconData.write(to: tempURL, options: .atomic)
                self.resign(installedApp, alternateIconMode: .set(tempURL))
            }
            catch
            {
                debugLog("Failed to write temporary icon file: \(error)")
                ToastView(error: error, opensLog: true).show(in: self)
                return
            }
        }
        else
        {
            self.resign(installedApp, alternateIconMode: .remove)
        }
    }

    func enableJIT(for installedApp: InstalledApp) {
        AppManager.shared.enableJIT(for: installedApp) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    break
                case .failure(let error):
                    ToastView(error: error, opensLog: true).show(in: self)
                    AppManager.shared.log(error, operation: .enableJIT, app: installedApp)
                }
            }
        }
    }
}

private extension MyAppsViewController
{
    @objc func didFetchSource(_ notification: Notification)
    {
        DispatchQueue.main.async {
            self.update()
        }
    }
    
    @objc func importApp(_ notification: Notification)
    {
        self.loadViewIfNeeded()
        
        guard let url = notification.userInfo?[AppDelegate.importAppDeepLinkURLKey] as? URL else { return }
        
        guard self.view.window != nil && self._viewDidAppear else {
            self.pendingImportURL = url
            return
        }
        
        self.presentImportDialog(for: url)
    }
    
    private func presentImportDialog(for url: URL)
    {
        InstallAppDialog.present(
            ipaURL: url,
            from: self,
            onConfirm: { [weak self] in
                self?.sideloadApp(at: url) { _ in }
            },
            onCancel: {}
        )
    }
    
    #if !os(tvOS)
    @objc func checkForUpdates(_ sender: UIRefreshControl)
    {
        self.performCheckForUpdates {
            sender.endRefreshing()
        }
    }
    #else
    @objc func checkForUpdates()
    {
        self.performCheckForUpdates(completion: nil)
    }
    #endif
    
    private func performCheckForUpdates(completion: (() -> Void)? = nil)
    {
        guard !self.isCheckingForUpdates else { return }
        self.isCheckingForUpdates = true
        
        Task.detached {
            do
            {
                async let result = try await AppManager.shared.fetchSources()
                                
                for await _ in NotificationCenter.default.notifications(named: AppManager.didFetchSourceNotification).map({ $0.name })
                {
                    break
                }
                
                do
                {
                    do
                    {
                        let (_, context) = try await result
                        
                        try await context.performAsync {
                            try context.save()
                        }
                    }
                    catch let error as AppManager.FetchSourcesError
                    {
                        debugLog("\(error)")
                        try await error.managedObjectContext?.performAsync {
                            try error.managedObjectContext?.save()
                        }
                        
                        throw error
                    }
                }
                catch let mergeError as MergeError
                {
                    guard let sourceID = mergeError.sourceID else { throw mergeError }
                    
                    let sanitizedError = (mergeError as NSError).sanitizedForSerialization()
                    await DatabaseManager.shared.persistentContainer.performBackgroundTask { context in
                        do
                        {
                            guard let source = Source.first(satisfying: NSPredicate(format: "%K == %@", #keyPath(Source.identifier), sourceID), in: context) else { return }
                            
                            source.error = sanitizedError
                            try context.save()
                        }
                        catch
                        {
                            debugLog("[SideStore] Failed to assign error \(sanitizedError.localizedErrorCode) to source \(sourceID). \(error)")
                        }
                    }
                    
                    throw mergeError
                }
            }
            catch let error as NSError
            {
                debugLog("\(error)")
                await MainActor.run {
                    let toastView = ToastView(error: error.withLocalizedTitle("Không thể kiểm tra cập nhật"))
                    toastView.addTarget(nil, action: #selector(TabBarController.presentSources), for: .touchUpInside)
                    toastView.show(in: self)
                }
            }
            
            await MainActor.run {
                self.isCheckingForUpdates = false
                self.update()
                completion?()
            }
        }
    }
    
    @objc func didChangeAppIcon(_ notification: Notification)
    {
        guard let altStoreApp = InstalledApp.fetchAltStore(in: DatabaseManager.shared.viewContext) else { return }
        
        self.activeAppsDataSource.prefetchItemCache.removeObject(forKey: altStoreApp)
        self.inactiveAppsDataSource.prefetchItemCache.removeObject(forKey: altStoreApp)
        
        if let indexPath = self.activeAppsDataSource.fetchedResultsController.indexPath(forObject: altStoreApp)
        {
            let indexPath = IndexPath(item: indexPath.item, section: Section.activeApps.rawValue)
            
            self.collectionView.reconfigureItems(at: [indexPath])
        }
        
        if let indexPath = self.inactiveAppsDataSource.fetchedResultsController.indexPath(forObject: altStoreApp)
        {
            let indexPath = IndexPath(item: indexPath.item, section: Section.inactiveApps.rawValue)
            
            self.collectionView.reconfigureItems(at: [indexPath])
        }
    }
}

extension MyAppsViewController
{
    override func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView
    {
        let section = Section(rawValue: indexPath.section)!
        
        switch section
        {
        case .noUpdates: return UICollectionReusableView()
        case .updates:
            let headerView = collectionView.dequeueReusableSupplementaryView(ofKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "UpdatesHeader", for: indexPath) as! UpdatesCollectionHeaderView
            
            UIView.performWithoutAnimation {
                headerView.button.backgroundColor = CSSTheme.pillBg
                headerView.button.layer.borderWidth = 1.0
                headerView.button.layer.borderColor = CSSTheme.cg(CSSTheme.pillBorder, for: headerView.traitCollection)
                headerView.button.setTitle("▾", for: .normal)
                headerView.button.titleLabel?.font = UIFont.boldSystemFont(ofSize: 28)
                headerView.button.setTitleColor(CSSTheme.blue, for: .normal)
                headerView.button.removeTarget(self, action: nil, for: .primaryActionTriggered)
                headerView.button.addTarget(self, action: #selector(MyAppsViewController.toggleAppUpdates), for: .primaryActionTriggered)
                
                if self.isUpdateSectionCollapsed
                {
                    headerView.button.titleLabel?.transform = .identity
                }
                else
                {
                    headerView.button.titleLabel?.transform = CGAffineTransform.identity.rotated(by: .pi)
                }
                
                headerView.isHidden = (self.updatesDataSource.fetchedResultsController.fetchedObjects?.count ?? 0 <= maximumCollapsedUpdatesCount)
                
                headerView.button.layoutIfNeeded()
            }
            
            return headerView
            
        case .activeApps where kind == UICollectionView.elementKindSectionHeader:
            let headerView = collectionView.dequeueReusableSupplementaryView(ofKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "ActiveAppsHeader", for: indexPath) as! InstalledAppsCollectionHeaderView
            
            UIView.performWithoutAnimation {
                headerView.layoutMargins.left = self.view.layoutMargins.left
                headerView.layoutMargins.right = self.view.layoutMargins.right
                
                if UserDefaults.standard.activeAppsLimit == nil || UserDefaults.standard.isAppLimitDisabled
                {
                    headerView.textLabel.text = "ĐÃ CÀI ĐẶT"
                }
                else
                {
                    headerView.textLabel.text = "ĐANG HOẠT ĐỘNG"
                }
                
                headerView.button.isIndicatingActivity = false
                headerView.button.activityIndicatorView.color = CSSTheme.blue
                headerView.button.setTitle("  Làm mới tất cả  ", for: .normal)
                headerView.button.setTitleColor(CSSTheme.blue, for: .normal)
                headerView.button.titleLabel?.font = UIFont.systemFont(ofSize: 12.5, weight: .bold)
                headerView.button.backgroundColor = CSSTheme.pillBg
                headerView.button.layer.cornerRadius = 12
                headerView.button.layer.borderWidth = 1.0
                headerView.button.layer.borderColor = CSSTheme.cg(CSSTheme.pillBorder, for: headerView.traitCollection)
                headerView.button.removeTarget(self, action: nil, for: .primaryActionTriggered)
                headerView.button.addTarget(self, action: #selector(MyAppsViewController.refreshAllApps(_:)), for: .primaryActionTriggered)
                
                self.styleSectionHeader(headerView, showDoctorShortcut: true)
                
                headerView.button.layoutIfNeeded()
                
                if self.isRefreshingAllApps
                {
                    headerView.button.isIndicatingActivity = true
                    headerView.button.accessibilityLabel = "Đang làm mới"
                    headerView.button.accessibilityTraits.remove(.notEnabled)
                }
                else
                {
                    headerView.button.isIndicatingActivity = false
                    headerView.button.accessibilityLabel = nil
                }
            }
            
            return headerView
            
        case .inactiveApps where kind == UICollectionView.elementKindSectionHeader:
            let headerView = collectionView.dequeueReusableSupplementaryView(ofKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "InactiveAppsHeader", for: indexPath) as! InstalledAppsCollectionHeaderView
            
            UIView.performWithoutAnimation {
                headerView.layoutMargins.left = self.view.layoutMargins.left
                headerView.layoutMargins.right = self.view.layoutMargins.right
                
                headerView.textLabel.text = "KHÔNG HOẠT ĐỘNG"
                self.styleSectionHeader(headerView, showDoctorShortcut: false)
                
                headerView.button.setTitle(nil, for: .normal)
                headerView.button.setImage(UIImage(systemName: "questionmark.circle.fill"), for: .normal)
                headerView.button.tintColor = CSSTheme.purple
                headerView.button.backgroundColor = .clear
                headerView.button.layer.borderWidth = 0
                headerView.button.removeTarget(self, action: nil, for: .primaryActionTriggered)
                headerView.button.addTarget(self, action: #selector(MyAppsViewController.presentInactiveAppsAlert), for: .primaryActionTriggered)
                
                headerView.isHidden = (self.inactiveAppsDataSource.itemCount == 0)
            }
            
            return headerView
            
        case .activeApps, .inactiveApps:
            let footerView = collectionView.dequeueReusableSupplementaryView(ofKind: UICollectionView.elementKindSectionFooter, withReuseIdentifier: "InstalledAppsFooter", for: indexPath) as! InstalledAppsCollectionFooterView
            
            self.styleCompactAppIDsFooter(footerView)
            
            let managedTeam = self.resolveCurrentManagedTeam()
            guard let teamType = self.activeTeam?.type ?? managedTeam?.type else {
                footerView.textLabel.isHidden = true
                return footerView
            }
            
            switch teamType
            {
            case .free:
                if let managedTeam = managedTeam
                {
                    let registeredAppIDs = managedTeam.appIDs.count
                    let maximumAppIDCount = 10
                    let remainingAppIDs = max(0, maximumAppIDCount - registeredAppIDs)
                    
                    footerView.textLabel.text = String(format: "Còn lại %@ App ID khả dụng", NSNumber(value: remainingAppIDs))
                    footerView.textLabel.isHidden = false
                }
                else
                {
                    footerView.textLabel.isHidden = true
                }
                
            case .individual, .organization, .unknown:
                footerView.textLabel.isHidden = true
            @unknown default:
                footerView.textLabel.isHidden = true
            }
            
            return footerView
        }
    }
    
    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath)
    {
        if let cell = collectionView.cellForItem(at: indexPath) {
            UIView.animate(withDuration: 0.12, animations: {
                cell.transform = CGAffineTransform(scaleX: 0.97, y: 0.97)
            }) { _ in
                UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.5, options: .curveEaseOut) {
                    cell.transform = .identity
                }
            }
        }
        
        let section = Section.allCases[indexPath.section]
        switch section
        {
        case .updates:
            guard let cell = collectionView.cellForItem(at: indexPath) else { break }
            self.performSegue(withIdentifier: "showUpdate", sender: cell)
            
        default: break
        }
    }
}

extension MyAppsViewController
{
    private func contextMenu(for installedApp: InstalledApp) -> UIMenu
    {
        var actions = [UIMenuElement]()
        
        let openAction = UIAction(title: "Mở ứng dụng", image: UIImage(systemName: "arrow.up.forward.app")) { (action) in
            self.open(installedApp)
        }
        
        let openMenu = UIMenu(title: "", options: .displayInline, children: [openAction])
        
        let refreshAction = UIAction(title: "Gia hạn", image: UIImage(systemName: "arrow.clockwise")) { (action) in
            self.refresh(installedApp)
        }
        
        let resignAction = UIAction(title: "Ký lại chứng chỉ", image: UIImage(systemName: "signature")) { (action) in
            self.resign(installedApp)
        }
        
        let reinstallFromCacheAction = UIAction(title: "Từ bộ nhớ đệm (Cache)", image: UIImage(systemName: "signature")) { (action) in
            self.reinstallFromCache(installedApp)
        }
        
        var reinstallSubmenuActions: [UIMenuElement] = [reinstallFromCacheAction]
        if let storeApp = installedApp.storeApp
        {
            let reinstallFromSourceAction = UIAction(title: "Tải lại từ Nguồn", image: UIImage(systemName: "icloud.and.arrow.down")) { [weak self] (action) in
                self?.reinstallFromSource(storeApp)
            }
            reinstallSubmenuActions.append(reinstallFromSourceAction)
        }
        let reinstallMenu = UIMenu(title: "Cài đặt lại", image: UIImage(systemName: "arrow.triangle.2.circlepath"), children: reinstallSubmenuActions)
        
        let activateAction = UIAction(title: "Kích hoạt", image: UIImage(systemName: "checkmark.circle")) { (action) in
            self.activate(installedApp)
        }
        
        let deactivateAction = UIAction(title: "Hủy kích hoạt", image: UIImage(systemName: "xmark.circle"), attributes: .destructive) { (action) in
            self.deactivate(installedApp)
        }
        
        let deleteAppAction = UIAction(title: "Xóa ứng dụng", image: UIImage(systemName: "trash"), attributes: .destructive) { (action) in
            self.deleteApp(installedApp)
        }
        
        let removeAction = UIAction(title: "Gỡ khỏi danh sách", image: UIImage(systemName: "trash"), attributes: .destructive) { (action) in
            self.remove(installedApp)
        }
        
        let jitAction = UIAction(title: "Bật tăng tốc JIT", image: UIImage(systemName: "bolt")) { (action) in
            self.enableJIT(for: installedApp)
        }
        
        let backupAction = UIAction(title: "Tạo bản sao lưu", image: UIImage(systemName: "doc.on.doc")) { (action) in
            self.backup(installedApp)
        }
        
        let exportRawBackupAction = UIAction(title: "Xuất thư mục gốc (Raw)", image: UIImage(systemName: "folder")) { (action) in
            self.exportBackup(for: installedApp, asZip: false)
        }
        
        let exportZipBackupAction = UIAction(title: "Xuất tệp nén (ZIP)", image: UIImage(systemName: "doc.zipper") ?? UIImage(systemName: "archivebox")) { (action) in
            self.exportBackup(for: installedApp, asZip: true)
        }
        
        let exportBackupMenu = UIMenu(title: "Xuất bản sao lưu", image: UIImage(systemName: "arrow.up.doc"), children: [exportRawBackupAction, exportZipBackupAction])
        
        let importRawBackupAction = UIAction(title: "Nhập thư mục gốc (Raw)", image: UIImage(systemName: "folder")) { (action) in
            self.importBackup(for: installedApp, isZip: false)
        }
        
        let importZipBackupAction = UIAction(title: "Nhập tệp nén (ZIP)", image: UIImage(systemName: "doc.zipper") ?? UIImage(systemName: "archivebox")) { (action) in
            self.importBackup(for: installedApp, isZip: true)
        }
        
        let importBackupMenu = UIMenu(title: "Nhập sao lưu", image: UIImage(systemName: "arrow.down.doc"), children: [importRawBackupAction, importZipBackupAction])
        
        let restoreBackupAction = UIAction(title: "Khôi phục bản sao lưu", image: UIImage(systemName: "arrow.down.doc")) { (action) in
            self.restore(installedApp)
        }

        let restorePreviousBackupAction = UIAction(title: "Khôi phục bản sao lưu liền trước", image: UIImage(systemName: "arrow.down.doc")) { (action) in
            self.restorePreviousBackup(for: installedApp)
        }
        
        let deleteBackupAction = UIAction(title: "Xóa bản sao lưu", image: UIImage(systemName: "trash"), attributes: .destructive) { (action) in
            self.deleteBackup(for: installedApp)
        }
        
        let chooseIconAction = UIAction(title: "Chọn từ Thư viện ảnh", image: UIImage(systemName: "photo")) { (action) in
            self.chooseIcon(for: installedApp)
        }
        
        let removeIconAction = UIAction(title: "Khôi phục biểu tượng gốc", image: UIImage(systemName: "trash"), attributes: [.destructive]) { (action) in
            self.changeIcon(for: installedApp, to: nil)
        }
        
        let infoAction = UIAction(title: "Thông tin chi tiết", image: UIImage(systemName: "info.circle")) { [weak self] (action) in
            self?.showAppInfo(installedApp)
        }
        
        var changeIconActions = [chooseIconAction]
        if installedApp.hasAlternateIcon
        {
            changeIconActions.append(removeIconAction)
        }
        
        let changeIconMenu = UIMenu(title: "Đổi Icon", image: UIImage(systemName: "photo"), children: changeIconActions)
        
        var backupSubmenuActions = [UIMenuElement]()
        
        if installedApp.isActive
        {
            backupSubmenuActions.append(backupAction)
        }
        else if UTType(installedApp.installedAppUTI) != nil, !UserDefaults.standard.isLegacyDeactivationSupported
        {
            backupSubmenuActions.append(backupAction)
        }
                
        if let backupDirectoryURL = FileManager.default.backupDirectoryURL(for: installedApp)
        {
            var backupExists = false
            var outError: NSError? = nil
            
            self.coordinator.coordinate(readingItemAt: backupDirectoryURL, options: [.withoutChanges], error: &outError) { (backupDirectoryURL) in

                #if DEBUG && targetEnvironment(simulator)
                backupExists = true
                #else
                backupExists = FileManager.default.fileExists(atPath: backupDirectoryURL.path)
                #endif
            }
            
            if backupExists
            {
                backupSubmenuActions.append(exportBackupMenu)
                
                if installedApp.isActive
                {
                    backupSubmenuActions.append(restoreBackupAction)
                }
                
                backupSubmenuActions.append(deleteBackupAction)
            }
            else if let error = outError
            {
                debugLog("Unable to check if backup exists: \(error)")
            }
        }
        
        if installedApp.isActive
        {
            backupSubmenuActions.append(importBackupMenu)
        }
        
        if FileManager.default.fileExists(atPath: getPreviousBackupURL(installedApp).path){
            backupSubmenuActions.append(restorePreviousBackupAction)
        }
        
        let backupMenu = UIMenu(title: "Sao lưu Khôi phục", image: UIImage(systemName: "archivebox"), children: backupSubmenuActions)
        
        let setProfileAction = UIAction(title: "Đổi hồ sơ cấu hình", image: UIImage(systemName: "doc.badge.gearshape")) { [weak self] _ in
            self?.presentSetProfileAlert(for: installedApp)
        }
        
        let resetProfileAction = UIAction(title: "Đặt lại hồ sơ mặc định", image: UIImage(systemName: "arrow.counterclockwise")) { [weak self] _ in
            self?.resetProfile(for: installedApp)
        }
        
        var profileSubmenuActions: [UIMenuElement] = [setProfileAction]
        if ProfileManager.shared.getAssignedProfile(for: installedApp.bundleIdentifier) != nil || installedApp.certificateSerialNumber != nil {
            profileSubmenuActions.append(resetProfileAction)
        }
        let profileMenu = UIMenu(title: "Hồ sơ cấu hình (Profile)", image: UIImage(systemName: "doc.plaintext"), children: profileSubmenuActions)
        
        if installedApp.resignedBundleIdentifier.isAltStoreAppID
        {
            actions = [refreshAction, resignAction, reinstallMenu, profileMenu, changeIconMenu]
        }
        else
        {
            if installedApp.isActive
            {
                actions.append(openMenu)
                actions.append(refreshAction)
                actions.append(resignAction)
                actions.append(reinstallMenu)
                actions.append(profileMenu)
            }
            else
            {
                actions.append(activateAction)
                actions.append(resignAction)
                actions.append(reinstallMenu)
                actions.append(profileMenu)
            }
            
            if installedApp.isActive
            {
                actions.append(jitAction)
            }
            
            actions.append(changeIconMenu)
            
            if !backupSubmenuActions.isEmpty
            {
                actions.append(backupMenu)
            }
            
            if installedApp.isActive
            {
                if installedApp.bundleIdentifier != StoreApp.altstoreAppID
                {
                    actions.append(deactivateAction)
                    actions.append(deleteAppAction)
                }
            }
            
            #if DEBUG && targetEnvironment(simulator)
            if installedApp.bundleIdentifier != StoreApp.altstoreAppID
            {
                actions.append(removeAction)
            }
            #else
            
            if (UserDefaults.standard.legacySideloadedApps ?? []).contains(installedApp.bundleIdentifier)
            {
                actions.append(removeAction)
            }
            else if !UserDefaults.standard.isLegacyDeactivationSupported && !installedApp.isActive
            {
                actions.append(removeAction)
            }
            
            #endif
        }
        
        actions.append(infoAction)
        
        let orderedActions = [
            openMenu,
            refreshAction,
            resignAction,
            reinstallMenu,
            profileMenu,
            activateAction,
            jitAction,
            changeIconMenu,
            backupMenu,
            infoAction,
            deactivateAction,
            deleteAppAction,
            removeAction,
        ]
        
        actions = orderedActions.filter{ action in actions.contains(action)}
        
        var title: String?
                
        if let storeApp = installedApp.storeApp, storeApp.isPledgeRequired, !storeApp.isPledged
        {
            let error = OperationError.pledgeInactive(appName: installedApp.name)
            title = error.localizedDescription
            
            let allowedActions: Set<UIMenuElement> = [
                openMenu,
                deactivateAction,
                removeAction,
                backupMenu,
                infoAction
            ]
            
            for action in actions where !allowedActions.contains(action)
            {
                if let action = action as? UIAction
                {
                    action.attributes = .disabled
                }
                else if let menu = action as? UIMenu
                {
                    for case let action as UIAction in menu.children
                    {
                        action.attributes = .disabled
                    }
                }
            }
        }
        
        let menu = UIMenu(title: title ?? "", children: actions)
        return menu
    }
    
    #if !os(tvOS)
    override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration?
    {
        guard !self.isRefreshingAllApps else { return nil }
        
        let section = Section(rawValue: indexPath.section)!
        switch section
        {
        case .updates, .noUpdates: return nil
        case .activeApps, .inactiveApps:
            let installedApp = self.dataSource.item(at: indexPath)
            let trackingID = self.trackingIdentifier(for: installedApp)
            guard !AppManager.shared.isActivelyManagingApp(withBundleID: trackingID) else { return nil }
            
            return UIContextMenuConfiguration(identifier: indexPath as NSIndexPath, previewProvider: nil) { (suggestedActions) -> UIMenu? in
                let menu = self.contextMenu(for: installedApp)
                return menu
            }
        }
    }
    
    override func collectionView(_ collectionView: UICollectionView, previewForHighlightingContextMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview?
    {
        guard let indexPath = configuration.identifier as? NSIndexPath else { return nil }
        guard let cell = collectionView.cellForItem(at: indexPath as IndexPath) as? InstalledAppCollectionViewCell else { return nil }
        
        let parameters = UIPreviewParameters()
        parameters.backgroundColor = .clear
        parameters.visiblePath = UIBezierPath(roundedRect: cell.bannerView.bounds, cornerRadius: cell.bannerView.layer.cornerRadius)
        
        let preview = UITargetedPreview(view: cell.bannerView, parameters: parameters)
        return preview
    }
    
    override func collectionView(_ collectionView: UICollectionView, previewForDismissingContextMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview?
    {
        return self.collectionView(collectionView, previewForHighlightingContextMenuWithConfiguration: configuration)
    }
    #endif
}

extension MyAppsViewController: UICollectionViewDelegateFlowLayout
{
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize
    {
        let section = Section.allCases[indexPath.section]
        switch section
        {
        case .noUpdates:
            return .zero
            
        case .updates:
            let item = self.dataSource.item(at: indexPath)
            let trackingID = self.trackingIdentifier(for: item)
            
            if let previousHeight = self.cachedUpdateSizes[trackingID]
            {
                return previousHeight
            }
            
            self.prototypeUpdateCell.frame.size.width = collectionView.bounds.width
            
            self.dataSource.cellConfigurationHandler(self.prototypeUpdateCell, item, indexPath)
            
            let size = self.prototypeUpdateCell.systemLayoutSizeFitting(CGSize(width: collectionView.frame.width, height: UIView.layoutFittingCompressedSize.height),
                                                                        withHorizontalFittingPriority: .required,
                                                                        verticalFittingPriority: .fittingSizeLevel)
            
            self.cachedUpdateSizes[trackingID] = size
            return size
            
        case .activeApps, .inactiveApps:
            return CGSize(width: collectionView.bounds.width, height: 88)
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForHeaderInSection section: Int) -> CGSize
    {
        let section = Section.allCases[section]
        switch section
        {
        case .noUpdates: return .zero
        case .updates:
            let height: CGFloat = (self.updatesDataSource.fetchedResultsController.fetchedObjects?.count ?? 0 > maximumCollapsedUpdatesCount) ? 28 : 0
            return CGSize(width: collectionView.bounds.width, height: height)
            
        case .activeApps: return CGSize(width: collectionView.bounds.width, height: 34)
        case .inactiveApps where self.inactiveAppsDataSource.itemCount == 0: return .zero
        case .inactiveApps: return CGSize(width: collectionView.bounds.width, height: 34)
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForFooterInSection section: Int) -> CGSize
    {
        let section = Section.allCases[section]
        
        func appIDsFooterSize() -> CGSize
        {
            guard self.activeTeam != nil || !self.cachedTeamIdentifiers.isEmpty else { return .zero }
            return CGSize(width: collectionView.bounds.width, height: 48.0)
        }
        
        switch section
        {
        case .noUpdates: return .zero
        case .updates: return .zero
            
        case .activeApps where self.inactiveAppsDataSource.itemCount == 0: return appIDsFooterSize()
        case .activeApps: return .zero
            
        case .inactiveApps where self.inactiveAppsDataSource.itemCount == 0: return .zero
        case .inactiveApps: return appIDsFooterSize()
        }
    }
    
    func collectionView(_ myCV: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAt section: Int) -> UIEdgeInsets
    {
        let section = Section.allCases[section]
        switch section
        {
        case .noUpdates: return .zero
        case .updates where self.updatesDataSource.itemCount == 0: return .zero
        default: return UIEdgeInsets(top: 12, left: 0, bottom: 20, right: 0)
        }
    }
}

#if !os(tvOS)
extension MyAppsViewController: UICollectionViewDragDelegate
{
    func collectionView(_ collectionView: UICollectionView, itemsForBeginning session: UIDragSession, at indexPath: IndexPath) -> [UIDragItem]
    {
        return []
    }
    
    func collectionView(_ collectionView: UICollectionView, dragPreviewParametersForItemAt indexPath: IndexPath) -> UIDragPreviewParameters?
    {
        guard let cell = collectionView.cellForItem(at: indexPath as IndexPath) as? InstalledAppCollectionViewCell else { return nil }
        
        let parameters = UIDragPreviewParameters()
        parameters.backgroundColor = .clear
        parameters.visiblePath = UIBezierPath(roundedRect: cell.bannerView.frame, cornerRadius: cell.bannerView.layer.cornerRadius)
        
        return parameters
    }
    
    func collectionView(_ collectionView: UICollectionView, dragSessionDidEnd session: UIDragSession)
    {
        let previousDestinationIndexPath = self.dropDestinationIndexPath
        self.dropDestinationIndexPath = nil
        
        if let indexPath = previousDestinationIndexPath
        {
            self.updateCell(at: indexPath)
        }
    }
}

extension MyAppsViewController: UICollectionViewDropDelegate
{
    func collectionView(_ collectionView: UICollectionView, canHandle session: UIDropSession) -> Bool
    {
        return session.localDragSession != nil
    }
    
    func collectionView(_ collectionView: UICollectionView, dropSessionDidUpdate session: UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UICollectionViewDropProposal
    {
        guard
            !UserDefaults.standard.isAppLimitDisabled,
            let activeAppsLimit = UserDefaults.standard.activeAppsLimit,
            let installedApp = session.items.first?.localObject as? InstalledApp
        else { return UICollectionViewDropProposal(operation: .cancel) }
        
        guard
            let activeAppsHeaderAttributes = collectionView.layoutAttributesForSupplementaryElement(ofKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: Section.activeApps.rawValue)),
            let inactiveAppsHeaderAttributes = collectionView.layoutAttributesForSupplementaryElement(ofKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: Section.inactiveApps.rawValue))
        else { return UICollectionViewDropProposal(operation: .cancel) }
        
        var dropDestinationIndexPath: IndexPath? = nil
        
        defer
        {
            if dropDestinationIndexPath != self.dropDestinationIndexPath
            {
                let previousIndexPath = self.dropDestinationIndexPath
                self.dropDestinationIndexPath = dropDestinationIndexPath
                
                let indexPaths = [previousIndexPath, dropDestinationIndexPath].compactMap { $0 }
                
                let propertyAnimator = UIViewPropertyAnimator(springTimingParameters: UISpringTimingParameters()) {
                    for indexPath in indexPaths
                    {
                        self.updateCell(at: indexPath)
                    }
                }
                propertyAnimator.startAnimation()
            }
        }
        
        let point = session.location(in: collectionView)
        
        if installedApp.isActive
        {
            if point.y > inactiveAppsHeaderAttributes.frame.minY
            {
                return UICollectionViewDropProposal(operation: .copy, intent: .insertAtDestinationIndexPath)
            }
            else if point.y > activeAppsHeaderAttributes.frame.minY
            {
                return UICollectionViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
            }
            else
            {
                return UICollectionViewDropProposal(operation: .cancel)
            }
        }
        else
        {
            guard point.y > activeAppsHeaderAttributes.frame.minY else {
                return UICollectionViewDropProposal(operation: .cancel)
            }
            
            guard point.y < inactiveAppsHeaderAttributes.frame.minY else {
                return UICollectionViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
            }
            
            let activeAppsCount = (self.activeAppsDataSource.fetchedResultsController.fetchedObjects ?? []).map { $0.requiredActiveSlots }.reduce(0, +)
            let availableActiveApps = max(activeAppsLimit - activeAppsCount, 0)
            
            if installedApp.requiredActiveSlots <= availableActiveApps
            {
                return UICollectionViewDropProposal(operation: .copy, intent: .insertAtDestinationIndexPath)
            }
            else
            {
                guard let indexPath = collectionView.indexPathForItem(at: point), indexPath.section == Section.activeApps.rawValue else {
                    return UICollectionViewDropProposal(operation: .cancel)
                }
                
                let installedApp = self.dataSource.item(at: indexPath)
                guard installedApp.bundleIdentifier != StoreApp.altstoreAppID else {
                    return UICollectionViewDropProposal(operation: .forbidden, intent: .insertIntoDestinationIndexPath)
                }
                
                dropDestinationIndexPath = indexPath
                return UICollectionViewDropProposal(operation: .move, intent: .insertIntoDestinationIndexPath)
            }
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, performDropWith coordinator: UICollectionViewDropCoordinator)
    {
        guard let installedApp = coordinator.session.items.first?.localObject as? InstalledApp else { return }
        guard let destinationIndexPath = coordinator.destinationIndexPath else { return }
        
        if installedApp.isActive
        {
            guard destinationIndexPath.section == Section.inactiveApps.rawValue else { return }
            self.deactivate(installedApp)
        }
        else
        {
            guard destinationIndexPath.section == Section.activeApps.rawValue else { return }
            
            switch coordinator.proposal.intent
            {
            case .insertIntoDestinationIndexPath:
                installedApp.isActive = true
                
                let previousInstalledApp = self.dataSource.item(at: destinationIndexPath)
                self.deactivate(previousInstalledApp) { (result) in
                    installedApp.managedObjectContext?.perform {
                        switch result
                        {
                        case .failure: installedApp.isActive = false
                        case .success: self.activate(installedApp)
                        }
                    }
                }
                
            case .insertAtDestinationIndexPath:
                self.activate(installedApp)
                
            case .unspecified: break
            @unknown default: break
            }
        }
    }
}
#endif

extension MyAppsViewController: NSFetchedResultsControllerDelegate
{
    func controllerWillChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>)
    {
        guard let dataSource = self.dataSource(for: controller) else { return }
        
        if self.collectionView.window != nil
        {
            switch dataSource
            {
            case self.activeAppsDataSource: self.didChangeActiveApps = false
            case self.updatesDataSource where !_viewDidAppear:
                self.collectionView.performBatchUpdates(nil, completion: nil)
                
            default: break
            }
        }
        
        dataSource.controllerWillChangeContent(controller)
    }
    
    func controller(_ controller: NSFetchedResultsController<NSFetchRequestResult>, didChange sectionInfo: NSFetchedResultsSectionInfo, atSectionIndex sectionIndex: Int, for type: NSFetchedResultsChangeType)
    {
        guard let dataSource = self.dataSource(for: controller) else { return }
        
        dataSource.controller(controller, didChange: sectionInfo, atSectionIndex: sectionIndex, for: type)
    }
    
    func controller(_ controller: NSFetchedResultsController<NSFetchRequestResult>, didChange anObject: Any, at indexPath: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?)
    {
        guard let dataSource = self.dataSource(for: controller) else { return }
        
        switch dataSource
        {
        case self.activeAppsDataSource where type == .insert || type == .delete:
            self.didChangeActiveApps = true
            
        default: break
        }
        
        dataSource.controller(controller, didChange: anObject, at: indexPath, for: type, newIndexPath: newIndexPath)
    }
    
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>)
    {
        guard let dataSource = self.dataSource(for: controller) else { return }
        
        if self.collectionView.window != nil
        {
            switch dataSource
            {
            case self.activeAppsDataSource, self.inactiveAppsDataSource:
                DispatchQueue.main.async {
                    let inactiveAppsCount = self.inactiveAppsDataSource.itemCount
                    if (inactiveAppsCount == 0) != (self.previousInactiveAppsCount == 0)
                    {
                        self.previousInactiveAppsCount = inactiveAppsCount
                        if let headerView = self.collectionView.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: Section.inactiveApps.rawValue)) {
                            headerView.isHidden = (inactiveAppsCount == 0)
                        }
                        self.collectionView.collectionViewLayout.invalidateLayout()
                    }
                    else
                    {
                        self.previousInactiveAppsCount = inactiveAppsCount
                    }
                    
                    if dataSource == self.activeAppsDataSource && self.didChangeActiveApps {
                        self.update()
                    }
                }
                
            case self.updatesDataSource:
                let previousUpdateCount = self.collectionView.numberOfItems(inSection: Section.updates.rawValue)
                let updateCount = Int(self.updatesDataSource.itemCount)
                
                if previousUpdateCount > 0 && updateCount == 0
                {
                    self.updateUnsupportedUpdates()
                }
            
            default: break
            }
        }
        
        dataSource.controllerDidChangeContent(controller)
    }
    
    private func dataSource(for controller: NSFetchedResultsController<NSFetchRequestResult>) -> FetchedResultsCollectionViewPrefetchingDataSource<InstalledApp, UIImage>?
    {
        switch controller
        {
        case self.updatesDataSource.fetchedResultsController: return self.updatesDataSource
        case self.activeAppsDataSource.fetchedResultsController: return self.activeAppsDataSource
        case self.inactiveAppsDataSource.fetchedResultsController: return self.inactiveAppsDataSource
        default: return nil
        }
    }
}

#if !os(tvOS)
extension MyAppsViewController: UIDocumentPickerDelegate
{
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL])
    {
        guard let fileURL = urls.first else { return }
        
        InstallAppDialog.present(ipaURL: fileURL, from: self) { [weak self] in
            self?.sideloadApp(at: fileURL) { (result) in
                debugLog("Sideloaded app at \(fileURL) with result: \(result)")
            }
        }
    }
}
#endif

extension MyAppsViewController: UIViewControllerPreviewingDelegate
{
    @available(iOS, deprecated: 13.0)
    func previewingContext(_ previewingContext: UIViewControllerPreviewing, viewControllerForLocation location: CGPoint) -> UIViewController?
    {
        guard
            let indexPath = self.collectionView.indexPathForItem(at: location),
            let cell = self.collectionView.cellForItem(at: indexPath)
        else { return nil }
        
        let section = Section.allCases[indexPath.section]
        switch section
        {
        case .updates:
            previewingContext.sourceRect = cell.frame
            
            let app = self.dataSource.item(at: indexPath)
            guard let storeApp = app.storeApp else { return nil}
            
            let appViewController = AppViewController.makeAppViewController(app: storeApp)
            return appViewController
            
        default: return nil
        }
    }
    
    @available(iOS, deprecated: 13.0)
    func previewingContext(_ previewingContext: UIViewControllerPreviewing, commit viewControllerToCommit: UIViewController)
    {
        let point = CGPoint(x: previewingContext.sourceRect.midX, y: previewingContext.sourceRect.midY)
        guard let indexPath = self.collectionView.indexPathForItem(at: point), let cell = self.collectionView.cellForItem(at: indexPath) else { return }
        
        self.performSegue(withIdentifier: "showUpdate", sender: cell)
    }
}

#if !os(tvOS)
extension MyAppsViewController: UIImagePickerControllerDelegate
{
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any])
    {
        defer {
            picker.dismiss(animated: true, completion: nil)
            self._imagePickerInstalledApp = nil
        }
        
        guard let image = info[.editedImage] as? UIImage, let installedApp = self._imagePickerInstalledApp else { return }
        self.changeIcon(for: installedApp, to: image)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController)
    {
        picker.dismiss(animated: true, completion: nil)
        self._imagePickerInstalledApp = nil
    }
}
#endif

extension MyAppsViewController {
    private func presentSetProfileAlert(for installedApp: InstalledApp) {
        let picker = SelectProfileViewController(installedApp: installedApp)
        picker.onSelectProfile = { [weak self] profile in
            self?.setProfile(profile, for: installedApp)
        }
        picker.present(from: self)
    }

    private func setProfile(_ profile: ALTProvisioningProfile, for installedApp: InstalledApp) {
        ProfileManager.shared.setAssignedProfile(profile, for: installedApp.bundleIdentifier)
        let matchingCert = ProfileManager.shared.getMatchingCertificate(for: profile)
        let context = DatabaseManager.shared.viewContext
        context.performAndWait {
            installedApp.certificateSerialNumber = matchingCert?.serialNumber
            try? context.save()
        }
        self.resign(installedApp)
    }

    private func resetProfile(for installedApp: InstalledApp) {
        ProfileManager.shared.setAssignedProfile(nil, for: installedApp.bundleIdentifier)
        let context = DatabaseManager.shared.viewContext
        context.performAndWait {
            installedApp.certificateSerialNumber = nil
            try? context.save()
        }
        self.resign(installedApp)
    }
}

#if !os(tvOS)
// MARK: - Trình cài đặt VPN Cũ (LocalDevVPN 1.3.0 & Egern 2.21.0)

private struct OldVPNPreset: Sendable {
    let title: String
    let bundleID: String
    let adamId: String
    let externalVersionId: String
    let targetVersion: String
    let manifestURL: String
    let localFileName: String
    let subtitle: String
    
    static let presets: [OldVPNPreset] = [
        OldVPNPreset(
            title: "LocalDevVPN",
            bundleID: "com.jkcoxson.LocalDevVPN",
            adamId: "6755608044",
            externalVersionId: "888592485",
            targetVersion: "1.3.0",
            manifestURL: "https://ipaa.pages.dev/localdevvpn.plist",
            localFileName: "LocalDevVPN.ipa",
            subtitle: "Phiên bản 1.3.0 • ID 6755608044 • VerID 888592485"
        ),
        OldVPNPreset(
            title: "Egern",
            bundleID: "com.bytecrossing.Egern",
            adamId: "1616105820",
            externalVersionId: "894447625",
            targetVersion: "2.21.0",
            manifestURL: "https://ipaa.pages.dev/egern.plist",
            localFileName: "Egern.ipa",
            subtitle: "Phiên bản 2.21.0 • ID 1616105820 • VerID 894447625"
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

private enum OldVPNStorage {
    private static let accountKey = "oldvpn_apple_account_v2"
    
    static func loadAccount() -> OldVPNAccount? {
        guard let data = UserDefaults.standard.data(forKey: accountKey) else { return nil }
        return try? JSONDecoder().decode(OldVPNAccount.self, from: data)
    }
    
    static func saveAccount(_ account: OldVPNAccount?) {
        if let account, let data = try? JSONEncoder().encode(account) {
            UserDefaults.standard.set(data, forKey: accountKey)
        } else {
            UserDefaults.standard.removeObject(forKey: accountKey)
        }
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

private final class OldVPNInstallerViewController: UIViewController, WKNavigationDelegate, UITextFieldDelegate {
    private let webEngineURL = URL(string: "https://hoaanhdao.netlify.app/ipa")!
    private var webView: WKWebView!
    private var isEngineReady = false
    private var engineReadyWaiters: [CheckedContinuation<Void, Error>] = []
    private var isBusy = false
    private var needs2FA = false
    
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    
    // Login UI
    private let loginCard = UIView()
    private let emailField = UITextField()
    private let passwordField = UITextField()
    private let codeField = UITextField()
    private let loginButton = UIButton(type: .system)
    private let resetLoginButton = UIButton(type: .system)
    private let loginStatusLabel = UILabel()
    
    // Logged-in UI
    private let appsContainer = UIStackView()
    private let accountEmailLabel = UILabel()
    private let progressCard = UIView()
    private let progressStatusLabel = UILabel()
    private let progressBar = UIProgressView(progressViewStyle: .default)
    private var installButtons: [UIButton] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tải VPN Cũ"
        view.backgroundColor = CSSTheme.light
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Đóng", style: .done, target: self, action: #selector(closeTapped))
        
        setupHiddenWebEngine()
        setupUI()
        refreshModeUI()
        
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }
    
    @objc private func closeTapped() {
        dismiss(animated: true)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    private func setupHiddenWebEngine() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let userContent = WKUserContentController()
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
    
    private func setupUI() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)
        
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = 14
        scrollView.addSubview(contentStack)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24)
        ])
        
        buildLoginCard()
        buildAppsContainer()
        
        contentStack.addArrangedSubview(loginCard)
        contentStack.addArrangedSubview(appsContainer)
    }
    
    private func styleCard(_ v: UIView) {
        v.backgroundColor = CSSTheme.white
        v.layer.cornerRadius = 16
        v.layer.cornerCurve = .continuous
        v.layer.borderWidth = 1.0
        v.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
    }
    
    private func styleTextField(_ tf: UITextField, placeholder: String, secure: Bool = false) {
        tf.placeholder = placeholder
        tf.isSecureTextEntry = secure
        tf.font = UIFont.systemFont(ofSize: 16)
        tf.textColor = CSSTheme.textPrimary
        tf.backgroundColor = CSSTheme.light
        tf.layer.cornerRadius = 11
        tf.layer.borderWidth = 1.0
        tf.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        tf.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        tf.leftViewMode = .always
        tf.autocorrectionType = .no
        tf.autocapitalizationType = .none
        tf.delegate = self
        tf.heightAnchor.constraint(equalToConstant: 44).isActive = true
    }
    
    private func buildLoginCard() {
        styleCard(loginCard)
        
        let titleLbl = UILabel()
        titleLbl.text = "Đăng nhập Apple ID"
        titleLbl.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        titleLbl.textColor = CSSTheme.textPrimary
        
        let descLbl = UILabel()
        descLbl.text = "Đăng nhập để tải bản cũ LocalDevVPN (1.3.0) và Egern (2.21.0) chính chủ App Store."
        descLbl.font = UIFont.systemFont(ofSize: 13)
        descLbl.textColor = CSSTheme.textSecondary
        descLbl.numberOfLines = 0
        
        styleTextField(emailField, placeholder: "Email hoặc SĐT Apple ID")
        emailField.keyboardType = .emailAddress
        emailField.returnKeyType = .next
        
        styleTextField(passwordField, placeholder: "Mật khẩu Apple ID", secure: true)
        passwordField.returnKeyType = .done
        
        styleTextField(codeField, placeholder: "Mã xác minh 2FA (6 chữ số)")
        codeField.keyboardType = .numberPad
        codeField.isHidden = true
        
        loginButton.setTitle("Đăng nhập", for: .normal)
        loginButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        loginButton.setTitleColor(.white, for: .normal)
        loginButton.backgroundColor = CSSTheme.blue
        loginButton.layer.cornerRadius = 12
        loginButton.heightAnchor.constraint(equalToConstant: 46).isActive = true
        loginButton.addTarget(self, action: #selector(handleLoginTapped), for: .touchUpInside)
        
        resetLoginButton.setTitle("Nhập lại từ đầu", for: .normal)
        resetLoginButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        resetLoginButton.setTitleColor(CSSTheme.textSecondary, for: .normal)
        resetLoginButton.isHidden = true
        resetLoginButton.addTarget(self, action: #selector(handleReset2FATapped), for: .touchUpInside)
        
        loginStatusLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        loginStatusLabel.textColor = CSSTheme.textSecondary
        loginStatusLabel.numberOfLines = 0
        
        let stack = UIStackView(arrangedSubviews: [titleLbl, descLbl, emailField, passwordField, codeField, loginButton, resetLoginButton, loginStatusLabel])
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
    }
    
    private func buildAppsContainer() {
        appsContainer.axis = .vertical
        appsContainer.spacing = 12
        
        // Thanh tài khoản gọn
        let accountBar = UIView()
        styleCard(accountBar)
        
        accountEmailLabel.font = UIFont.systemFont(ofSize: 13.5, weight: .semibold)
        accountEmailLabel.textColor = CSSTheme.textPrimary
        accountEmailLabel.lineBreakMode = .byTruncatingMiddle
        
        let logoutBtn = UIButton(type: .system)
        logoutBtn.setTitle("Đăng xuất", for: .normal)
        logoutBtn.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .bold)
        logoutBtn.setTitleColor(CSSTheme.red, for: .normal)
        logoutBtn.setContentHuggingPriority(.required, for: .horizontal)
        logoutBtn.addTarget(self, action: #selector(handleLogoutTapped), for: .touchUpInside)
        
        let accRow = UIStackView(arrangedSubviews: [accountEmailLabel, logoutBtn])
        accRow.translatesAutoresizingMaskIntoConstraints = false
        accRow.axis = .horizontal
        accRow.alignment = .center
        accRow.spacing = 10
        accountBar.addSubview(accRow)
        
        NSLayoutConstraint.activate([
            accRow.topAnchor.constraint(equalTo: accountBar.topAnchor, constant: 12),
            accRow.leadingAnchor.constraint(equalTo: accountBar.leadingAnchor, constant: 14),
            accRow.trailingAnchor.constraint(equalTo: accountBar.trailingAnchor, constant: -14),
            accRow.bottomAnchor.constraint(equalTo: accountBar.bottomAnchor, constant: -12)
        ])
        appsContainer.addArrangedSubview(accountBar)
        
        // 2 thẻ ứng dụng: LocalDevVPN & Egern
        installButtons.removeAll()
        for (idx, preset) in OldVPNPreset.presets.enumerated() {
            let card = UIView()
            styleCard(card)
            
            let nameLbl = UILabel()
            nameLbl.text = preset.title
            nameLbl.font = UIFont.systemFont(ofSize: 17, weight: .bold)
            nameLbl.textColor = CSSTheme.textPrimary
            
            let subLbl = UILabel()
            subLbl.text = preset.subtitle
            subLbl.font = UIFont.systemFont(ofSize: 12.5, weight: .medium)
            subLbl.textColor = CSSTheme.textSecondary
            subLbl.numberOfLines = 2
            
            let textStack = UIStackView(arrangedSubviews: [nameLbl, subLbl])
            textStack.axis = .vertical
            textStack.spacing = 3
            
            let btn = UIButton(type: .system)
            btn.tag = idx
            btn.setTitle("Cài đặt", for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            btn.setTitleColor(.white, for: .normal)
            btn.backgroundColor = CSSTheme.blue
            btn.layer.cornerRadius = 15
            btn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
            btn.setContentHuggingPriority(.required, for: .horizontal)
            btn.addTarget(self, action: #selector(handleInstallPresetTapped(_:)), for: .touchUpInside)
            installButtons.append(btn)
            
            let row = UIStackView(arrangedSubviews: [textStack, btn])
            row.translatesAutoresizingMaskIntoConstraints = false
            row.axis = .horizontal
            row.alignment = .center
            row.spacing = 12
            card.addSubview(row)
            
            NSLayoutConstraint.activate([
                row.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
                row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
                row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
            ])
            appsContainer.addArrangedSubview(card)
        }
        
        // Thanh tiến trình tải & cài đặt
        styleCard(progressCard)
        progressCard.isHidden = true
        
        progressStatusLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        progressStatusLabel.textColor = CSSTheme.textPrimary
        progressStatusLabel.numberOfLines = 0
        
        progressBar.progressTintColor = CSSTheme.blue
        progressBar.progress = 0
        
        let pStack = UIStackView(arrangedSubviews: [progressStatusLabel, progressBar])
        pStack.translatesAutoresizingMaskIntoConstraints = false
        pStack.axis = .vertical
        pStack.spacing = 8
        progressCard.addSubview(pStack)
        
        NSLayoutConstraint.activate([
            pStack.topAnchor.constraint(equalTo: progressCard.topAnchor, constant: 14),
            pStack.leadingAnchor.constraint(equalTo: progressCard.leadingAnchor, constant: 14),
            pStack.trailingAnchor.constraint(equalTo: progressCard.trailingAnchor, constant: -14),
            pStack.bottomAnchor.constraint(equalTo: progressCard.bottomAnchor, constant: -14)
        ])
        appsContainer.addArrangedSubview(progressCard)
    }
    
    private func refreshModeUI() {
        if let acc = OldVPNStorage.loadAccount() {
            loginCard.isHidden = true
            appsContainer.isHidden = false
            accountEmailLabel.text = "Apple ID: \(acc.email)"
        } else {
            loginCard.isHidden = false
            appsContainer.isHidden = true
            progressCard.isHidden = true
        }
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
    
    @objc private func handleReset2FATapped() {
        needs2FA = false
        codeField.text = ""
        codeField.isHidden = true
        resetLoginButton.isHidden = true
        loginButton.setTitle("Đăng nhập", for: .normal)
        loginStatusLabel.text = ""
    }
    
    @objc private func handleLogoutTapped() {
        guard !isBusy else { return }
        OldVPNStorage.saveAccount(nil)
        handleReset2FATapped()
        passwordField.text = ""
        refreshModeUI()
        isEngineReady = false
        Task { @MainActor in
            _ = try? await self.webView.evaluateJavaScript("try { localStorage.clear(); } catch(e) {}")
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
            loginStatusLabel.textColor = CSSTheme.red
            loginStatusLabel.text = "Vui lòng nhập đầy đủ Apple ID và mật khẩu."
            return
        }
        if needs2FA && code.count < 6 {
            loginStatusLabel.textColor = CSSTheme.red
            loginStatusLabel.text = "Vui lòng nhập đủ 6 chữ số mã xác minh 2FA."
            return
        }
        
        isBusy = true
        loginButton.isEnabled = false
        loginButton.alpha = 0.6
        loginStatusLabel.textColor = CSSTheme.textSecondary
        loginStatusLabel.text = "Đang kết nối SAP WASM & xác thực với Apple (lần đầu mất ~3-8 giây)..."
        
        Task { @MainActor in
            defer {
                self.isBusy = false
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
                    self.needs2FA = false
                    self.codeField.text = ""
                    self.codeField.isHidden = true
                    self.resetLoginButton.isHidden = true
                    self.loginStatusLabel.text = ""
                    self.refreshModeUI()
                } else if (obj["needs2FA"] as? Bool) == true {
                    self.needs2FA = true
                    self.codeField.isHidden = false
                    self.resetLoginButton.isHidden = false
                    self.loginButton.setTitle("Xác nhận mã 2FA", for: .normal)
                    self.loginStatusLabel.textColor = CSSTheme.blue
                    self.loginStatusLabel.text = (obj["message"] as? String) ?? "Nhập mã xác minh 2FA (6 số) hiện trên thiết bị Apple."
                    self.codeField.becomeFirstResponder()
                } else {
                    self.loginStatusLabel.textColor = CSSTheme.red
                    self.loginStatusLabel.text = (obj["message"] as? String) ?? "Đăng nhập Apple ID thất bại."
                }
            } catch {
                self.loginStatusLabel.textColor = CSSTheme.red
                self.loginStatusLabel.text = "Lỗi: \(self.formatError(error))"
            }
        }
    }
    
    @objc private func handleInstallPresetTapped(_ sender: UIButton) {
        guard !isBusy, sender.tag < OldVPNPreset.presets.count else { return }
        guard let account = OldVPNStorage.loadAccount() else {
            refreshModeUI()
            return
        }
        let preset = OldVPNPreset.presets[sender.tag]
        installPreset(preset, account: account)
    }
    
    private func setInstallBusy(_ busy: Bool) {
        isBusy = busy
        for b in installButtons {
            b.isEnabled = !busy
            b.alpha = busy ? 0.55 : 1.0
        }
    }
    
    private func updateProgress(_ text: String, fraction: Float? = nil, isError: Bool = false) {
        progressCard.isHidden = false
        progressStatusLabel.text = text
        progressStatusLabel.textColor = isError ? CSSTheme.red : CSSTheme.textPrimary
        if let fraction {
            progressBar.isHidden = false
            progressBar.setProgress(fraction, animated: true)
        }
    }
    
    private func installPreset(_ preset: OldVPNPreset, account: OldVPNAccount) {
        setInstallBusy(true)
        updateProgress("Đang xin liên kết tải & SINF từ Apple cho \(preset.title) \(preset.targetVersion)...", fraction: 0.12)
        
        Task { @MainActor in
            defer { self.setInstallBusy(false) }
            do {
                try await self.ensureEngineReady()
                let asset = try await self.requestDownloadAsset(
                    account: account,
                    adamId: preset.adamId,
                    externalVersionId: preset.externalVersionId
                )
                
                guard let cdnURL = URL(string: asset.downloadURL) else {
                    throw NSError(domain: "OldVPN", code: 20, userInfo: [NSLocalizedDescriptionKey: "Link tải từ Apple không hợp lệ."])
                }
                
                let localIPAURL = FileManager.default.temporaryDirectory.appendingPathComponent(preset.localFileName)
                self.updateProgress("Đang tải \(preset.title) \(preset.targetVersion) từ Apple CDN...", fraction: 0.20)
                
                let downloader = OldVPNIPADownloader(destinationURL: localIPAURL) { [weak self] frac, written, total in
                    let mbWritten = Double(written) / 1_048_576.0
                    let mbTotal = Double(total) / 1_048_576.0
                    let pct = Int(frac * 100)
                    let mapped = Float(0.20 + frac * 0.65)
                    Task { @MainActor [weak self] in
                        if total > 0 {
                            self?.updateProgress(String(format: "Đang tải %@: %d%% (%.1f / %.1f MB)", preset.title, pct, mbWritten, mbTotal), fraction: mapped)
                        } else {
                            self?.updateProgress(String(format: "Đang tải %@: %.1f MB...", preset.title, mbWritten), fraction: mapped)
                        }
                    }
                }
                _ = try await downloader.download(from: cdnURL)
                
                self.updateProgress("Đang nhúng \(asset.sinfs.count) tệp SINF & iTunesMetadata.plist...", fraction: 0.90)
                let metadataData = Data(base64Encoded: asset.metadataPlistBase64, options: .ignoreUnknownCharacters) ?? Data()
                let patchResult = try await Task.detached(priority: .userInitiated) {
                    try IPASinfPatcher.patchInPlace(ipaURL: localIPAURL, sinfs: asset.sinfs, metadataPlistData: metadataData)
                }.value
                
                self.updateProgress("Đã nhúng \(patchResult.sinfPaths.count) SINF\(patchResult.hasMetadata ? " + Metadata" : ""). Đang khởi chạy máy chủ cổng 48291...", fraction: 0.96)
                LocalVPNIPAHTTPServer.shared.onDownloadCompleted = { [weak self] servedName in
                    if servedName.caseInsensitiveCompare(preset.localFileName) == .orderedSame {
                        self?.updateProgress("iOS đã cài xong \(preset.title) \(preset.targetVersion) (đã nhúng \(patchResult.sinfPaths.count) SINF)! Ra Màn hình chính để mở.", fraction: 1.0)
                    }
                }
                try LocalVPNIPAHTTPServer.shared.serve(fileURL: localIPAURL, as: preset.localFileName)
                
                let itmsString = "itms-services://?action=download-manifest&url=\(preset.manifestURL)"
                guard let itmsURL = URL(string: itmsString) else {
                    throw NSError(domain: "OldVPN", code: 21, userInfo: [NSLocalizedDescriptionKey: "Link itms-services không hợp lệ."])
                }
                
                self.updateProgress("Đã nhúng \(patchResult.sinfPaths.count) SINF\(patchResult.hasMetadata ? " + Metadata" : ""). Bấm \"Cài đặt\" trên hộp thoại iOS và giữ ứng dụng mở vài giây.", fraction: 1.0)
                UIApplication.shared.open(itmsURL, options: [:], completionHandler: nil)
            } catch {
                self.updateProgress("Lỗi: \(self.formatError(error))", isError: true)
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
            refreshModeUI()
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

        async download(adamId, extVerId, preferredCountry, email) {
          try {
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
