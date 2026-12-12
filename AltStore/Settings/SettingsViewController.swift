//
//  SettingsViewController.swift
//  AltStore
//
//  Created by Riley Testut on 8/31/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

import UIKit
import SafariServices
import MessageUI
import Intents
import IntentsUI

import AltStoreCore
import AltSign

extension SettingsViewController
{
    fileprivate enum Section: Int, CaseIterable
    {
        case signIn
        case account
        case patreon
        case display
        case appRefresh
        case instructions
        case remoteAltServer
        case codeSigning
        case techyThings
        case experimental
        case credits
        case macDirtyCow
        case debug
    }
    
    fileprivate enum AccountRow: Int, CaseIterable
    {
        case name
        case email
        case udid
        case type
    }
    
    fileprivate enum AppRefreshRow: Int, CaseIterable
    {
        case backgroundRefresh
        case addToSiri
    }
    
    fileprivate enum CreditsRow: Int, CaseIterable
    {
        case developer
        case operations
        case designer
        case softwareLicenses
    }
    
    fileprivate enum TechyThingsRow: Int, CaseIterable
    {
        case errorLog
        case clearCache
    }
    
    fileprivate enum DebugRow: Int, CaseIterable
    {
        case sendFeedback
        case refreshAttempts
        case responseCaching
    }
    
    fileprivate enum CodeSigningRow: Int, CaseIterable
    {
        case exportCertificate
    }
    
    fileprivate enum RemoteAltServerRow: Int, CaseIterable
    {
        case server
        case preferRemote
    }
}

class SettingsViewController: UITableViewController
{
    private var activeTeam: Team?
    
    private var isRemoteAltServerConfigured = false
    
    private var prototypeHeaderFooterView: SettingsHeaderFooterView!
    
    private var debugGestureCounter = 0
    private weak var debugGestureTimer: Timer?

    @IBOutlet private var accountNameLabel: UILabel!
    @IBOutlet private var accountEmailLabel: UILabel!
    @IBOutlet private var accountTypeLabel: UILabel!
    @IBOutlet private var udidLabel: UILabel!
    @IBOutlet private var serverURLLabel: UILabel!
    @IBOutlet private var remoteAltServerLabel: UILabel!
    
    @IBOutlet private var backgroundRefreshSwitch: UISwitch!
    @IBOutlet private var enforceThreeAppLimitSwitch: UISwitch!
    @IBOutlet private var disableResponseCachingSwitch: UISwitch!
    @IBOutlet private var prefersRemoteAltServerSwitch: UISwitch!
    @IBOutlet private var randomizeBundleIDsSwitch: UISwitch!
    
    @IBOutlet private var mastodonButton: UIButton!
    @IBOutlet private var threadsButton: UIButton!
    @IBOutlet private var blueskyButton: UIButton!
    @IBOutlet private var twitterButton: UIButton!
    @IBOutlet private var githubButton: UIButton!
    
