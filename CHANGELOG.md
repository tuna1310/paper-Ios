# Changelog

All notable changes to **Paper Territory (iOS)** are documented in this file.

## [Unreleased]

### Added — Smooth 360° Paper.io 2 Gameplay, Video-Faithful UI & Cumulative 6x6 World Conquest
- **Smooth 360-Degree Continuous Steering (`Entity.swift`, `EntityFreeAngle.swift`, `ArenaScene.swift`, `CameraController.swift`):** Upgraded live touch steering to a zero-stutter floating 360° virtual joystick in screen coordinates (eliminating camera drift) with continuous heading rotation (`9.2 rad/s`), exponential frame-rate-independent camera follow, watertight orthogonal diagonal trail bridging for flood fill, and smooth arena border gliding (`MatchSettings.default.edgeRule = .block`).
- **Curved Ribbons, Live Mini-Map & Combat Callouts (`EntityVisualPool.swift`, `ArenaScene.swift`, `HudOverlayView.swift`, `GameEngine.swift`):** Replaced blocky trail squares with silky rounded `SKShapeNode` curved ribbons + 10 animated trail effects, added a live bottom-left mini-map reusing the territory texture, and added English kill-streak & big-claim popups (`NICE KILL!`, `DOUBLE KILL!`, `TRIPLE KILL!`, `MULTI KILL!`, `UNSTOPPABLE!`, `GREAT CLAIM!`, `LEGENDARY CLAIM!`).
- **6 Continents × 6 Countries Starting from Asia + Cumulative Territory Fill (`WorldMapData.swift`, `PlayerProfile.swift`, `PlayerProfileStore.swift`, `CountryLandSilhouetteView.swift`, `WorldMapView.swift`):** Updated World Map to 6 representative countries per continent (`36` stages total, starting in Asia) where every match's territory `%` accumulates (`0% -> 100%`) onto the active country's landmass silhouette; conquering `6/6` unlocks the next continent while keeping **108 unique skins** (`48` Flag skins = `36` map + `12` bonus world flags).
- **Video-Faithful Paper.io 2 UI & Heart Countdown Revive (`HomeView.swift`, `ContentView.swift`, `MatchEndOverlayView.swift`):** Bright sky-blue Paper.io 2 lobby with floating skin avatar over the filling country silhouette, giant golden PLAY button, 5-second animated Heart Countdown Revive screen (15 Gems), and post-match animated country pour summary.
- **Tests:** Added 360° smooth diagonal loop capture test (`MovementAndInputTests`), 6×6 World Map + cumulative country fill tests (`ProgressionAndEconomyTests`), and expanded English-only checks (`LocalizationTests`).

### Added — Full Paper.io 2 Feature Parity (108 Skins & Trail Effects, Team Battles, Seasonal Events, Daily Login, Spin Wheel & Gem Revive)
- **108 Procedural Skins & 10 Animated Trail Effects** (`SkinCatalog.swift`, `SkinCatalogPacks.swift`, `EntityVisualPool.swift`, `VisualBadgesView.swift`, `ShopView.swift`): Expanded catalog to **108 skins** across 4 categories — **24 Shapes**, **48 Country Flags**, **24 Cute Animals**, and **12 Seasonal Exclusives** — paired with 10 real-time SpriteKit trail effects (`Classic`, `Sparkle`, `Neon Glow`, `Rainbow`, `Flame`, `Frost`, `Confetti`, `Hearts`, `Lightning`, `Phantom`) and Shop category filters.
- **Team Battles — Red vs Blue** (`GameEngine.swift`, `CollisionDetector.swift`, `BotAI.swift`, `BotNavigation.swift`, `HudOverlayView.swift`): 6v6 Red vs Blue mode with friendly-fire protection, cooperative team BotAI, live Blue vs Red territory tug-of-war HUD bar, 90-second timer, and 75% instant team victory.
- **Seasonal Events — Halloween & Christmas** (`SeasonalEventSystem.swift`, `EventsView.swift`, `TerritoryTextureRenderer.swift`): Limited-time themed arenas (`Halloween Spookfest` Haunted Arena & `Christmas Winter Fest` Snowy Arena) with event points progression and 6 claimable exclusive skins.
- **7-Day Daily Login Gift, Lucky Spin Wheel & Gem Revive** (`DailyLoginSystem.swift`, `DailyBonusView.swift`, `PlayerProfile.swift`, `PlayerProfileStore.swift`, `MatchEndOverlayView.swift`): Added 7-day login streak rewards, 1 free daily Lucky Spin Wheel (+ extra Gold spins), and once-per-match **15-Gem Revive** with 2.5s spawn shield.
- **Tests:** Added `ModesAndBonusesTests.swift` and expanded `LocalizationTests.swift` covering all 108 skins, 10 trail effects, Team Battle friendly-fire & scoring, Gem Revive, Seasonal Events, Daily Login, and Spin Wheel.

