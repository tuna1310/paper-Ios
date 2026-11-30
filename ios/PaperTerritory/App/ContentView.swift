import SwiftUI

/// Primary navigation tabs matching the 5-button Paper.io 2 bottom dock.
enum MainTab: String, CaseIterable, Identifiable {
    case world
    case shop
    case play
    case missions
    case rank

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .world:
            return "World"
        case .shop:
            return "Heroes"
        case .play:
            return "Play"
        case .missions:
            return "Missions"
        case .rank:
            return "Rank"
        }
    }

    var iconName: String {
        switch self {
        case .world:
            return "globe.americas.fill"
        case .shop:
            return "paintpalette.fill"
        case .play:
            return "house.fill"
        case .missions:
            return "checklist"
        case .rank:
            return "trophy.fill"
        }
    }
}

/// Active play session identifier passed to `.fullScreenCover`.
struct ActiveMatchSession: Identifiable {
    let id = UUID()
    let launch: MatchLaunchRequest
}

/// Root Paper.io 2 native container: vibrant sky-blue canvas, authentic top status bar,
/// curved light-blue bottom dock with raised golden PLAY/Home circle, and native popups.
struct ContentView: View {
    @StateObject private var store = PlayerProfileStore()
    @StateObject private var storeKit = StoreKitManager()
    @State private var selectedTab: MainTab = .play
    @State private var quickMode: HomeQuickMode = .world
    @State private var activeSession: ActiveMatchSession?
    @State private var showProfile = false
    @State private var showSettings = false
    @State private var showEvents = false
    @State private var showDailyBonus = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x55_D1_FF), Color(hex: 0x1C_A7_FF), Color(hex: 0x00_80_FF)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topStatusBar
                tabBody
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                paperBottomDock
            }

            if showProfile {
                ProfileModalView(
                    store: store,
                    onOpenRankLadder: { selectedTab = .rank },
                    onClose: { showProfile = false }
                )
            }

            if showSettings {
                SettingsView(store: store, storeKit: storeKit) {
                    showSettings = false
                }
            }

            if let chestReward = store.latestChestReward {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()
                    .onTapGesture {
                        store.latestChestReward = nil
                    }
                RewardModalView(reward: chestReward) {
                    store.latestChestReward = nil
                }
            }
        }
        .fullScreenCover(item: $activeSession) { session in
            DemoPlayView(profileStore: store, launch: session.launch) {
                activeSession = nil
            }
        }
        .sheet(isPresented: $showEvents) {
            EventsView(store: store) { event in
                activeSession = ActiveMatchSession(launch: .seasonalEvent(event))
            }
        }
        .sheet(isPresented: $showDailyBonus) {
            DailyBonusView(store: store)
        }
        .onAppear {
            store.ensureDailyMissionsCurrent()
        }
        .task {
            storeKit.onVerifiedOffer = { offer in
                store.fulfillStoreOffer(offer)
            }
            await storeKit.listenForTransactions()
        }
    }

    private var topStatusBar: some View {
        HStack(spacing: 10) {
            Button {
                showProfile = true
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 42, height: 42)
                        .overlay(Circle().stroke(Color(hex: 0x1D_8C_FF), lineWidth: 2.5))
                    Image(systemName: store.currentRankTier.symbolName)
                        .font(.system(size: 19, weight: .black))
                        .foregroundColor(Color(hex: store.currentRankTier.primaryHex))
                }
                .shadow(color: Color.black.opacity(0.16), radius: 4, y: 2)
            }

            Spacer()

            paperCurrencyCapsule(iconName: "circle.fill", iconHex: 0xFA_CC_15, amount: store.profile.gold)
            paperCurrencyCapsule(iconName: "diamond.fill", iconHex: 0xF4_72_B6, amount: store.profile.diamonds)

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color(hex: 0x1D_8C_FF)))
                    .overlay(Circle().stroke(Color.white, lineWidth: 2.5))
                    .shadow(color: Color.black.opacity(0.16), radius: 4, y: 2)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func paperCurrencyCapsule(iconName: String, iconHex: UInt32, amount: Int) -> some View {
        HStack(spacing: 6) {
            Image(systemName: iconName)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(Color(hex: iconHex))
                .shadow(color: Color.black.opacity(0.25), radius: 1, y: 1)
            Text("\(amount)")
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(Color(hex: 0x0E_5E_C7)))
        .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1.5))
    }

    @ViewBuilder
    private var tabBody: some View {
        switch selectedTab {
        case .play:
            HomeView(
                store: store,
                quickMode: $quickMode,
                onOpenWorld: { selectedTab = .world },
                onOpenEvents: { showEvents = true },
                onOpenDailyBonus: { showDailyBonus = true }
            )
        case .world:
            WorldMapView(store: store) { country in
                activeSession = ActiveMatchSession(launch: .worldCountry(country))
            }
        case .missions:
            MissionsView(store: store)
        case .rank:
            RankView(store: store)
        case .shop:
            ShopView(store: store, storeKit: storeKit)
        }
    }

    private var paperBottomDock: some View {
        ZStack(alignment: .bottom) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xE6_F6_FF), Color(hex: 0xC2_E7_FF)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 66)
                .overlay(
                    Rectangle()
                        .fill(Color.white.opacity(0.9))
                        .frame(height: 2.5),
                    alignment: .top
                )

            HStack(spacing: 0) {
                dockTabButton(.world)
                dockTabButton(.shop)
                centerRaisedPlayOrHomeButton
                dockTabButton(.missions)
                dockTabButton(.rank)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 6)
        }
    }

    private var centerRaisedPlayOrHomeButton: some View {
        let onHome = selectedTab == .play
        let size: CGFloat = onHome ? 88 : 68
        return Button {
            if onHome {
                launchFromHome()
            } else {
                selectedTab = .play
            }
        } label: {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFF_F1_6A), Color(hex: 0xFF_D0_00), Color(hex: 0xFF_AE_00)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size, height: size)
                    .overlay(Circle().stroke(Color.white, lineWidth: 4.5))
                    .shadow(color: Color(hex: 0x0C_4A_6E).opacity(0.35), radius: 8, y: 4)

                Image(systemName: onHome ? "play.fill" : "house.fill")
                    .font(.system(size: onHome ? 36 : 26, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: Color(hex: 0xB4_53_09).opacity(0.55), radius: 2, y: 2)
                    .offset(x: onHome ? 3 : 0)
            }
            .offset(y: onHome ? -14 : -6)
        }
        .frame(maxWidth: .infinity)
    }

    private func dockTabButton(_ tab: MainTab) -> some View {
        let active = selectedTab == tab
        return Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 2) {
                ZStack(alignment: .topTrailing) {
                    Circle()
                        .fill(active ? Color(hex: 0x1D_8C_FF) : Color.white)
                        .frame(width: 40, height: 40)
                        .overlay(
                            Circle().stroke(active ? Color.white : Color(hex: 0x7D_D3_FC), lineWidth: 2)
                        )
                        .overlay(
                            Image(systemName: tab.iconName)
                                .font(.system(size: 17, weight: .black))
                                .foregroundColor(active ? .white : Color(hex: 0x1E_3A_8A))
                        )
                    if tab == .missions && store.profile.dailyMissions.canClaimChest {
                        Circle()
                            .fill(Color(hex: 0xEF_44_44))
                            .frame(width: 10, height: 10)
                            .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                    }
                }
                Text(tab.title)
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(active ? Color(hex: 0x0E_5E_C7) : Color(hex: 0x1E_3A_8A).opacity(0.8))
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func launchFromHome() {
        switch quickMode {
        case .world:
            activeSession = ActiveMatchSession(launch: .worldCountry(store.activeCountry))
        case .blueTeam:
            activeSession = ActiveMatchSession(launch: .teamBattle(playerTeam: .blue))
        case .redTeam:
            activeSession = ActiveMatchSession(launch: .teamBattle(playerTeam: .red))
        }
    }
}