    @IBOutlet private var versionLabel: UILabel!
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    required init?(coder aDecoder: NSCoder)
    {
        super.init(coder: aDecoder)
        
        NotificationCenter.default.addObserver(self, selector: #selector(SettingsViewController.openPatreonSettings(_:)), name: AppDelegate.openPatreonSettingsDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(SettingsViewController.handleExportCertificateDeepLink(_:)), name: AppDelegate.exportCertificateDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(SettingsViewController.openErrorLog(_:)), name: ToastView.openErrorLogNotification, object: nil)
    }
    
    private var additionalCellInsets: (leading: CGFloat, trailing: CGFloat) = (0, 0)
    
    /// Content insets added to the cells' own 30pt margins: only wide, where they are
    /// sideInset - 15 on both sides (see viewWillLayoutSubviews) so the cell content lands
    /// ~15pt inside the capped pill. Always (0, 0) when folded or on iPhone.
    private var additionalContentInsets: (leading: CGFloat, trailing: CGFloat) = (0, 0)
    
    /// Extra inset for section headers/footers beyond their classic 30pt safe-area inset:
    /// only wide, where it narrows them to the capped column (pill leading + 15pt to pill
    /// trailing - 15pt). Computed from the live geometry so dequeue/measure always use the
    /// current layout, even before the next viewWillLayoutSubviews. Always (0, 0) otherwise.
    private var additionalHeaderFooterInsets: (leading: CGFloat, trailing: CGFloat) {
        guard self.view.isWideLayout else { return (0, 0) }
        
        let safeInsets = self.view.safeAreaInsets
        let safeWidth = self.view.bounds.width - safeInsets.left - safeInsets.right
        let sideInset = max(0, (safeWidth - 640) / 2)
        
        // The pills are centred in the safe area (leading at safeLeft + sideInset, width 640),
        // so header/footer text inside the pill needs sideInset - 15 beyond the classic 30pt:
        // 30 + (sideInset - 15) = safeLeft + sideInset + 15 (pill leading + 15) from the left,
        // and symmetrically from the right.
        let inset = sideInset - 15
        return (inset, inset)
    }
    
    override func viewWillLayoutSubviews()
    {
        super.viewWillLayoutSubviews()
        
        // Keep the custom row pills (InsetGroupTableViewCell) inside the safe area when the side
        // tab bar makes the horizontal insets asymmetric (folded Duo cover), and cap them to a
        // centered 640pt column when wide (unfolded Duo).
        // This only reads the safe area and never modifies it, so layout cannot feed back into itself.
        let safeInsets = self.view.safeAreaInsets
        let safeWidth = self.view.bounds.width - safeInsets.left - safeInsets.right
        
        let sideInset = self.view.isWideLayout ? max(0, (safeWidth - 640) / 2) : 0
        
        let additionalCellInsets: (leading: CGFloat, trailing: CGFloat)
        if self.view.isWideLayout
        {
            additionalCellInsets = (max(0, safeInsets.left + sideInset - 15), max(0, safeInsets.right + sideInset - 15))
        }
        else if safeInsets.left != safeInsets.right
        {
            // Folded Duo cover (or any asymmetric side-bar layout): keep the pills 16pt inside the
            // safe area on both sides, matching the News/My Apps cards.
            additionalCellInsets = (max(0, safeInsets.left + 16 - 15), max(0, safeInsets.right + 16 - 15))
        }
        else
        {
            additionalCellInsets = (0, 0)
        }
        
        // Only the wide layout moves cell/header content with the pills. The folded Duo cover
        // keeps the pill-only inset (its text already sits inside the pills), and the regular
        // iPhone layout keeps (0, 0) everywhere, so both render exactly as before.
        //
        // The cell content addition is sideInset - 15 on both sides, not the pill inset: the
        // content view preserves its superview's margins, so its effective leading/trailing
        // margins already include the safe-area inset on each side (84pt on the right from the
        // side tab bar when unfolded). Adding the full pill inset would double-count that
        // safe-area inset on the trailing side and leave switches/chevrons ~84pt short of the
        // pill's trailing edge. With sideInset - 15 the effective margins become
        // safeLeft + sideInset + 15 and safeRight + sideInset + 15 -- exactly 15pt inside the
        // pill on both sides.
        let additionalContentInsets: (leading: CGFloat, trailing: CGFloat) = self.view.isWideLayout ? (sideInset - 15, sideInset - 15) : (0, 0)
        
        if self.additionalCellInsets.leading != additionalCellInsets.leading || self.additionalCellInsets.trailing != additionalCellInsets.trailing
        {
            self.additionalCellInsets = additionalCellInsets
            self.additionalContentInsets = additionalContentInsets
            
            for case let cell as InsetGroupTableViewCell in self.tableView.visibleCells
            {
                cell.additionalHorizontalInsets = additionalCellInsets
                cell.additionalContentHorizontalInsets = additionalContentInsets
            }
            
            self.applyAdditionalHeaderFooterInsets()
        }
        else if self.additionalContentInsets.leading != additionalContentInsets.leading || self.additionalContentInsets.trailing != additionalContentInsets.trailing
        {
            self.additionalContentInsets = additionalContentInsets
            
            for case let cell as InsetGroupTableViewCell in self.tableView.visibleCells
            {
                cell.additionalContentHorizontalInsets = additionalContentInsets
            }
        }
    }
    
    override func viewDidLayoutSubviews()
    {
        super.viewDidLayoutSubviews()
        
        // Re-apply after the layout settles: a fold can resize the window without reloading the
        // cells or headers that are already on screen. Setting the current values again is a
        // no-op (the cells/views ignore unchanged values), so this cannot loop or accumulate.
        for case let cell as InsetGroupTableViewCell in self.tableView.visibleCells
        {
            cell.additionalHorizontalInsets = self.additionalCellInsets
            cell.additionalContentHorizontalInsets = self.additionalContentInsets
        }
        
        self.applyAdditionalHeaderFooterInsets()
    }
    
    override func viewDidLoad()
    {
        super.viewDidLoad()
        
        let nib = UINib(nibName: "SettingsHeaderFooterView", bundle: nil)
        self.prototypeHeaderFooterView = nib.instantiate(withOwner: nil, options: nil)[0] as? SettingsHeaderFooterView
        
        self.tableView.register(nib, forHeaderFooterViewReuseIdentifier: "HeaderFooterView")
        
        let debugModeGestureRecognizer = UISwipeGestureRecognizer(target: self, action: #selector(SettingsViewController.handleDebugModeGesture(_:)))
        debugModeGestureRecognizer.delegate = self
        debugModeGestureRecognizer.direction = .up
        debugModeGestureRecognizer.numberOfTouchesRequired = 3
        self.tableView.addGestureRecognizer(debugModeGestureRecognizer)
        
        if let version = Bundle.main.object(forInfoDictionaryKey: "ALTVersion") as? String
        {
            self.versionLabel.text = NSLocalizedString(String(format: "Version %@", version), comment: "AltStore Version")
        }
        else if let installedApp = InstalledApp.fetchAltStore(in: DatabaseManager.shared.viewContext)
        {
            #if BETA
            // Only show build version for BETA builds.
            let localizedVersion = if let bundleVersion = Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String {
                "\(installedApp.version) (\(bundleVersion))"
            }
            else {
                installedApp.localizedVersion
            }
            #else
            let localizedVersion = installedApp.version
            #endif
            
            self.versionLabel.text = NSLocalizedString(String(format: "Version %@", localizedVersion), comment: "AltStore Version")
        }
        else if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        {
            self.versionLabel.text = NSLocalizedString(String(format: "Version %@", version), comment: "AltStore Version")
        }
        else
        {
            self.versionLabel.text = nil
        }
        
        self.tableView.contentInset.bottom = 20
        
        self.update()
        
        if #available(iOS 15, *)
        {
            if let appearance = self.tabBarController?.tabBar.standardAppearance
            {
                appearance.stackedLayoutAppearance.normal.badgeBackgroundColor = .altPrimary
                self.navigationController?.tabBarItem.scrollEdgeAppearance = appearance
                
                // As of iOS 18.0 we also need to manually reset the tab bar's scrollEdgeAppearance to apply changes.
                self.tabBarController?.tabBar.scrollEdgeAppearance = nil
            }
            
            // We can only configure the contentMode for a button's background image from Interface Builder.
            // This works, but it means buttons don't visually highlight because there's no foreground image.
            // As a workaround, we manually set the foreground image + contentMode here.
            for button in [self.mastodonButton!, self.threadsButton!, self.blueskyButton!, self.twitterButton!, self.githubButton!]
            {
                // Get the assigned image from Interface Builder.
                let image = button.configuration?.background.image
                
                button.configuration = nil
                button.setImage(image, for: .normal)
                button.imageView?.contentMode = .scaleAspectFit
            }
        }
        
        if #available(iOS 26, *)
        {
            // Removes styling created by NavigationBar
            self.navigationController?.navigationBar.scrollEdgeAppearance = UINavigationBarAppearance()
            self.navigationController?.navigationBar.standardAppearance = UINavigationBarAppearance()
            
            let textAttributes = [NSAttributedString.Key.foregroundColor: UIColor.white]
            
            let appearance = UINavigationBarAppearance()
            appearance.configureWithDefaultBackground()
            appearance.shadowColor = nil
            appearance.titleTextAttributes = textAttributes
            appearance.largeTitleTextAttributes = textAttributes
            
            self.navigationItem.standardAppearance = appearance
            self.navigationItem.scrollEdgeAppearance = appearance
        }
    }
    
    override func viewWillAppear(_ animated: Bool)
    {
        super.viewWillAppear(animated)
        
        self.update()
    }
}

private extension SettingsViewController
{
    func update()
    {
        if let team = DatabaseManager.shared.activeTeam()
        {
            self.accountNameLabel.text = team.name
            self.accountEmailLabel.text = team.account.appleID
            self.accountTypeLabel.text = team.type.localizedDescription
            
            self.activeTeam = team
        }
        else
        {
            self.activeTeam = nil
        }
        
        if let udid = UserDefaults.shared.deviceID
        {
            self.udidLabel.text = udid
            self.udidLabel.textColor = .white
        }
        else
        {
            self.udidLabel.text = NSLocalizedString("Unknown UDID", comment: "")
            self.udidLabel.textColor = .white.withAlphaComponent(0.5)
        }
        
        self.backgroundRefreshSwitch.isOn = UserDefaults.standard.isBackgroundRefreshEnabled
        self.enforceThreeAppLimitSwitch.isOn = !UserDefaults.standard.ignoreActiveAppsLimit
        self.disableResponseCachingSwitch.isOn = UserDefaults.standard.responseCachingDisabled
        self.prefersRemoteAltServerSwitch.isOn = UserDefaults.shared.prefersRemoteAltServer
        self.randomizeBundleIDsSwitch.isOn = UserDefaults.shared.isBundleIDRandomizationEnabled
        
        self.isRemoteAltServerConfigured = (Keychain.shared.devicePairingFile != nil)
        
        if self.isRemoteAltServerConfigured
        {
            let preferredURL = UserDefaults.shared.preferredAnisetteServerURL
            let serverName = UserDefaults.shared.anisetteServers?.first { $0.url == preferredURL }?.name
            
            self.remoteAltServerLabel.text = String(localized: "Server")
            self.serverURLLabel.text = serverName ?? preferredURL?.host ?? String(localized: "None")
        }
        else
        {
            self.remoteAltServerLabel.text = String(localized: "Set up Remote AltServer…")
            self.serverURLLabel.text = nil
        }
        
        if self.isViewLoaded
        {
            self.tableView.reloadData()
        }
    }
    
    /// Applies the current (wide-only) header/footer insets to the already-visible header and
    /// footer views, e.g. after a fold/unfold or when returning to this tab. Views that are not
    /// on screen get the insets when they are dequeued via prepare(...).
    func applyAdditionalHeaderFooterInsets()
    {
        let insets = self.additionalHeaderFooterInsets
        
        for section in 0..<self.tableView.numberOfSections
        {
            if let headerView = self.tableView.headerView(forSection: section) as? SettingsHeaderFooterView
            {
                headerView.additionalHorizontalInsets = insets
            }
            if let footerView = self.tableView.footerView(forSection: section) as? SettingsHeaderFooterView
            {
                footerView.additionalHorizontalInsets = insets
            }
        }
    }
    
    func prepare(_ settingsHeaderFooterView: SettingsHeaderFooterView, for section: Section, isHeader: Bool)
    {
        // Keep the header/footer text inside the capped column when wide (no-op otherwise).
        // Setting absolute constants is idempotent across reuse, tab round trips and reloads.
        settingsHeaderFooterView.additionalHorizontalInsets = self.additionalHeaderFooterInsets
        
        settingsHeaderFooterView.primaryLabel.isHidden = !isHeader
        settingsHeaderFooterView.secondaryLabel.isHidden = isHeader
        settingsHeaderFooterView.button.isHidden = true
        settingsHeaderFooterView.button.removeTarget(nil, action: nil, for: .allEvents)
        
        switch section
        {
        case .signIn:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("ACCOUNT", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("Sign in with your Apple ID to download apps from AltStore.", comment: "")
            }
            
        case .patreon:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("PATREON", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("Receive access to beta versions of AltStore, Delta, and more by becoming a patron.", comment: "")
            }
            
        case .account:
            settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("ACCOUNT", comment: "")
            
            settingsHeaderFooterView.button.setTitle(NSLocalizedString("SIGN OUT", comment: ""), for: .normal)
            settingsHeaderFooterView.button.addTarget(self, action: #selector(SettingsViewController.signOut(_:)), for: .primaryActionTriggered)
            settingsHeaderFooterView.button.isHidden = false
            
        case .appRefresh:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("REFRESHING APPS", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("Enable Background Refresh to automatically refresh apps in the background when connected to the same Wi-Fi as AltServer.", comment: "")
            }
            
        case .display:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("DISPLAY", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("Personalize your AltStore experience by choosing an alternate app icon.", comment: "")
            }
            
            
        case .instructions:
            break
            
        case .codeSigning:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("CODE SIGNING", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("Export AltStore‘s signing certificate for use with other apps.", comment: "")
            }
            
        case .remoteAltServer:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("REMOTE ALTSERVER", comment: "")

                settingsHeaderFooterView.button.setTitle(NSLocalizedString("LEARN MORE", comment: ""), for: .normal)
                settingsHeaderFooterView.button.addTarget(self, action: #selector(SettingsViewController.openRemoteAltServerLearnMore(_:)), for: .primaryActionTriggered)
                settingsHeaderFooterView.button.isHidden = false
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = self.isRemoteAltServerConfigured
                    ? NSLocalizedString("When enabled, AltStore will sideload apps using a remote AltServer instead of a computer.", comment: "")
                    : NSLocalizedString("Set up Remote AltServer to sideload apps without a computer.", comment: "")
            }
            
        case .techyThings:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("TECHY THINGS", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("Free up disk space by removing non-essential data, such as temporary files and backups for uninstalled apps.", comment: "")
            }
            
        case .credits:
            settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("CREDITS", comment: "")
            
        case .macDirtyCow:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("MACDIRTYCOW", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("If you've removed the 3-sideloaded app limit via the MacDirtyCow exploit, disable this setting to sideload more than 3 apps at a time.", comment: "")
            }
            
        case .experimental:
            if isHeader
            {
                settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("EXPERIMENTAL", comment: "")
            }
            else
            {
                settingsHeaderFooterView.secondaryLabel.text = NSLocalizedString("When enabled, newly installed apps are registered with Apple under randomized identifiers.", comment: "")
            }
        case .debug:
            settingsHeaderFooterView.primaryLabel.text = NSLocalizedString("DEBUG", comment: "")
        }
        
        // Vertical margins (top, bottom). Every header is 37pt tall, as in the classic layout:
        // a header with a button keeps the classic 8/0 around its 29pt button/label frame, while
        // a button-less header's 17pt label needs 14/6 to put its glyphs where the classic 29pt
        // frame put them (10pt above the pill, 17.3pt below the header's top edge; see the
        // topMargin documentation in SettingsHeaderFooterView). Footers keep the classic 8/8.
        // This depends on whether the switch above left the button visible, so it runs after it:
        // a header with a SIGN OUT / LEARN MORE button therefore keeps its already-correct gaps,
        // and every plain header gets the same gaps. Setting absolute constants is idempotent
        // across reuse, measurement and tab round trips.
        if isHeader && !settingsHeaderFooterView.button.isHidden
        {
            settingsHeaderFooterView.topMargin = 8
            settingsHeaderFooterView.bottomMargin = 0
        }
        else if isHeader
        {
            settingsHeaderFooterView.topMargin = 14
            settingsHeaderFooterView.bottomMargin = 6
        }
        else
        {
            settingsHeaderFooterView.topMargin = 8
            settingsHeaderFooterView.bottomMargin = 8
        }
        
        settingsHeaderFooterView.updateContentLayout()
    }
    
    func preferredHeight(for settingsHeaderFooterView: SettingsHeaderFooterView, in section: Section, isHeader: Bool) -> CGFloat
    {
        // The header/footer labels are inset 30pt from the safe-area edges, so measure at the
        // safe width when it is narrower than the table (e.g. the folded Duo cover, where the
        // side tab bar insets the safe area). Measuring at the full table width there sized
        // footers a line short and truncated their text. The prototype is not in a window, so
        // its own safe area is zero and constraining its content width to the safe width
        // reproduces the rendered label width. On a normal iPhone the safe width equals the
        // table width, so measured heights are unchanged from classic.
        //
        // When wide, prepare(...) also applies the wide header/footer insets to the prototype,
        // which narrows its labels from the safe width to the rendered 610pt column
        // (640pt pill minus 15pt on each side): safeWidth - 60 - 2 * (sideInset - 15). Using
        // the safe width as the prototype width therefore measures at exactly the width the
        // labels render at, so footers wrap to the right number of lines and section spacing
        // stays consistent. (Constraining the prototype to 640pt instead would measure
        // narrower than rendered once the wide insets are applied to it.)
        let safeWidth = tableView.bounds.width - tableView.safeAreaInsets.left - tableView.safeAreaInsets.right
        let prototypeWidth = safeWidth > 0 ? safeWidth : tableView.bounds.width
        
        let widthConstraint = settingsHeaderFooterView.contentView.widthAnchor.constraint(equalToConstant: prototypeWidth)
        NSLayoutConstraint.activate([widthConstraint])
        defer { NSLayoutConstraint.deactivate([widthConstraint]) }
        
        self.prepare(settingsHeaderFooterView, for: section, isHeader: isHeader)
        
        let size = settingsHeaderFooterView.contentView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        return size.height
    }
    
    func isSectionHidden(_ section: Section) -> Bool
    {
        switch section
        {
        case .codeSigning:
            let isHidden = (DatabaseManager.shared.activeTeam() == nil)
            return isHidden
        
        case .macDirtyCow:
            let isHidden = !(UserDefaults.standard.isCowExploitSupported && UserDefaults.standard.isDebugModeEnabled)
            return isHidden
            
        default: return false
        }
    }
}

private extension SettingsViewController
{
    func signIn(completion: ((Result<Void, Error>) -> Void)? = nil)
    {
        AppManager.shared.authenticate(presentingViewController: self) { (result) in
            DispatchQueue.main.async {
                switch result
                {
                case .failure(OperationError.cancelled):
                    // Ignore
                    break
                    
                case .failure(let error):
                    let toastView = ToastView(error: error)
                    toastView.opensErrorLog = true
                    toastView.show(in: self)
                    
                case .success: break
                }
                
                self.update()
                
                let result = result.map { _ in () } // Map to Result<Void, Error>
                completion?(result)
            }
        }
    }
    
    @objc func signOut(_ sender: UIBarButtonItem)
    {
        func signOut()
        {
            DatabaseManager.shared.signOut { (error) in
                DispatchQueue.main.async {
                    if let error = error
                    {
                        let toastView = ToastView(error: error)
                        toastView.show(in: self)
                    }
                    
                    self.update()
                }
            }
        }
        
        let alertController = UIAlertController(title: NSLocalizedString("Are you sure you want to sign out?", comment: ""), message: NSLocalizedString("You will no longer be able to install or refresh apps once you sign out.", comment: ""), preferredStyle: .actionSheet)
        alertController.addAction(UIAlertAction(title: NSLocalizedString("Sign Out", comment: ""), style: .destructive) { _ in signOut() })
        alertController.addAction(.cancel)
        self.present(alertController, animated: true, completion: nil)
    }
    
    @objc func openRemoteAltServerLearnMore(_ sender: UIButton)
    {
        let url = URL(string: "https://altstore.io/altserverless")!
        let safariViewController = SFSafariViewController(url: url)
        safariViewController.preferredControlTintColor = .altPrimary
        self.present(safariViewController, animated: true, completion: nil)
    }

    @IBAction func toggleIsBackgroundRefreshEnabled(_ sender: UISwitch)
    {
        UserDefaults.standard.isBackgroundRefreshEnabled = sender.isOn
    }
    
    @IBAction func toggleEnforceThreeAppLimit(_ sender: UISwitch)
    {
        UserDefaults.standard.ignoreActiveAppsLimit = !sender.isOn
        
        if UserDefaults.standard.activeAppsLimit != nil
        {
            UserDefaults.standard.activeAppsLimit = InstalledApp.freeAccountActiveAppsLimit
        }
    }
    
    @IBAction func toggleDisableResponseCaching(_ sender: UISwitch)
    {
        UserDefaults.standard.responseCachingDisabled = sender.isOn
    }
    
    @IBAction func togglePrefersRemoteAltServer(_ sender: UISwitch)
    {
        UserDefaults.shared.prefersRemoteAltServer = sender.isOn
    }
    
    @IBAction func toggleIsBundleIDRandomizationEnabled(_ sender: UISwitch)
    {
        UserDefaults.shared.isBundleIDRandomizationEnabled = sender.isOn
    }
    
    @IBAction func addRefreshAppsShortcut()
    {
        guard let shortcut = INShortcut(intent: INInteraction.refreshAllApps().intent) else { return }
        
        let viewController = INUIAddVoiceShortcutViewController(shortcut: shortcut)
        viewController.delegate = self
        viewController.modalPresentationStyle = .formSheet
        self.present(viewController, animated: true, completion: nil)
    }
    
    func clearCache()
    {
        let alertController = UIAlertController(title: NSLocalizedString("Are you sure you want to clear AltStore's cache?", comment: ""),
                                                message: NSLocalizedString("This will remove all temporary files as well as backups for uninstalled apps.", comment: ""),
                                                preferredStyle: .actionSheet)
        alertController.addAction(UIAlertAction(title: UIAlertAction.cancel.title, style: UIAlertAction.cancel.style) { [weak self] _ in
            self?.tableView.indexPathForSelectedRow.map { self?.tableView.deselectRow(at: $0, animated: true) }
        })
        alertController.addAction(UIAlertAction(title: NSLocalizedString("Clear Cache", comment: ""), style: .destructive) { [weak self] _ in
            AppManager.shared.clearAppCache { result in
                DispatchQueue.main.async {
                    self?.tableView.indexPathForSelectedRow.map { self?.tableView.deselectRow(at: $0, animated: true) }
                    
                    switch result
                    {
                    case .success: break
                    case .failure(let error):
                        let alertController = UIAlertController(title: NSLocalizedString("Unable to Clear Cache", comment: ""), message: error.localizedDescription, preferredStyle: .alert)
                        alertController.addAction(.ok)
                        self?.present(alertController, animated: true)
                    }
                }
            }
        })
        
        self.present(alertController, animated: true)
    }
    
    func exportSigningCertificate()
    {
        Task<Void, Never> {
            do
            {
                let (encryptedData, _) = try await self._exportSigningCertificate()
                
                let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent("AltStoreSigningCertificate.p12")
                try encryptedData.write(to: fileURL, options: .atomic)
                
                let documentPicker = UIDocumentPickerViewController(forExporting: [fileURL], asCopy: false)
                self.present(documentPicker, animated: true, completion: nil)
            }
            catch is CancellationError
            {
                // Ignore
            }
            catch
            {
                await self.presentAlert(title: NSLocalizedString("Unable to Export Certificate", comment: ""), message: error.localizedDescription)
            }
            
            if let selectedIndexPath = self.tableView.indexPathForSelectedRow
            {
                self.tableView.deselectRow(at: selectedIndexPath, animated: true)
            }
        }
    }
    
    func _exportSigningCertificate() async throws -> (Data, String)
    {
        guard let data = Keychain.shared.signingCertificate else { throw AuthenticationError(.noCertificate) }
        
        let password = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            let alertController = UIAlertController(title: NSLocalizedString("Export Signing Certificate", comment: ""), message: NSLocalizedString("Please create a password to secure your signing certificate.", comment: ""), preferredStyle: .alert)
            alertController.addTextField { textField in
                textField.placeholder = "Password"
                textField.autocorrectionType = .no
                textField.autocapitalizationType = .none
                textField.keyboardType = .default
            }
            alertController.addAction(UIAlertAction(title: NSLocalizedString("Cancel", comment: ""), style: .cancel) { _ in
                continuation.resume(throwing: CancellationError())
            })
            alertController.addAction(UIAlertAction(title: NSLocalizedString("Export", comment: ""), style: .default) { [weak alertController] _ in
                let textField = alertController?.textFields?.first
                
                let password = textField?.text ?? ""
                continuation.resume(returning: password)
            })
            
            self.present(alertController, animated: true)
        }
        
        guard
            let signingCertificate = ALTCertificate(p12Data: data, password: nil),
            let encryptedData = signingCertificate.encryptedP12Data(withPassword: password)
        else { throw OperationError(.unknown(failureReason: NSLocalizedString("The certificate is invalid.", comment: ""))) }
        
        return (encryptedData, password)
    }
    
    func showRemoteAltServer()
    {
        let hostingController = RemoteAltServerView.makeViewController()
        self.navigationController?.pushViewController(hostingController, animated: true)

        if let selectedIndexPath = self.tableView.indexPathForSelectedRow
        {
            self.tableView.deselectRow(at: selectedIndexPath, animated: true)
        }
    }

    func setUpRemoteAltServer()
    {
        if let selectedIndexPath = self.tableView.indexPathForSelectedRow
        {
            self.tableView.deselectRow(at: selectedIndexPath, animated: true)
        }
        
        let hostingController = RemoteAltServerSetupView.makeViewController {
            // Move the pairing file embedded at install to the keychain.
            if let pairingFile = AppManager.shared.embeddedPairingFile()
            {
                Keychain.shared.devicePairingFile = pairingFile.data
                AppManager.shared.deleteEmbeddedPairingFile()
            }
            
            UserDefaults.shared.prefersRemoteAltServer = true
            
            // Selects a default server and provisions adi.pb against it
            AppManager.shared.fetchAnisetteData { result in
                if case .failure(let error) = result
                {
                    Logger.sideload.error("Failed to fetch anisette data when selecting a default server. \(error.localizedDescription, privacy: .public)")
                }
                
                DispatchQueue.main.async { self.update() }
            }
            
            self.update()
            self.dismiss(animated: true)
        }
        
        self.present(hostingController, animated: true)
    }

    @IBAction func handleDebugModeGesture(_ gestureRecognizer: UISwipeGestureRecognizer)
    {
        self.debugGestureCounter += 1
        self.debugGestureTimer?.invalidate()
        
        if self.debugGestureCounter >= 3
        {
            self.debugGestureCounter = 0
            
            UserDefaults.standard.isDebugModeEnabled.toggle()
            self.tableView.reloadData()
        }
        else
        {
            self.debugGestureTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] (timer) in
                self?.debugGestureCounter = 0
            }
        }
    }
    
