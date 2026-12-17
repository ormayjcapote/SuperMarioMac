import Cocoa
import SpriteKit

final class GameView: SKView {
    override var acceptsFirstResponder: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let width: CGFloat = 960
        let height: CGFloat = 600
        let frame = NSRect(x: 0, y: 0, width: width, height: height)

        window = NSWindow(
            contentRect: frame,
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.shared.windowTitle
        window.center()

        let skView = GameView(frame: frame)
        skView.ignoresSiblingOrder = true
        skView.preferredFramesPerSecond = 60

        let scene = GameScene(size: CGSize(width: width, height: height))
        scene.scaleMode = .aspectFit
        skView.presentScene(scene)

        window.contentView = skView
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(skView)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(languageChanged),
            name: .languageDidChange,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(languageChanged),
            name: .accessibilityDidChange,
            object: nil
        )

        setupMenuBar()
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func languageChanged() {
        window.title = L10n.shared.windowTitle
        setupMenuBar()
    }

    @objc private func selectSpanish() {
        L10n.shared.language = .es
    }

    @objc private func selectEnglish() {
        L10n.shared.language = .en
    }

    @objc private func toggleHighContrast() {
        AccessibilitySettings.shared.highContrast.toggle()
    }

    @objc private func toggleAssistMode() {
        AccessibilitySettings.shared.assistMode.toggle()
    }

    @objc private func toggleVoice() {
        AccessibilitySettings.shared.voiceAnnouncements.toggle()
    }

    @objc private func openDonate() {
        L10n.shared.openPayPalDonation()
    }

    @objc private func openWebsite() {
        L10n.shared.openWebsite()
    }

    private func setupMenuBar() {
        let l10n = L10n.shared
        let mainMenu = NSMenu()

        // App menu
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(
            title: l10n.menuQuit,
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))
        appMenuItem.submenu = appMenu

        // Language menu
        let langMenuItem = NSMenuItem()
        mainMenu.addItem(langMenuItem)
        let langMenu = NSMenu(title: l10n.menuLanguage)
        let esItem = NSMenuItem(title: "Español", action: #selector(selectSpanish), keyEquivalent: "")
        esItem.target = self
        esItem.state = l10n.language == .es ? .on : .off
        langMenu.addItem(esItem)

        let enItem = NSMenuItem(title: "English", action: #selector(selectEnglish), keyEquivalent: "")
        enItem.target = self
        enItem.state = l10n.language == .en ? .on : .off
        langMenu.addItem(enItem)
        langMenuItem.submenu = langMenu

        // Accessibility menu
        let acc = AccessibilitySettings.shared
        let accMenuItem = NSMenuItem()
        mainMenu.addItem(accMenuItem)
        let accMenu = NSMenu(title: l10n.menuAccessibility)

        let hcItem = NSMenuItem(title: l10n.menuHighContrast, action: #selector(toggleHighContrast), keyEquivalent: "")
        hcItem.target = self
        hcItem.state = acc.highContrast ? .on : .off
        accMenu.addItem(hcItem)

        let assistItem = NSMenuItem(title: l10n.menuAssistMode, action: #selector(toggleAssistMode), keyEquivalent: "")
        assistItem.target = self
        assistItem.state = acc.assistMode ? .on : .off
        accMenu.addItem(assistItem)

        let voiceItem = NSMenuItem(title: l10n.menuVoiceAnnouncements, action: #selector(toggleVoice), keyEquivalent: "")
        voiceItem.target = self
        voiceItem.state = acc.voiceAnnouncements ? .on : .off
        accMenu.addItem(voiceItem)

        accMenuItem.submenu = accMenu

        // Support / Donate menu
        let supportMenuItem = NSMenuItem()
        mainMenu.addItem(supportMenuItem)
        let supportMenu = NSMenu(title: l10n.menuSupport)
        let donateItem = NSMenuItem(title: l10n.menuDonate, action: #selector(openDonate), keyEquivalent: "")
        donateItem.target = self
        supportMenu.addItem(donateItem)

        let webItem = NSMenuItem(title: l10n.menuWebsite, action: #selector(openWebsite), keyEquivalent: "")
        webItem.target = self
        supportMenu.addItem(webItem)
        supportMenuItem.submenu = supportMenu

        NSApp.mainMenu = mainMenu
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
