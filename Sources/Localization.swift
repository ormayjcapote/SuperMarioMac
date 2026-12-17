import Cocoa
import Foundation

enum AppLanguage: String {
    case es
    case en
}

final class L10n {
    static let shared = L10n()
    static let paypalEmail = "ormayjcapote@gmail.com"
    static var paypalURL: URL {
        URL(string: "https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&currency_code=USD")!
    }
    static var websiteURL: URL {
        URL(string: "https://ormayjcapote.github.io/SuperMarioMac/")!
    }

    private let defaultsKey = "SuperMarioMac.language"

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: defaultsKey)
            NotificationCenter.default.post(name: .languageDidChange, object: nil)
        }
    }

    private init() {
        if let saved = UserDefaults.standard.string(forKey: defaultsKey),
           let lang = AppLanguage(rawValue: saved) {
            self.language = lang
        } else {
            let preferred = Locale.preferredLanguages.first ?? "es"
            self.language = preferred.lowercased().hasPrefix("en") ? .en : .es
        }
    }

    func toggle() {
        language = (language == .es) ? .en : .es
    }

    func openPayPalDonation() {
        NSWorkspace.shared.open(Self.paypalURL)
    }

    func openWebsite() {
        NSWorkspace.shared.open(Self.websiteURL)
    }

    // MARK: - Strings
    var windowTitle: String {
        language == .es ? "Super Mario Mac — 5 Niveles" : "Super Mario Mac — 5 Levels"
    }

    var scoreLabel: String { language == .es ? "PUNTOS" : "SCORE" }
    var coinsLabel: String { language == .es ? "MONEDAS" : "COINS" }
    var levelLabel: String { language == .es ? "NIVEL" : "LEVEL" }
    var livesLabel: String { language == .es ? "VIDAS" : "LIVES" }
    var timeLabel: String  { language == .es ? "TIEMPO" : "TIME" }

    var titleSubtitle: String {
        language == .es ? "Aventura Clásica de 5 Niveles" : "Classic 5-Level Platformer Adventure"
    }

    var pressStart: String {
        language == .es ? "Presiona ENTER o ESPACIO para empezar" : "Press ENTER or SPACE to start"
    }

    var controlsHint: String {
        language == .es
            ? "Mover: ← → o A/D  |  Saltar: ESPACIO / ↑ / W  |  Pausa: P  |  Reiniciar: R  |  Idioma: L"
            : "Move: ← → or A/D  |  Jump: SPACE / ↑ / W  |  Pause: P  |  Restart: R  |  Language: L"
    }

    var languageButtonTitle: String {
        language == .es ? "🌐 Idioma: Español (L)" : "🌐 Language: English (L)"
    }

    var websiteButtonTitle: String {
        language == .es ? "🔗 Sitio Web" : "🔗 Website"
    }

    var donateButtonTitle: String {
        language == .es ? "💛 Donar con PayPal (\(Self.paypalEmail))" : "💛 Donate via PayPal (\(Self.paypalEmail))"
    }

    func levelIntroTitle(_ n: Int) -> String {
        language == .es ? "NIVEL \(n) DE 5" : "LEVEL \(n) OF 5"
    }

    func livesRemaining(_ n: Int) -> String {
        language == .es ? "Vidas restantes: \(n)" : "Lives remaining: \(n)"
    }

    var pauseTitle: String { language == .es ? "PAUSA" : "PAUSED" }
    var pauseHint: String {
        language == .es ? "Presiona P o ESC para continuar" : "Press P or ESC to resume"
    }

    func levelClearTitle(_ n: Int) -> String {
        language == .es ? "¡NIVEL \(n) COMPLETADO!" : "LEVEL \(n) CLEAR!"
    }

    func timeBonusText(_ bonus: Int) -> String {
        language == .es ? "Bono de tiempo: +\(bonus) pts" : "Time bonus: +\(bonus) pts"
    }

    func nextLevelHint(_ n: Int) -> String {
        if n < 5 {
            return language == .es ? "Preparando siguiente nivel..." : "Loading next level..."
        }
        return language == .es ? "¡Has vencido el Castillo de Lava!" : "You conquered the Lava Castle!"
    }

    var victoryTitle: String { language == .es ? "¡VICTORIA!" : "VICTORY!" }
    func victorySubtitle(_ score: Int) -> String {
        language == .es
            ? "Completaste los 5 niveles — Puntuación: \(score)"
            : "You completed all 5 levels — Score: \(score)"
    }

    var playAgainHint: String {
        language == .es ? "Presiona ENTER o ESPACIO para volver a jugar" : "Press ENTER or SPACE to play again"
    }

    var gameOverTitle: String { "GAME OVER" }
    func gameOverSubtitle(_ score: Int) -> String {
        language == .es ? "Puntuación final: \(score)" : "Final score: \(score)"
    }

    var tryAgainHint: String {
        language == .es ? "Presiona ENTER o ESPACIO para intentarlo de nuevo" : "Press ENTER or SPACE to try again"
    }

    func bossHitText(_ hp: Int) -> String {
        language == .es ? "GOLPE! HP:\(hp)" : "HIT! HP:\(hp)"
    }

    func levelName(for number: Int) -> String {
        switch number {
        case 1: return language == .es ? "Pradera Verde" : "Green Meadow"
        case 2: return language == .es ? "Caverna Subterránea" : "Underground Cavern"
        case 3: return language == .es ? "Desierto Dorado" : "Golden Desert"
        case 4: return language == .es ? "Cumbre Helada" : "Frozen Summit"
        case 5: return language == .es ? "Castillo de Lava" : "Lava Castle"
        default: return ""
        }
    }

    var menuQuit: String { language == .es ? "Salir de Super Mario Mac" : "Quit Super Mario Mac" }
    var menuLanguage: String { language == .es ? "Idioma" : "Language" }
    var menuSupport: String { language == .es ? "Apoyar" : "Support" }
    var menuDonate: String {
        language == .es ? "Donar con PayPal (\(Self.paypalEmail))" : "Donate via PayPal (\(Self.paypalEmail))"
    }

    var menuWebsite: String {
        language == .es ? "Visitar Sitio Web Oficial" : "Visit Official Website"
    }

    var menuAccessibility: String { language == .es ? "Accesibilidad" : "Accessibility" }
    var menuHighContrast: String { language == .es ? "Modo Alto Contraste (H)" : "High Contrast Mode (H)" }
    var menuAssistMode: String { language == .es ? "Modo Asistido / Velocidad 75% (G)" : "Assist Mode / 75% Speed (G)" }
    var menuVoiceAnnouncements: String { language == .es ? "Anuncios de Voz (V)" : "Voice Announcements (V)" }
}