    func openTwitter(username: String)
    {
        let twitterAppURL = URL(string: "twitter://user?screen_name=" + username)!
        UIApplication.shared.open(twitterAppURL, options: [:]) { (success) in
            if success
            {
                if let selectedIndexPath = self.tableView.indexPathForSelectedRow
                {
                    self.tableView.deselectRow(at: selectedIndexPath, animated: true)
                }
            }
            else
            {
                let safariURL = URL(string: "https://twitter.com/" + username)!
                
                let safariViewController = SFSafariViewController(url: safariURL)
                safariViewController.preferredControlTintColor = .altPrimary
                self.present(safariViewController, animated: true, completion: nil)
            }
        }
    }
    
    func openMastodon(username: String)
    {
        // Rely on universal links to open app.
        
        let components = username.split(separator: "@")
        guard components.count == 2 else { return }
        
        let server = String(components[1])
        let username = "@" + String(components[0])
        
        guard let serverURL = URL(string: "https://" + server) else { return }
        
        let mastodonURL = serverURL.appendingPathComponent(username)
        UIApplication.shared.open(mastodonURL, options: [:])
    }
    
    func openThreads(username: String)
    {
        // Rely on universal links to open app.
        
        let safariURL = URL(string: "https://www.threads.net/@" + username)!
        UIApplication.shared.open(safariURL, options: [:])
    }
    
