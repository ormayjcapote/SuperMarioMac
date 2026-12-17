import Cocoa
import SpriteKit

private enum GameState {
    case title
    case levelIntro
    case playing
    case paused
    case levelClear
    case gameOver
    case victory
}

private enum TileKind {
    case ground
    case brick
    case questionCoin
    case questionMushroom
    case usedBlock
    case pipeTop
    case pipeBody
    case lava
}

private final class TileEntity {
    var kind: TileKind
    let col: Int
    let row: Int
    let node: SKSpriteNode
    var isSolid: Bool { kind != .lava }
    var baseY: CGFloat

    init(kind: TileKind, col: Int, row: Int, node: SKSpriteNode) {
        self.kind = kind
        self.col = col
        self.row = row
        self.node = node
        self.baseY = node.position.y
    }
}

private final class MovingPlatformEntity {
    let node: SKSpriteNode
    let startPos: CGPoint
    let endPos: CGPoint
    let speed: CGFloat
    var progress: CGFloat = 0
    var direction: CGFloat = 1
    var lastPos: CGPoint
    var delta: CGPoint = .zero
    var rect: CGRect {
        let s = node.size
        return CGRect(x: node.position.x - s.width / 2, y: node.position.y - s.height / 2, width: s.width, height: s.height)
    }

    init(node: SKSpriteNode, startPos: CGPoint, endPos: CGPoint, speed: CGFloat) {
        self.node = node
        self.startPos = startPos
        self.endPos = endPos
        self.speed = speed
        self.lastPos = startPos
    }
}

private enum EnemyKind {
    case goomba
    case koopa
    case boss
}

private final class EnemyEntity {
    let kind: EnemyKind
    let node: SKSpriteNode
    var vx: CGFloat
    var vy: CGFloat = 0
    var hp: Int
    var alive: Bool = true
    var animTimer: CGFloat = 0
    var animFrame: Int = 0
    var hurtFlash: CGFloat = 0
    var size: CGSize

    var rect: CGRect {
        CGRect(x: node.position.x - size.width / 2, y: node.position.y - size.height / 2, width: size.width, height: size.height)
    }

    init(kind: EnemyKind, node: SKSpriteNode, vx: CGFloat, hp: Int, size: CGSize) {
        self.kind = kind
        self.node = node
        self.vx = vx
        self.hp = hp
        self.size = size
    }
}

private final class MushroomEntity {
    let node: SKSpriteNode
    var vx: CGFloat = 110
    var vy: CGFloat = 0
    var collected: Bool = false
    let size = CGSize(width: 32, height: 32)

    var rect: CGRect {
        CGRect(x: node.position.x - size.width / 2, y: node.position.y - size.height / 2, width: size.width, height: size.height)
    }

    init(node: SKSpriteNode) {
        self.node = node
    }
}

final class GameScene: SKScene {
    private let tileSize: CGFloat = 40
    private var state: GameState = .title

    // Level state
    private var currentLevelIndex: Int = 0
    private var currentLevel: LevelDefinition { LevelCatalog.allLevels[currentLevelIndex] }
    private var levelWidthPx: CGFloat = 0
    private var levelHeightPx: CGFloat = 0
    private var tiles: [String: TileEntity] = [:]
    private var movingPlatforms: [MovingPlatformEntity] = []
    private var coins: [SKSpriteNode] = []
    private var enemies: [EnemyEntity] = []
    private var mushrooms: [MushroomEntity] = []
    private var flagRect: CGRect = .zero
    private var spawnPoint: CGPoint = .zero

    // Player state
    private var playerNode: SKSpriteNode!
    private var playerVx: CGFloat = 0
    private var playerVy: CGFloat = 0
    private var playerOnGround: Bool = false
    private var playerFacingRight: Bool = true
    private var playerIsBig: Bool = false
    private var playerInvincibleTimer: CGFloat = 0
    private var playerAnimTimer: CGFloat = 0
    private var playerAnimFrame: Int = 0
    private var coyoteTimer: CGFloat = 0
    private var jumpBufferTimer: CGFloat = 0

    // Stats
    private var score: Int = 0
    private var coinCount: Int = 0
    private var lives: Int = 3
    private var timeRemaining: CGFloat = 300

    // Input
    private var keysDown: Set<UInt16> = []
    private var lastUpdateTime: TimeInterval = 0
    private var stateTimer: CGFloat = 0

    // World & Camera & HUD
    private let worldNode = SKNode()
    private let cameraNode = SKCameraNode()
    private let hudNode = SKNode()
    private var overlayNode = SKNode()

    private var scoreLabel: SKLabelNode!
    private var coinsLabel: SKLabelNode!
    private var levelLabel: SKLabelNode!
    private var livesLabel: SKLabelNode!
    private var timeLabel: SKLabelNode!

