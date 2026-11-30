import SpriteKit
import SwiftUI
import UIKit

/// Launch configuration selecting Classic Arena, World Conquest stage, Team Battle, or Seasonal Event.
enum MatchLaunchRequest: Equatable {
    case classic
    case worldCountry(CountryStage)
    case teamBattle(playerTeam: TeamSide)
    case seasonalEvent(SeasonalEvent)
}

/// Coordinator holding the single `GameEngine` and `ArenaScene` across SwiftUI redraws.
@MainActor
final class ArenaCoordinator: ObservableObject {
    let engine: GameEngine
    let scene: ArenaScene
    @Published var hudState = ArenaHUDState()
    @Published var matchRewards: MatchRewardBreakdown?

    private weak var profileStore: PlayerProfileStore?

    var playerDiamonds: Int {
        profileStore?.profile.diamonds ?? 0
    }

    var playerSkinHex: UInt32 {
        profileStore?.equippedSkin.palette.baseHex ?? SkinPalette.playerDefault.baseHex
    }

    init(profileStore: PlayerProfileStore? = nil, launch: MatchLaunchRequest = .classic) {
        self.profileStore = profileStore

        let baseSettings = profileStore?.profile.settings ?? .default
        let skin = profileStore?.equippedSkin ?? SkinCatalog.all[0]
        let setup = Self.buildSetup(launch: launch, baseSettings: baseSettings, skin: skin)

        let seed = UInt64(Date().timeIntervalSince1970 * 1_000) ^ 0x5041_5045_5232
        let engine = GameEngine(
            gridWidth: setup.gridSize,
            gridHeight: setup.gridSize,
            settings: setup.settings,
            seed: seed,
            modeConfig: setup.modeConfig
        )
        let scene = ArenaScene(engine: engine, stageTitle: setup.stageTitle)
        self.engine = engine
        self.scene = scene

        scene.onHUDUpdate = { [weak self] nextState in
            Task { @MainActor in
                self?.hudState = nextState
            }
        }
        scene.onMatchEnded = { [weak self] outcome in
            Task { @MainActor in
                guard let self else { return }
                self.matchRewards = self.profileStore?.recordMatchOutcome(outcome)
            }
        }
    }

    func togglePause() {
        scene.togglePause()
    }

    func restartMatch() {
        matchRewards = nil
        scene.restartMatch()
    }

    func reviveWithDiamonds() {
        guard hudState.canRevive, let store = profileStore, store.spendDiamondsForRevive() else {
            return
        }
        matchRewards = nil
        scene.revivePlayer()
    }

    private struct LaunchSetup {
        let gridSize: Int
        let settings: MatchSettings
        let modeConfig: MatchModeConfig
        let stageTitle: String?
    }

    private static func buildSetup(
        launch: MatchLaunchRequest,
        baseSettings: MatchSettings,
        skin: SkinDefinition
    ) -> LaunchSetup {
        var settings = baseSettings
        switch launch {
        case .classic:
            let config = MatchModeConfig(
                playerPalette: skin.palette,
                victoryPercentage: GameConfig.victoryPercentage,
                countryStageId: nil,
                matchKind: .classic,
                trailEffect: skin.trailEffect,
                arenaTheme: .classic,
                timeLimitSeconds: nil
            )
            return LaunchSetup(gridSize: GameConfig.gridSize, settings: settings, modeConfig: config, stageTitle: nil)

        case let .worldCountry(stage):
            settings.botDifficulty = stage.difficulty
            let config = MatchModeConfig(
                playerPalette: skin.palette,
                victoryPercentage: stage.targetPercentage,
                countryStageId: stage.id,
                matchKind: .worldCountry(stageId: stage.id),
                trailEffect: skin.trailEffect,
                arenaTheme: .classic,
                timeLimitSeconds: nil
            )
            return LaunchSetup(
                gridSize: GameConfig.worldStageArenaSize,
                settings: settings,
                modeConfig: config,
                stageTitle: stage.name
            )

        case let .teamBattle(playerTeam):
            let config = MatchModeConfig(
                playerPalette: playerTeam.palettes[0],
                victoryPercentage: GameConfig.teamBattleVictoryPercentage,
                countryStageId: nil,
                matchKind: .teamBattle(playerTeam: playerTeam),
                trailEffect: skin.trailEffect,
                arenaTheme: .teamBattle,
                timeLimitSeconds: GameConfig.teamBattleDurationSeconds
            )
            return LaunchSetup(
                gridSize: GameConfig.teamBattleArenaSize,
                settings: settings,
                modeConfig: config,
                stageTitle: "\(playerTeam.displayName) Battle"
            )

        case let .seasonalEvent(event):
            let config = MatchModeConfig(
                playerPalette: skin.palette,
                victoryPercentage: event.targetPercentage,
                countryStageId: nil,
                matchKind: .seasonalEvent(eventId: event.id),
                trailEffect: skin.trailEffect,
                arenaTheme: event.arenaTheme,
                timeLimitSeconds: nil
            )
            return LaunchSetup(
                gridSize: GameConfig.seasonalArenaSize,
                settings: settings,
                modeConfig: config,
                stageTitle: event.title
            )
        }
    }
}

/// Playable arena view embedding SpriteKit `ArenaScene` and SwiftUI `HudOverlayView`.
struct DemoPlayView: View {
    @StateObject private var coordinator: ArenaCoordinator
    let onExitHome: () -> Void

    @MainActor
    init(
        profileStore: PlayerProfileStore? = nil,
        launch: MatchLaunchRequest = .classic,
        onExitHome: @escaping () -> Void = {}
    ) {
        _coordinator = StateObject(
            wrappedValue: ArenaCoordinator(profileStore: profileStore, launch: launch)
        )
        self.onExitHome = onExitHome
    }

    var body: some View {
        ZStack {
            SpriteView(scene: coordinator.scene)
                .ignoresSafeArea()

            HudOverlayView(
                hudState: coordinator.hudState,
                rewardSummary: coordinator.matchRewards,
                playerDiamonds: coordinator.playerDiamonds,
                playerSkinHex: coordinator.playerSkinHex,
                onTogglePause: { coordinator.togglePause() },
                onRestart: { coordinator.restartMatch() },
                onRevive: { coordinator.reviveWithDiamonds() },
                onExitHome: onExitHome
            )
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
}