    @IBAction func followAltStoreMastodon()
    {
        self.openMastodon(username: "@altstore@fosstodon.org")
    }
    
    @IBAction func followAltStoreThreads()
    {
        self.openThreads(username: "altstoreio")
    }
    
    @IBAction func followAltStoreBluesky()
    {
        let url = URL(string: "https://bsky.app/profile/altstore.io")!
        UIApplication.shared.open(url, options: [:])
    }
    
    @IBAction func followAltStoreTwitter()
    {
        self.openTwitter(username: "altstoreio")
    }
    
    @IBAction func followAltStoreGitHub()
    {
        let safariURL = URL(string: "https://github.com/altstoreio")!
        UIApplication.shared.open(safariURL, options: [:])
    }
}

private extension SettingsViewController
{
    @objc func openPatreonSettings(_ notification: Notification)
    {
        guard self.presentedViewController == nil else { return }
                
        UIView.performWithoutAnimation {
            self.navigationController?.popViewController(animated: false)
            self.performSegue(withIdentifier: "showPatreon", sender: nil)
        }
    }
    
    @objc func openErrorLog(_ notification: Notification)
    {
        guard self.presentedViewController == nil else { return }
        
        self.navigationController?.popViewController(animated: false)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.performSegue(withIdentifier: "showErrorLog", sender: nil)
        }
    }
    
    @objc func handleExportCertificateDeepLink(_ notification: Notification)
    {
        // Based on SideStore's SettingsViewController.openExportCertificateConfirm(_:)
        
        guard let template = notification.userInfo?[AppDelegate.exportCertificateCallbackTemplateKey] as? String, self.presentedViewController == nil else { return }
        
        self.navigationController?.popViewController(animated: false)
        
        Task<Void, Never> {
            do
            {
                if #available(iOS 16, *)
                {
                    // Wait a small delay before animating scroll to row.
                    try await Task.sleep(for: .seconds(0.5))
                }
                
                let exportCertificateIndexPath = IndexPath(row: CodeSigningRow.exportCertificate.rawValue, section: Section.codeSigning.rawValue)
                self.tableView.selectRow(at: exportCertificateIndexPath, animated: true, scrollPosition: .middle)
                
                defer {
                    self.tableView.deselectRow(at: exportCertificateIndexPath, animated: true)
                }
                
                if #available(iOS 16, *)
                {
                    try await Task.sleep(for: .seconds(0.3))
                }
                
                let (data, password) = try await self._exportSigningCertificate()
                
                var allowedCharacters = CharacterSet.urlQueryAllowed
                allowedCharacters.remove(charactersIn: ";/?:@&=+$, ")
                
                guard let encodedCertificate = data.base64EncodedString().addingPercentEncoding(withAllowedCharacters: allowedCharacters) else {
                    throw OperationError(.unknown(failureReason: NSLocalizedString("The certificate is invalid.", comment: "")))
                }
                
                var callbackString = template.replacingOccurrences(of: "$(BASE64_CERT)", with: encodedCertificate)
                callbackString = callbackString.replacingOccurrences(of: "$(PASSWORD)", with: password)
                
                if let openURL = URL(string: callbackString)
                {
                    await UIApplication.shared.open(openURL, options: [:])
                }
            }
            catch is CancellationError
            {
                // Ignore
            }
            catch
            {
                await self.presentAlert(title: NSLocalizedString("Unable to Export Certificate", comment: ""), message: error.localizedDescription)
            }
        }
    }
}