    override func didMove(to view: SKView) {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        addChild(worldNode)
        camera = cameraNode
        addChild(cameraNode)
        cameraNode.addChild(hudNode)
        cameraNode.addChild(overlayNode)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleLanguageChanged),
            name: .languageDidChange,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAccessibilityChanged),
            name: .accessibilityDidChange,
            object: nil
        )

        setupHUD()
        showTitleScreen()
    }

    @objc private func handleAccessibilityChanged() {
        backgroundColor = AccessibilitySettings.shared.highContrast
            ? NSColor(red: 0.05, green: 0.05, blue: 0.08, alpha: 1.0)
            : currentLevel.theme.skyColor
        updateHUD()
    }

    @objc private func handleLanguageChanged() {
        updateHUD()
        refreshCurrentOverlay()
    }

    private func refreshCurrentOverlay() {
        let l10n = L10n.shared
        switch state {
        case .title:
            showBanner(
                title: "SUPER MARIO MAC",
                subtitle: l10n.titleSubtitle,
                hint: l10n.pressStart,
                accent: NSColor(red: 1.0, green: 0.84, blue: 0.16, alpha: 1.0),
                showActionButtons: true
            )
        case .paused:
            showBanner(
                title: l10n.pauseTitle,
                subtitle: "\(l10n.levelLabel) \(currentLevel.number): \(l10n.levelName(for: currentLevel.number))",
                hint: l10n.pauseHint,
                showActionButtons: true
            )
        case .levelIntro:
            showBanner(
                title: l10n.levelIntroTitle(currentLevel.number),
                subtitle: l10n.levelName(for: currentLevel.number),
                hint: l10n.livesRemaining(lives),
                accent: NSColor(red: 0.45, green: 0.90, blue: 1.0, alpha: 1.0),
                showActionButtons: false
            )
        case .gameOver:
            showBanner(
                title: l10n.gameOverTitle,
                subtitle: l10n.gameOverSubtitle(score),
                hint: l10n.tryAgainHint,
                accent: NSColor(red: 1.0, green: 0.30, blue: 0.28, alpha: 1.0),
                showActionButtons: true
            )
        case .victory:
            showBanner(
                title: l10n.victoryTitle,
                subtitle: l10n.victorySubtitle(score),
                hint: l10n.playAgainHint,
                accent: NSColor(red: 0.35, green: 0.98, blue: 0.45, alpha: 1.0),
                showActionButtons: true
            )
        default:
            break
        }
    }

    // MARK: - HUD
    private func setupHUD() {
        hudNode.removeAllChildren()
        let topY = size.height / 2 - 28
        let bar = SKShapeNode(rectOf: CGSize(width: size.width, height: 46))
        bar.fillColor = NSColor(red: 0.05, green: 0.05, blue: 0.09, alpha: 0.72)
        bar.strokeColor = .clear
        bar.position = CGPoint(x: 0, y: size.height / 2 - 23)
        bar.zPosition = 90
        hudNode.addChild(bar)

        func makeLabel(x: CGFloat, align: SKLabelHorizontalAlignmentMode) -> SKLabelNode {
            let lbl = SKLabelNode(fontNamed: "Menlo-Bold")
            lbl.fontSize = 15
            lbl.fontColor = .white
            lbl.horizontalAlignmentMode = align
            lbl.verticalAlignmentMode = .center
            lbl.position = CGPoint(x: x, y: topY)
            lbl.zPosition = 100
            hudNode.addChild(lbl)
            return lbl
        }

        let halfW = size.width / 2
        scoreLabel = makeLabel(x: -halfW + 18, align: .left)
        coinsLabel = makeLabel(x: -halfW + 190, align: .left)
        levelLabel = makeLabel(x: 0, align: .center)
        livesLabel = makeLabel(x: halfW - 165, align: .right)
        timeLabel  = makeLabel(x: halfW - 18, align: .right)
        updateHUD()
    }

    private func updateHUD() {
        let l10n = L10n.shared
        scoreLabel.text = String(format: "\(l10n.scoreLabel) %06d", score)
        coinsLabel.text = "\(l10n.coinsLabel) x\(coinCount)"
        levelLabel.text = "\(l10n.levelLabel) \(currentLevel.number)/5: \(l10n.levelName(for: currentLevel.number).uppercased())"
        livesLabel.text = "\(l10n.livesLabel) x\(lives)"
        timeLabel.text  = "\(l10n.timeLabel) \(max(0, Int(ceil(timeRemaining))))"
    }

    // MARK: - Overlays
    private func clearOverlay() {
        overlayNode.removeAllChildren()
    }

    private func showBanner(
        title: String,
        subtitle: String,
        hint: String,
        accent: NSColor = .systemYellow,
        showActionButtons: Bool = false
    ) {
        clearOverlay()
        let l10n = L10n.shared
        AccessibilitySettings.shared.announce("\(title). \(subtitle)")

        let bg = SKShapeNode(rectOf: CGSize(width: size.width, height: size.height))
        bg.fillColor = NSColor(red: 0.04, green: 0.05, blue: 0.10, alpha: 0.80)
        bg.strokeColor = .clear
        bg.zPosition = 150
        overlayNode.addChild(bg)

        let titleLbl = SKLabelNode(fontNamed: "Menlo-Bold")
        titleLbl.text = title
        titleLbl.fontSize = 42
        titleLbl.fontColor = accent
        titleLbl.position = CGPoint(x: 0, y: 95)
        titleLbl.zPosition = 160
        overlayNode.addChild(titleLbl)

        let subLbl = SKLabelNode(fontNamed: "Menlo-Bold")
        subLbl.text = subtitle
        subLbl.fontSize = 20
        subLbl.fontColor = .white
        subLbl.position = CGPoint(x: 0, y: 40)
        subLbl.zPosition = 160
        overlayNode.addChild(subLbl)

        let hintLbl = SKLabelNode(fontNamed: "Menlo")
        hintLbl.text = hint
        hintLbl.fontSize = 15
        hintLbl.fontColor = NSColor(white: 0.88, alpha: 1.0)
        hintLbl.position = CGPoint(x: 0, y: -10)
        hintLbl.zPosition = 160
        overlayNode.addChild(hintLbl)

        if showActionButtons {
            // Language toggle button (left)
            let langBtn = SKShapeNode(rectOf: CGSize(width: 245, height: 38), cornerRadius: 8)
            langBtn.name = "btn_language"
            langBtn.fillColor = NSColor(red: 0.16, green: 0.34, blue: 0.68, alpha: 0.95)
            langBtn.strokeColor = NSColor(white: 1.0, alpha: 0.4)
            langBtn.lineWidth = 1.5
            langBtn.position = CGPoint(x: -98, y: -70)
            langBtn.zPosition = 165
            overlayNode.addChild(langBtn)

            let langLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            langLbl.name = "btn_language"
            langLbl.text = l10n.languageButtonTitle
            langLbl.fontSize = 13
            langLbl.fontColor = .white
            langLbl.verticalAlignmentMode = .center
            langLbl.zPosition = 166
            langBtn.addChild(langLbl)

            // Website button (right)
            let webBtn = SKShapeNode(rectOf: CGSize(width: 180, height: 38), cornerRadius: 8)
            webBtn.name = "btn_website"
            webBtn.fillColor = NSColor(red: 0.16, green: 0.56, blue: 0.34, alpha: 0.95)
            webBtn.strokeColor = NSColor(white: 1.0, alpha: 0.4)
            webBtn.lineWidth = 1.5
            webBtn.position = CGPoint(x: 130, y: -70)
            webBtn.zPosition = 165
            overlayNode.addChild(webBtn)

            let webLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            webLbl.name = "btn_website"
            webLbl.text = l10n.websiteButtonTitle
            webLbl.fontSize = 13
            webLbl.fontColor = .white
            webLbl.verticalAlignmentMode = .center
            webLbl.zPosition = 166
            webBtn.addChild(webLbl)

            // PayPal Donation button
            let donateBtn = SKShapeNode(rectOf: CGSize(width: 440, height: 40), cornerRadius: 8)
            donateBtn.name = "btn_donate"
            donateBtn.fillColor = NSColor(red: 0.96, green: 0.72, blue: 0.12, alpha: 0.96)
            donateBtn.strokeColor = NSColor(red: 1.0, green: 0.92, blue: 0.55, alpha: 0.9)
            donateBtn.lineWidth = 1.5
            donateBtn.position = CGPoint(x: 0, y: -124)
            donateBtn.zPosition = 165
            overlayNode.addChild(donateBtn)

            let donateLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            donateLbl.name = "btn_donate"
            donateLbl.text = l10n.donateButtonTitle
            donateLbl.fontSize = 14
            donateLbl.fontColor = NSColor(red: 0.10, green: 0.08, blue: 0.04, alpha: 1.0)
            donateLbl.verticalAlignmentMode = .center
            donateLbl.zPosition = 166
            donateBtn.addChild(donateLbl)
        }

        let controlsLbl = SKLabelNode(fontNamed: "Menlo")
        controlsLbl.text = l10n.controlsHint
        controlsLbl.fontSize = 12
        controlsLbl.fontColor = NSColor(white: 0.65, alpha: 1.0)
        controlsLbl.position = CGPoint(x: 0, y: -185)
        controlsLbl.zPosition = 160
        overlayNode.addChild(controlsLbl)
    }

    private func showTitleScreen() {
        state = .title
        currentLevelIndex = 0
        score = 0
        coinCount = 0
        lives = 3
        playerIsBig = false
        loadLevel(index: 0, resetState: false)
        refreshCurrentOverlay()
    }

    private func startLevelIntro() {
        state = .levelIntro
        stateTimer = 1.6
        loadLevel(index: currentLevelIndex, resetState: false)
        refreshCurrentOverlay()
    }

    // MARK: - Level Loading
    private func tileKey(_ col: Int, _ row: Int) -> String { "\(col),\(row)" }

    private func loadLevel(index: Int, resetState: Bool = true) {
        currentLevelIndex = index
        let def = currentLevel
        backgroundColor = AccessibilitySettings.shared.highContrast
            ? NSColor(red: 0.05, green: 0.05, blue: 0.08, alpha: 1.0)
            : def.theme.skyColor

        worldNode.removeAllChildren()
        tiles.removeAll()
        movingPlatforms.removeAll()
        coins.removeAll()
        enemies.removeAll()
        mushrooms.removeAll()
        flagRect = .zero

        let rowCount = def.rows.count
        let colCount = def.rows.first?.count ?? 0
        levelWidthPx = CGFloat(colCount) * tileSize
        levelHeightPx = CGFloat(rowCount) * tileSize
        timeRemaining = CGFloat(def.timeLimit)

        // Decorative clouds for outdoor levels
        if def.theme == .meadow || def.theme == .desert || def.theme == .ice {
            let cloudTex = SpriteFactory.shared.cloudTexture()
            for i in 0..<(colCount / 10) {
                let cloud = SKSpriteNode(texture: cloudTex, size: CGSize(width: 96, height: 48))
                cloud.position = CGPoint(
                    x: CGFloat(i * 10 + 4) * tileSize,
                    y: levelHeightPx - CGFloat((i % 3) * 45 + 75)
                )
                cloud.alpha = 0.85
                cloud.zPosition = -10
                worldNode.addChild(cloud)
            }
        }

        // Parse ASCII map
        for (rIdx, rowStr) in def.rows.enumerated() {
            let row = rowCount - 1 - rIdx // 0 at bottom
            for (col, ch) in rowStr.enumerated() {
                let cx = CGFloat(col) * tileSize + tileSize / 2
                let cy = CGFloat(row) * tileSize + tileSize / 2

                switch ch {
                case "#":
                    addTile(.ground, col: col, row: row, tex: SpriteFactory.shared.groundTexture(theme: def.theme))
                case "B":
                    addTile(.brick, col: col, row: row, tex: SpriteFactory.shared.brickTexture(theme: def.theme))
                case "?":
                    addTile(.questionCoin, col: col, row: row, tex: SpriteFactory.shared.questionBlockTexture(used: false))
                case "M":
                    addTile(.questionMushroom, col: col, row: row, tex: SpriteFactory.shared.questionBlockTexture(used: false))
                case "T":
                    addTile(.pipeTop, col: col, row: row, tex: SpriteFactory.shared.pipeTexture(isTop: true))
                case "P":
                    addTile(.pipeBody, col: col, row: row, tex: SpriteFactory.shared.pipeTexture(isTop: false))
                case "L":
                    addTile(.lava, col: col, row: row, tex: SpriteFactory.shared.lavaTexture())
                case "C":
                    let coin = SKSpriteNode(texture: SpriteFactory.shared.coinTexture(), size: CGSize(width: 24, height: 28))
                    coin.position = CGPoint(x: cx, y: cy)
                    coin.zPosition = 5
                    worldNode.addChild(coin)
                    coins.append(coin)
                case "S":
                    spawnPoint = CGPoint(x: cx, y: cy + 8)
                case "G":
                    spawnEnemy(.goomba, at: CGPoint(x: cx, y: cy))
                case "K":
                    spawnEnemy(.koopa, at: CGPoint(x: cx, y: cy + 4))
                case "W":
                    spawnEnemy(.boss, at: CGPoint(x: cx, y: cy + 16))
                case "F":
                    buildFlagpole(at: CGPoint(x: cx, y: cy))
                default:
                    break
                }
            }
        }

        // Moving platforms
        for spec in def.movingPlatforms {
            let w = CGFloat(spec.widthTiles) * tileSize
            let h: CGFloat = 18
            let node = SKSpriteNode(texture: SpriteFactory.shared.platformTexture(), size: CGSize(width: w, height: h))
            let startPos = CGPoint(
                x: CGFloat(spec.startCol) * tileSize + w / 2,
                y: CGFloat(spec.startRow) * tileSize + tileSize / 2
            )
            let endPos = CGPoint(
                x: startPos.x + spec.dxTiles * tileSize,
                y: startPos.y + spec.dyTiles * tileSize
            )
            node.position = startPos
            node.zPosition = 4
            worldNode.addChild(node)
            movingPlatforms.append(MovingPlatformEntity(node: node, startPos: startPos, endPos: endPos, speed: spec.speed))
        }

        // Player
        let pSize = playerSize()
        playerNode = SKSpriteNode(texture: SpriteFactory.shared.playerTexture(big: playerIsBig, frame: 0), size: pSize)
        playerNode.position = spawnPoint
        playerNode.zPosition = 20
        worldNode.addChild(playerNode)

        playerVx = 0
        playerVy = 0
        playerOnGround = false
        playerFacingRight = true
        playerInvincibleTimer = 0
        coyoteTimer = 0
        jumpBufferTimer = 0

        updateCamera()
        updateHUD()
        if resetState {
            clearOverlay()
            state = .playing
        }
    }

    private func addTile(_ kind: TileKind, col: Int, row: Int, tex: SKTexture) {
        let node = SKSpriteNode(texture: tex, size: CGSize(width: tileSize, height: tileSize))
        node.position = CGPoint(x: CGFloat(col) * tileSize + tileSize / 2, y: CGFloat(row) * tileSize + tileSize / 2)
        node.zPosition = kind == .lava ? 6 : 2
        worldNode.addChild(node)
        tiles[tileKey(col, row)] = TileEntity(kind: kind, col: col, row: row, node: node)
    }

    private func spawnEnemy(_ kind: EnemyKind, at pos: CGPoint) {
        let tex: SKTexture
        let size: CGSize
        let speed: CGFloat
        let hp: Int

        switch kind {
        case .goomba:
            tex = SpriteFactory.shared.goombaTexture(frame: 0)
            size = CGSize(width: 34, height: 34)
            speed = -75
            hp = 1
        case .koopa:
            tex = SpriteFactory.shared.koopaTexture(frame: 0)
            size = CGSize(width: 34, height: 42)
            speed = -105
            hp = 1
        case .boss:
            tex = SpriteFactory.shared.bossTexture(frame: 0)
            size = CGSize(width: 68, height: 68)
            speed = -90
            hp = 3
        }

        let node = SKSpriteNode(texture: tex, size: size)
        node.position = pos
        node.zPosition = 15
        worldNode.addChild(node)
        enemies.append(EnemyEntity(kind: kind, node: node, vx: speed, hp: hp, size: size))
    }

    private func buildFlagpole(at baseCenter: CGPoint) {
        let poleHeight: CGFloat = tileSize * 6.5
        let pole = SKSpriteNode(color: NSColor(white: 0.92, alpha: 1.0), size: CGSize(width: 8, height: poleHeight))
        pole.position = CGPoint(x: baseCenter.x, y: baseCenter.y + poleHeight / 2 - tileSize / 2)
        pole.zPosition = 5
        worldNode.addChild(pole)

        let knob = SKShapeNode(circleOfRadius: 8)
        knob.fillColor = NSColor(red: 1.0, green: 0.86, blue: 0.14, alpha: 1.0)
        knob.strokeColor = .clear
        knob.position = CGPoint(x: baseCenter.x, y: pole.position.y + poleHeight / 2 + 4)
        knob.zPosition = 6
        worldNode.addChild(knob)

        let flag = SKSpriteNode(texture: SpriteFactory.shared.flagTexture(), size: CGSize(width: 44, height: 30))
        flag.position = CGPoint(x: baseCenter.x + 24, y: pole.position.y + poleHeight / 2 - 18)
        flag.zPosition = 6
        worldNode.addChild(flag)

        flagRect = CGRect(x: baseCenter.x - 16, y: baseCenter.y - tileSize / 2, width: 32, height: poleHeight)
    }

    // MARK: - Player Helpers
    private func playerSize() -> CGSize {
        return playerIsBig ? CGSize(width: 30, height: 50) : CGSize(width: 28, height: 34)
    }

    private func playerRect() -> CGRect {
        let s = playerSize()
        return CGRect(x: playerNode.position.x - s.width / 2, y: playerNode.position.y - s.height / 2, width: s.width, height: s.height)
    }

    private func setPlayerBig(_ big: Bool) {
        guard playerIsBig != big else { return }
        let oldH = playerSize().height
        playerIsBig = big
        let newSize = playerSize()
        playerNode.size = newSize
        playerNode.position.y += (newSize.height - oldH) / 2
        playerNode.texture = SpriteFactory.shared.playerTexture(big: playerIsBig, frame: playerAnimFrame)
    }

    // MARK: - Input
    override func mouseDown(with event: NSEvent) {
        let loc = event.location(in: overlayNode)
        let hitNodes = overlayNode.nodes(at: loc)
        for node in hitNodes {
            if node.name == "btn_language" {
                L10n.shared.toggle()
                return
            } else if node.name == "btn_website" {
                L10n.shared.openWebsite()
                return
            } else if node.name == "btn_donate" {
                L10n.shared.openPayPalDonation()
                return
            }
        }
    }

    override func keyDown(with event: NSEvent) {
        let code = event.keyCode
        keysDown.insert(code)

        // Language toggle: L (37)
        if code == 37 {
            L10n.shared.toggle()
            return
        }
        // Accessibility shortcuts: H (4) High Contrast, G (5) Assist Mode, V (9) Voice
        if code == 4 {
            AccessibilitySettings.shared.highContrast.toggle()
            return
        }
        if code == 5 {
            AccessibilitySettings.shared.assistMode.toggle()
            return
        }
        if code == 9 {
            AccessibilitySettings.shared.voiceAnnouncements.toggle()
            return
        }

        // Space (49), Return (36)
        if state == .title && (code == 36 || code == 49) {
            startLevelIntro()
            return
        }
        if (state == .gameOver || state == .victory) && (code == 36 || code == 49) {
            showTitleScreen()
            return
        }
        // Pause: P (35) or Escape (53)
        if (code == 35 || code == 53) && (state == .playing || state == .paused) {
            if state == .playing {
                state = .paused
                refreshCurrentOverlay()
            } else {
                state = .playing
                clearOverlay()
            }
            return
        }
        // Restart level: R (15)
        if code == 15 && state == .playing {
            loadLevel(index: currentLevelIndex, resetState: true)
            return
        }
        // Jump buffer: Space (49), Up (126), W (13)
        if state == .playing && (code == 49 || code == 126 || code == 13) {
            jumpBufferTimer = 0.14
        }
    }

    override func keyUp(with event: NSEvent) {
        let code = event.keyCode
        keysDown.remove(code)
        // Variable jump height: cut upward velocity if jump key released early
        if (code == 49 || code == 126 || code == 13) && playerVy > 260 {
            playerVy *= 0.55
        }
    }

    // MARK: - Main Loop
    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        let rawDt = CGFloat(currentTime - lastUpdateTime)
        lastUpdateTime = currentTime
        let baseDt = min(rawDt, 1.0 / 30.0)
        let dt = AccessibilitySettings.shared.assistMode ? baseDt * 0.75 : baseDt

        switch state {
        case .levelIntro:
            stateTimer -= dt
            if stateTimer <= 0 {
                clearOverlay()
                state = .playing
            }
        case .levelClear:
            stateTimer -= dt
            if stateTimer <= 0 {
                if currentLevelIndex + 1 < LevelCatalog.allLevels.count {
                    currentLevelIndex += 1
                    startLevelIntro()
                } else {
                    state = .victory
                    refreshCurrentOverlay()
                }
            }
        case .playing:
            stepGameplay(dt: dt)
        default:
            break
        }
    }

    private func stepGameplay(dt: CGFloat) {
        // Timer
        timeRemaining -= dt
        if timeRemaining <= 0 {
            handlePlayerDeath()
            return
        }

        // Update moving platforms
        for p in movingPlatforms {
            p.lastPos = p.node.position
            let dx = p.endPos.x - p.startPos.x
            let dy = p.endPos.y - p.startPos.y
            let dist = max(1, hypot(dx, dy))
            p.progress += (p.speed / dist) * dt * p.direction
            if p.progress >= 1 {
                p.progress = 1
                p.direction = -1
            } else if p.progress <= 0 {
                p.progress = 0
                p.direction = 1
            }
            p.node.position = CGPoint(
                x: p.startPos.x + dx * p.progress,
                y: p.startPos.y + dy * p.progress
            )
            p.delta = CGPoint(x: p.node.position.x - p.lastPos.x, y: p.node.position.y - p.lastPos.y)
        }

        updatePlayer(dt: dt)
        updateMushrooms(dt: dt)
        updateEnemies(dt: dt)
        checkCoinsAndHazards()
        updateCamera()
        updateHUD()
    }

    // MARK: - Player Physics
    private func updatePlayer(dt: CGFloat) {
        let leftPressed = keysDown.contains(123) || keysDown.contains(0)  // Left / A
        let rightPressed = keysDown.contains(124) || keysDown.contains(2) // Right / D

        let maxSpeed: CGFloat = 250
        let accel: CGFloat = currentLevel.slippery ? 520 : 1400
        let friction: CGFloat = currentLevel.slippery ? 280 : 1500

        if leftPressed && !rightPressed {
            playerVx = max(-maxSpeed, playerVx - accel * dt)
            playerFacingRight = false
        } else if rightPressed && !leftPressed {
            playerVx = min(maxSpeed, playerVx + accel * dt)
            playerFacingRight = true
        } else {
            if abs(playerVx) <= friction * dt {
                playerVx = 0
            } else {
                playerVx -= (playerVx > 0 ? 1 : -1) * friction * dt
            }
        }

        if playerOnGround {
            coyoteTimer = 0.10
        } else {
            coyoteTimer = max(0, coyoteTimer - dt)
        }
        jumpBufferTimer = max(0, jumpBufferTimer - dt)

        if jumpBufferTimer > 0 && coyoteTimer > 0 {
            playerVy = 605
            playerOnGround = false
            coyoteTimer = 0
            jumpBufferTimer = 0
            SoundEngine.shared.playJump()
        }

        // Gravity
        let gravity: CGFloat = 1520
        playerVy = max(-780, playerVy - gravity * dt)

        // Move X
        playerNode.position.x += playerVx * dt
        playerNode.position.x = max(playerSize().width / 2, min(levelWidthPx - playerSize().width / 2, playerNode.position.x))
        resolvePlayerHorizontalTiles()

        // Move Y
        let prevBottom = playerRect().minY
        playerNode.position.y += playerVy * dt
        playerOnGround = false
        resolvePlayerVerticalTiles()
        resolvePlayerMovingPlatforms(prevBottom: prevBottom)

        // Invincibility blink (steady alpha in assist/reduced-motion mode)
        if playerInvincibleTimer > 0 {
            playerInvincibleTimer -= dt
            if AccessibilitySettings.shared.assistMode {
                playerNode.alpha = 0.65
            } else {
                playerNode.alpha = (Int(playerInvincibleTimer * 16) % 2 == 0) ? 0.35 : 1.0
            }
        } else {
            playerNode.alpha = 1.0
        }

        // Animation
        playerNode.xScale = playerFacingRight ? 1 : -1
        if abs(playerVx) > 20 && playerOnGround {
            playerAnimTimer += dt
            if playerAnimTimer > 0.12 {
                playerAnimTimer = 0
                playerAnimFrame = (playerAnimFrame + 1) % 2
                playerNode.texture = SpriteFactory.shared.playerTexture(big: playerIsBig, frame: playerAnimFrame)
            }
        } else {
            playerAnimFrame = 0
            playerNode.texture = SpriteFactory.shared.playerTexture(big: playerIsBig, frame: 0)
        }

        // Fell into pit
        if playerNode.position.y < -60 {
            handlePlayerDeath()
        }
    }

    private func overlappingTileRange(for rect: CGRect) -> (ClosedRange<Int>, ClosedRange<Int>) {
        let minCol = max(0, Int(floor(rect.minX / tileSize)))
        let maxCol = Int(floor((rect.maxX - 0.01) / tileSize))
        let minRow = max(0, Int(floor(rect.minY / tileSize)))
        let maxRow = Int(floor((rect.maxY - 0.01) / tileSize))
        return (minCol...max(minCol, maxCol), minRow...max(minRow, maxRow))
    }

    private func resolvePlayerHorizontalTiles() {
        let rect = playerRect()
        let (cols, rows) = overlappingTileRange(for: rect)
        for col in cols {
            for row in rows {
                guard let tile = tiles[tileKey(col, row)], tile.isSolid else { continue }
                let tRect = CGRect(x: CGFloat(col) * tileSize, y: CGFloat(row) * tileSize, width: tileSize, height: tileSize)
                if rect.intersects(tRect) {
                    if playerVx > 0 {
                        playerNode.position.x = tRect.minX - playerSize().width / 2
                        playerVx = 0
                    } else if playerVx < 0 {
                        playerNode.position.x = tRect.maxX + playerSize().width / 2
                        playerVx = 0
                    }
                    return
                }
            }
        }
    }

    private func resolvePlayerVerticalTiles() {
        let rect = playerRect()
        let (cols, rows) = overlappingTileRange(for: rect)
        for col in cols {
            for row in rows {
                guard let tile = tiles[tileKey(col, row)], tile.isSolid else { continue }
                let tRect = CGRect(x: CGFloat(col) * tileSize, y: CGFloat(row) * tileSize, width: tileSize, height: tileSize)
                if rect.intersects(tRect) {
                    if playerVy <= 0 {
                        playerNode.position.y = tRect.maxY + playerSize().height / 2
                        playerVy = 0
                        playerOnGround = true
                    } else if playerVy > 0 {
                        playerNode.position.y = tRect.minY - playerSize().height / 2
                        playerVy = 0
                        hitBlockFromBelow(tile)
                    }
                    return
                }
            }
        }
    }

    private func resolvePlayerMovingPlatforms(prevBottom: CGFloat) {
        guard playerVy <= 0 else { return }
        let rect = playerRect()
        for p in movingPlatforms {
            let pRect = p.rect
            if rect.maxX > pRect.minX + 4 && rect.minX < pRect.maxX - 4 {
                if prevBottom >= pRect.maxY - 8 && rect.minY <= pRect.maxY + 2 {
                    playerNode.position.y = pRect.maxY + playerSize().height / 2
                    playerNode.position.x += p.delta.x
                    playerVy = 0
                    playerOnGround = true
                    return
                }
            }
        }
    }

    private func hitBlockFromBelow(_ tile: TileEntity) {
        switch tile.kind {
        case .questionCoin:
            tile.kind = .usedBlock
            tile.node.texture = SpriteFactory.shared.questionBlockTexture(used: true)
            bounceTile(tile)
            coinCount += 1
            score += 100
            SoundEngine.shared.playCoin()
            spawnPopupText("+100", at: CGPoint(x: tile.node.position.x, y: tile.node.position.y + 32), color: .systemYellow)
        case .questionMushroom:
            tile.kind = .usedBlock
            tile.node.texture = SpriteFactory.shared.questionBlockTexture(used: true)
            bounceTile(tile)
            SoundEngine.shared.playPowerUp()
            spawnMushroom(above: tile.node.position)
        case .brick:
            if playerIsBig {
                SoundEngine.shared.playBump()
                score += 50
                tiles.removeValue(forKey: tileKey(tile.col, tile.row))
                tile.node.removeFromParent()
            } else {
                SoundEngine.shared.playBump()
                bounceTile(tile)
            }
        default:
            SoundEngine.shared.playBump()
        }
    }

    private func bounceTile(_ tile: TileEntity) {
        let up = SKAction.moveTo(y: tile.baseY + 8, duration: 0.06)
        let down = SKAction.moveTo(y: tile.baseY, duration: 0.08)
        tile.node.run(SKAction.sequence([up, down]))
    }

    private func spawnMushroom(above pos: CGPoint) {
        let node = SKSpriteNode(texture: SpriteFactory.shared.mushroomTexture(), size: CGSize(width: 32, height: 32))
        node.position = CGPoint(x: pos.x, y: pos.y + tileSize)
        node.zPosition = 12
        worldNode.addChild(node)
        mushrooms.append(MushroomEntity(node: node))
    }

    private func spawnPopupText(_ text: String, at pos: CGPoint, color: NSColor) {
        let lbl = SKLabelNode(fontNamed: "Menlo-Bold")
        lbl.text = text
        lbl.fontSize = 14
        lbl.fontColor = color
        lbl.position = pos
        lbl.zPosition = 30
        worldNode.addChild(lbl)
        let action = SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 36, duration: 0.55),
                SKAction.fadeOut(withDuration: 0.55)
            ]),
            SKAction.removeFromParent()
        ])
        lbl.run(action)
    }

    // MARK: - Mushrooms & Enemies
    private func updateMushrooms(dt: CGFloat) {
        let pRect = playerRect()
        for m in mushrooms where !m.collected {
            m.vy = max(-600, m.vy - 1200 * dt)
            m.node.position.x += m.vx * dt
            if collidesSolid(rect: m.rect) {
                m.node.position.x -= m.vx * dt
                m.vx = -m.vx
            }
            m.node.position.y += m.vy * dt
            if let groundY = groundTopBelow(rect: m.rect), m.vy <= 0 {
                m.node.position.y = groundY + m.size.height / 2
                m.vy = 0
            }
            if m.rect.intersects(pRect) {
                m.collected = true
                m.node.removeFromParent()
                setPlayerBig(true)
                score += 1000
                SoundEngine.shared.playPowerUp()
                spawnPopupText("SUPER!", at: playerNode.position, color: .systemGreen)
            }
        }
        mushrooms.removeAll { $0.collected || $0.node.position.y < -100 }
    }

    private func updateEnemies(dt: CGFloat) {
        let pRect = playerRect()
        for e in enemies where e.alive {
            // Only activate when reasonably close to camera
            if abs(e.node.position.x - cameraNode.position.x) > size.width * 0.9 {
                continue
            }

            e.vy = max(-650, e.vy - 1350 * dt)
            e.node.position.x += e.vx * dt
            if collidesSolid(rect: e.rect) || e.node.position.x < tileSize || e.node.position.x > levelWidthPx - tileSize {
                e.node.position.x -= e.vx * dt
                e.vx = -e.vx
            }
            e.node.position.y += e.vy * dt
            if let groundY = groundTopBelow(rect: e.rect), e.vy <= 0 {
                e.node.position.y = groundY + e.size.height / 2
                e.vy = 0
            }

            // Animation
            e.animTimer += dt
            if e.animTimer > 0.18 {
                e.animTimer = 0
                e.animFrame = (e.animFrame + 1) % 2
                switch e.kind {
                case .goomba: e.node.texture = SpriteFactory.shared.goombaTexture(frame: e.animFrame)
                case .koopa:  e.node.texture = SpriteFactory.shared.koopaTexture(frame: e.animFrame)
                case .boss:   e.node.texture = SpriteFactory.shared.bossTexture(frame: e.animFrame)
                }
            }
            e.node.xScale = e.vx < 0 ? 1 : -1

            if e.hurtFlash > 0 {
                e.hurtFlash -= dt
                e.node.color = .red
                e.node.colorBlendFactor = e.hurtFlash > 0 ? 0.6 : 0
            }

            // Player vs Enemy collision
            let eRect = e.rect.insetBy(dx: 3, dy: 3)
            if pRect.intersects(eRect) {
                let isStomp = playerVy < -20 && (pRect.minY >= eRect.midY - 6)
                if isStomp {
                    e.hp -= 1
                    playerVy = e.kind == .boss ? 540 : 420
                    SoundEngine.shared.playStomp()
                    if e.hp <= 0 {
                        e.alive = false
                        e.node.removeFromParent()
                        let pts = e.kind == .boss ? 2000 : (e.kind == .koopa ? 300 : 200)
                        score += pts
                        spawnPopupText("+\(pts)", at: e.node.position, color: .white)
                    } else {
                        e.hurtFlash = 0.4
                        e.vx = (e.vx > 0 ? 1 : -1) * (abs(e.vx) + 30)
                        spawnPopupText(L10n.shared.bossHitText(e.hp), at: CGPoint(x: e.node.position.x, y: e.node.position.y + 42), color: .systemOrange)
                    }
                } else {
                    damagePlayer()
                }
            }
        }
        enemies.removeAll { !$0.alive || $0.node.position.y < -100 }
    }

    private func collidesSolid(rect: CGRect) -> Bool {
        let (cols, rows) = overlappingTileRange(for: rect)
        for col in cols {
            for row in rows {
                if let tile = tiles[tileKey(col, row)], tile.isSolid {
                    let tRect = CGRect(x: CGFloat(col) * tileSize, y: CGFloat(row) * tileSize, width: tileSize, height: tileSize)
                    if rect.intersects(tRect) { return true }
                }
            }
        }
        return false
    }

    private func groundTopBelow(rect: CGRect) -> CGFloat? {
        let (cols, rows) = overlappingTileRange(for: rect)
        var best: CGFloat?
        for col in cols {
            for row in rows {
                if let tile = tiles[tileKey(col, row)], tile.isSolid {
                    let tRect = CGRect(x: CGFloat(col) * tileSize, y: CGFloat(row) * tileSize, width: tileSize, height: tileSize)
                    if rect.intersects(tRect) {
                        if best == nil || tRect.maxY > best! {
                            best = tRect.maxY
                        }
                    }
                }
            }
        }
        return best
    }

    // MARK: - Coins, Lava, Flagpole
    private func checkCoinsAndHazards() {
        let pRect = playerRect()

        // Coins
        coins.removeAll { coin in
            let cRect = CGRect(x: coin.position.x - 12, y: coin.position.y - 14, width: 24, height: 28)
            if pRect.intersects(cRect) {
                coin.removeFromParent()
                coinCount += 1
                score += 100
                SoundEngine.shared.playCoin()
                return true
            }
            return false
        }

        // Lava
        let (cols, rows) = overlappingTileRange(for: pRect)
        for col in cols {
            for row in rows {
                if let tile = tiles[tileKey(col, row)], tile.kind == .lava {
                    handlePlayerDeath()
                    return
                }
            }
        }

        // Flagpole (Goal)
        if pRect.intersects(flagRect) {
            state = .levelClear
            stateTimer = 2.2
            let timeBonus = Int(timeRemaining) * 10
            score += 1000 + timeBonus
            SoundEngine.shared.playLevelClear()
            updateHUD()
            let l10n = L10n.shared
            showBanner(
                title: l10n.levelClearTitle(currentLevel.number),
                subtitle: l10n.timeBonusText(timeBonus),
                hint: l10n.nextLevelHint(currentLevel.number),
                accent: NSColor(red: 0.40, green: 0.98, blue: 0.45, alpha: 1.0),
                showActionButtons: false
            )
        }
    }

    private func damagePlayer() {
        guard playerInvincibleTimer <= 0 else { return }
        if playerIsBig {
            setPlayerBig(false)
            playerInvincibleTimer = 1.8
            playerVy = 280
            SoundEngine.shared.playHurt()
        } else {
            handlePlayerDeath()
        }
    }

    private func handlePlayerDeath() {
        lives -= 1
        playerIsBig = false
        if lives <= 0 {
            SoundEngine.shared.playGameOver()
            state = .gameOver
            updateHUD()
            refreshCurrentOverlay()
        } else {
            SoundEngine.shared.playHurt()
            startLevelIntro()
        }
    }

    // MARK: - Camera
    private func updateCamera() {
        let halfW = size.width / 2
        let targetX = max(halfW, min(levelWidthPx - halfW, playerNode.position.x + 80))
        let targetY = levelHeightPx / 2 + 12
        cameraNode.position = CGPoint(x: targetX, y: targetY)
    }
}