final class AccessibilitySettings {
    static let shared = AccessibilitySettings()

    var highContrast: Bool {
        didSet {
            UserDefaults.standard.set(highContrast, forKey: "SuperMarioMac.highContrast")
            NotificationCenter.default.post(name: .accessibilityDidChange, object: nil)
        }
    }

    var assistMode: Bool {
        didSet {
            UserDefaults.standard.set(assistMode, forKey: "SuperMarioMac.assistMode")
            NotificationCenter.default.post(name: .accessibilityDidChange, object: nil)
        }
    }

    var voiceAnnouncements: Bool {
        didSet {
            UserDefaults.standard.set(voiceAnnouncements, forKey: "SuperMarioMac.voiceAnnouncements")
            NotificationCenter.default.post(name: .accessibilityDidChange, object: nil)
        }
    }

    private let synth = NSSpeechSynthesizer()

    private init() {
        highContrast = UserDefaults.standard.bool(forKey: "SuperMarioMac.highContrast")
        assistMode = UserDefaults.standard.bool(forKey: "SuperMarioMac.assistMode")
        voiceAnnouncements = UserDefaults.standard.bool(forKey: "SuperMarioMac.voiceAnnouncements")
    }

    func announce(_ text: String) {
        if let app = NSApp {
            NSAccessibility.post(
                element: app as Any,
                notification: .announcementRequested,
                userInfo: [
                    .announcement: text,
                    .priority: NSAccessibilityPriorityLevel.high.rawValue
                ]
            )
        }
        if voiceAnnouncements {
            synth.stopSpeaking()
            synth.startSpeaking(text)
        }
    }
}

extension Notification.Name {
    static let languageDidChange = Notification.Name("SuperMarioMac.languageDidChange")
    static let accessibilityDidChange = Notification.Name("SuperMarioMac.accessibilityDidChange")
}