extension SettingsViewController
{
    override func numberOfSections(in tableView: UITableView) -> Int
    {
        var numberOfSections = super.numberOfSections(in: tableView)
        
        if !UserDefaults.standard.isDebugModeEnabled
        {
            numberOfSections -= 1
        }
        
        return numberOfSections
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 0
        case .signIn: return (self.activeTeam == nil) ? 1 : 0
        case .account: return (self.activeTeam == nil) ? 0 : 4
        case .appRefresh: return AppRefreshRow.allCases.count
        case .remoteAltServer: return self.isRemoteAltServerConfigured ? RemoteAltServerRow.allCases.count : 1
        default: return super.tableView(tableView, numberOfRowsInSection: section.rawValue)
        }
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell
    {
        let cell = super.tableView(tableView, cellForRowAt: indexPath)
        
        let section = Section.allCases[indexPath.section]
        switch section
        {
        case .remoteAltServer:
            let row = RemoteAltServerRow.allCases[indexPath.row]
            switch row
            {
            case .server:
                guard let cell = cell as? InsetGroupTableViewCell else { break }
                
                // The server row is the only row in the section until Remote AltServer is configured.
                cell.style = self.isRemoteAltServerConfigured ? .top : .single
                
            case .preferRemote: break
            }
            
        default: break
        }
        
        if let insetCell = cell as? InsetGroupTableViewCell
        {
            insetCell.additionalHorizontalInsets = self.additionalCellInsets
            insetCell.additionalContentHorizontalInsets = self.additionalContentInsets
        }
        
        return cell
    }
    
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat
    {
        let section = Section.allCases[indexPath.section]
        switch section
        {
        case .account:
            let row = AccountRow.allCases[indexPath.row]
            switch row
            {
            #if !NOTARIZED
            case .udid: return 0.0
            #endif
                
            default: break
            }
            
        default: break
        }
        
        return super.tableView(tableView, heightForRowAt: indexPath)
    }
    