### Added — Paper.io 2 Pure Native Upgrade (Ruleset, Economy, 10 Ranks, Daily Missions, 6x8 World Map, 4-Zone Shop & StoreKit 2)
- **Updated Paper.io 2 Gameplay Rules:** Crossing your own active trail is now non-lethal (`Entity.swift`); players are only eliminated when outside their own territory and struck on their exposed trail (plus safe-home defender immunity in head-on collisions in `CollisionDetector.swift`).
- **Dual Currencies & Match Rewards (`RankSystem.swift`):** Added Gold and Diamonds earned proportionally to territory percentage achieved in every match, plus kill, victory, first-country-clear, and rank multiplier bonuses.
- **10-Tier Rank Ladder (`RankSystem.swift`, `RankView.swift`):** Implemented `Bronze`, `Silver`, `Gold`, `Platinum`, `Diamond`, `Elite`, `Master`, `Grandmaster`, `Warlord`, and `Legend` tiers with RP progress and match reward multipliers.
- **Daily Missions & Daily Chest (`DailyMissionSystem.swift`, `MissionsView.swift`):** Rotates 3 distinct random missions daily; completing 3/3 unlocks a Daily Mission Chest with 1% unowned skin drop chance and 99% random Gold & Diamonds capped at `<= 1,000` each.
- **World Conquest (`WorldMapData.swift`, `WorldMapView.swift`):** Added all 6 inhabited continents with 8 representative countries each (`48` stages total) and procedural native SwiftUI flags; completing 8/8 countries unlocks the next continent automatically.
- **4-Zone Native Shop & StoreKit 2 (`SkinCatalog.swift`, `HeroChestSystem.swift`, `StoreKitManager.swift`, `ShopView.swift`, `ParentGateView.swift`):** Added Skins (Gold / Diamonds / Real-Money StoreKit 2), Diamond Hero Chests (`Common`, `Rare`, `Super`), Real-Money Gold Store, Real-Money Diamond Store, Parent Gate, and full 5-tab SwiftUI Home Hub (`ContentView`, `HomeView`, `RewardModalView`, `SettingsView`, `MatchEndOverlayView`, `PlayerProfileStore`).
- **Tests:** Updated `CollisionTests` and `LocalizationTests`; added `ProgressionAndEconomyTests` covering proportional rewards, 10 ranks, 3 daily missions, 2,000-roll 1% skin / `<= 1,000` chest cap, 6×8 World unlock logic, and `PlayerProfileStore` persistence.

### Added — Step 2 (Collisions, 5 End States, Bot AI, Top 5 Leaderboard, HUD)
- Ported deterministic grid `CollisionDetector` covering all 5 end outcomes (`selfTrail`, `enemyTrail`, `boundary`, `headOn`, and `starvation`/`victory` at 100%).
- Implemented `BotAI` supporting 10–15 bots (`12` default) with `Easy`, `Normal`, and `Hard` difficulty tiers, short-arc expansion, trail hunting, self-trail/dead-end avoidance, retreat-home defense, and `2.0–3.0s` empty-area respawns.
- Implemented `Leaderboard` (`Top 5` + human rank row if outside Top 5) and `MatchSettings`.
- Added `HudOverlayView` (top `%` bar, kill counter, Top 5 leaderboard, pause/resume, end-of-match summary card) and updated `ArenaScene` with pooled entity nametags and `#1` leader crown.
- Added XCTests: `CollisionTests`, `BotAITests`, `LeaderboardTests`, and `GameEngineTests`.

### Added — Step 1 (iOS Project Scaffolding, CI, Grid, Movement, Flood Fill, SpriteKit Demo)
- Created `ios/` project architecture configured via XcodeGen (`ios/project.yml`, deployment target iOS 16.0, Swift 5.9).
- Configured `.swiftlint.yml`, `.swiftformat`, and `.github/workflows/ios.yml` (`macos-latest` CI for lint, format check, build, and `xcodebuild test`).
- Implemented `GameConfig`, `GridMap` (`120x120`), zero-allocation `FloodFill` (exterior BFS with virtual perimeter halo), `Trail`, `InputQueue` (max-2 turn buffer blocking 180° reversal), and `Entity`.
- Implemented SpriteKit `ArenaScene` with dirty-rect `[UInt32]` `TerritoryTextureRenderer`, pooled trail sprites, direct `touchesBegan`/`touchesMoved` swipe steering, keyboard arrow/WASD steering, and `CameraController`.
- Added `Localizable.xcstrings` (100% English) and initial XCTests (`GridMapTests`, `FloodFillTests`, `MovementAndInputTests`, `LocalizationTests`).