    override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView?
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return nil
        case .signIn where self.activeTeam != nil: return nil
        case .account where self.activeTeam == nil: return nil
        case .signIn, .account, .patreon, .display, .appRefresh, .codeSigning, .remoteAltServer, .techyThings, .credits, .macDirtyCow, .experimental, .debug:
            let headerView = tableView.dequeueReusableHeaderFooterView(withIdentifier: "HeaderFooterView") as! SettingsHeaderFooterView
            self.prepare(headerView, for: section, isHeader: true)
            return headerView
            
        case .instructions: return nil
        }
    }
    
    override func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView?
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return nil
        case .signIn where self.activeTeam != nil: return nil
        case .signIn, .patreon, .display, .appRefresh, .codeSigning, .remoteAltServer, .techyThings, .macDirtyCow, .experimental:
            let footerView = tableView.dequeueReusableHeaderFooterView(withIdentifier: "HeaderFooterView") as! SettingsHeaderFooterView
            self.prepare(footerView, for: section, isHeader: false)
            return footerView
            
        case .account, .credits, .debug, .instructions: return nil
        }
    }

    override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 1.0
        case .signIn where self.activeTeam != nil: return 1.0
        case .account where self.activeTeam == nil: return 1.0
        case .signIn, .account, .patreon, .display, .appRefresh, .codeSigning, .remoteAltServer, .techyThings, .credits, .macDirtyCow, .experimental, .debug:
            let height = self.preferredHeight(for: self.prototypeHeaderFooterView, in: section, isHeader: true)
            return height
            
        case .instructions: return 0.0
        }
    }
    
    override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 1.0
        case .signIn where self.activeTeam != nil: return 1.0
        case .account where self.activeTeam == nil: return 1.0            
        case .signIn, .patreon, .display, .appRefresh, .codeSigning, .remoteAltServer, .techyThings, .macDirtyCow, .experimental:
            let height = self.preferredHeight(for: self.prototypeHeaderFooterView, in: section, isHeader: false)
            return height
            
        case .account, .credits, .debug, .instructions: return 0.0
        }
    }
}

extension SettingsViewController
{
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath)
    {
        let section = Section.allCases[indexPath.section]
        switch section
        {
        case .signIn: self.signIn()
        case .appRefresh:
            let row = AppRefreshRow.allCases[indexPath.row]
            switch row
            {
            case .backgroundRefresh: break
            case .addToSiri: self.addRefreshAppsShortcut()
            }
            
        case .codeSigning:
            let row = CodeSigningRow.allCases[indexPath.row]
            switch row
            {
            case .exportCertificate: self.exportSigningCertificate()
            }
        
        case .remoteAltServer:
            let row = RemoteAltServerRow.allCases[indexPath.row]
            switch row
            {
            case .server:
                if self.isRemoteAltServerConfigured
                {
                    self.showRemoteAltServer()
                }
                else
                {
                    self.setUpRemoteAltServer()
                }
                
            case .preferRemote: break
            }
            
        case .techyThings:
            let row = TechyThingsRow.allCases[indexPath.row]
            switch row
            {
            case .errorLog: break
            case .clearCache: self.clearCache()
            }
            
        case .credits:
            let row = CreditsRow.allCases[indexPath.row]
            switch row
            {
            case .developer: self.openMastodon(username: "@rileytestut@mastodon.social")
            case .operations: self.openThreads(username: "shanegill.io")
            case .designer: self.openTwitter(username: "1carolinemoore")
            case .softwareLicenses: break
            }
            
            if let selectedIndexPath = self.tableView.indexPathForSelectedRow
            {
                self.tableView.deselectRow(at: selectedIndexPath, animated: true)
            }
            
        case .debug:
            let row = DebugRow.allCases[indexPath.row]
            switch row
            {
            case .sendFeedback:
                if MFMailComposeViewController.canSendMail()
                {
                    let mailViewController = MFMailComposeViewController()
                    mailViewController.mailComposeDelegate = self
                    mailViewController.setToRecipients(["support@altstore.io"])
                    
                    if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                    {
                        mailViewController.setSubject("AltStore Beta \(version) Feedback")
                    }
                    else
                    {
                        mailViewController.setSubject("AltStore Beta Feedback")
                    }
                    
                    self.present(mailViewController, animated: true, completion: nil)
                }
                else
                {
                    let toastView = ToastView(text: NSLocalizedString("Cannot Send Mail", comment: ""), detailText: nil)
                    toastView.show(in: self)
                }
                
            case .refreshAttempts, .responseCaching: break
            }
            
        case .account, .patreon, .display, .instructions, .macDirtyCow, .experimental: break
        }
    }
}

extension SettingsViewController: MFMailComposeViewControllerDelegate
{
    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?)
    {
        if let error = error
        {
            let toastView = ToastView(error: error)
            toastView.show(in: self)
        }
        
        controller.dismiss(animated: true, completion: nil)
    }
}

extension SettingsViewController: UIGestureRecognizerDelegate
{
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool
    {
        return true
    }
}

extension SettingsViewController: INUIAddVoiceShortcutViewControllerDelegate
{
    func addVoiceShortcutViewController(_ controller: INUIAddVoiceShortcutViewController, didFinishWith voiceShortcut: INVoiceShortcut?, error: Error?)
    {
        if let indexPath = self.tableView.indexPathForSelectedRow
        {
            self.tableView.deselectRow(at: indexPath, animated: true)
        }
        
        controller.dismiss(animated: true, completion: nil)
        
        guard let error = error else { return }
        
        let toastView = ToastView(error: error)
        toastView.show(in: self)
    }
    
    func addVoiceShortcutViewControllerDidCancel(_ controller: INUIAddVoiceShortcutViewController)
    {
        if let indexPath = self.tableView.indexPathForSelectedRow
        {
            self.tableView.deselectRow(at: indexPath, animated: true)
        }
        
        controller.dismiss(animated: true, completion: nil)
    }
}
