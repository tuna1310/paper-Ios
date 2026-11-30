import SwiftUI

/// Quick play mode selectable right above the iconic golden PLAY button on the Home screen.
enum HomeQuickMode: String, CaseIterable, Identifiable {
    case world
    case blueTeam
    case redTeam

    var id: String {
        rawValue
    }

    var pillTitle: String {
        switch self {
        case .world:
            return "World Conquest"
        case .blueTeam:
            return "Team: Blue 6v6"
        case .redTeam:
            return "Team: Red 6v6"
        }
    }

    var pillHex: UInt32 {
        switch self {
        case .world:
            return 0x84_CC_16
        case .blueTeam:
            return 0x25_63_EB
        case .redTeam:
            return 0xEF_44_44
        }
    }

    var next: HomeQuickMode {
        switch self {
        case .world:
            return .blueTeam
        case .blueTeam:
            return .redTeam
        case .redTeam:
            return .world
        }
    }
}

/// Clean, single-screen Paper.io 2 Home Lobby faithfully matching the original app:
/// bright sky-blue backdrop, floating side Gift/Event badges, country name + progress capsule + flag,
/// giant floating country landmass filling cumulatively (0% -> 100%) with hovering 3D skin avatar,
/// and glossy lime mode switcher right above the raised golden PLAY button.
struct HomeView: View {
    @ObservedObject var store: PlayerProfileStore
    @Binding var quickMode: HomeQuickMode
    let onOpenWorld: () -> Void
    let onOpenEvents: () -> Void
    let onOpenDailyBonus: () -> Void

    var body: some View {
        ZStack {
            subtleWorldWatermark

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    sideFloatingBadges
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)

                Spacer(minLength: 8)

                countryProgressHeader

                Spacer(minLength: 10)

                CountryLandSilhouetteView(
                    country: store.activeCountry,
                    progressPercent: store.countryProgress(for: store.activeCountry.id),
                    fillHex: store.equippedSkin.palette.baseHex,
                    equippedSkin: store.equippedSkin,
                    width: 296,
                    height: 158
                )
                .onTapGesture(perform: onOpenWorld)

                Spacer(minLength: 16)

                modeSwitcherPill
                    .padding(.bottom, 18)
            }
        }
    }

    private var subtleWorldWatermark: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 340, height: 340)
                .offset(x: -110, y: -120)
            Circle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 260, height: 260)
                .offset(x: 130, y: 110)
        }
        .allowsHitTesting(false)
    }

    private var sideFloatingBadges: some View {
        let giftReady = store.canClaimDailyLogin()
        let spinReady = store.canFreeSpinToday()
        return VStack(spacing: 10) {
            Button(action: onOpenDailyBonus) {
                ZStack(alignment: .topTrailing) {
                    VStack(spacing: 1) {
                        Image(systemName: "gift.fill")
                            .font(.system(size: 18, weight: .black))
                            .foregroundColor(Color(hex: 0xFA_CC_15))
                        Text("GIFT")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Color(hex: 0xEF_44_44)))
                    .overlay(Circle().stroke(Color(hex: 0xFA_CC_15), lineWidth: 2.5))
                    .shadow(color: Color.black.opacity(0.22), radius: 4, y: 2)

                    if giftReady || spinReady {
                        Circle()
                            .fill(Color(hex: 0x22_C5_5E))
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                    }
                }
            }

            Button(action: onOpenEvents) {
                VStack(spacing: 1) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(Color(hex: 0xFD_E0_47))
                    Text("EVENTS")
                        .font(.system(size: 7.5, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                .frame(width: 48, height: 48)
                .background(Circle().fill(Color(hex: 0x93_33_EA)))
                .overlay(Circle().stroke(Color.white, lineWidth: 2.5))
                .shadow(color: Color.black.opacity(0.22), radius: 4, y: 2)
            }
        }
    }

    private var countryProgressHeader: some View {
        let country = store.activeCountry
        let pct = store.countryProgress(for: country.id)
        let fraction = CGFloat(min(1.0, max(0.0, pct / 100.0)))

        return Button(action: onOpenWorld) {
            VStack(spacing: 5) {
                Text(country.name)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: Color(hex: 0x0C_4A_6E).opacity(0.7), radius: 2, y: 2)

                ZStack(alignment: .trailing) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color(hex: 0x16_40_96))
                                .overlay(Capsule().stroke(Color.white, lineWidth: 2.8))

                            Capsule()
                                .fill(Color(hex: store.equippedSkin.palette.baseHex))
                                .frame(width: max(0, (geo.size.width - 14) * fraction))
                                .padding(3)

                            Text("\(Int(pct.rounded()))%")
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .shadow(color: Color(hex: 0x0C_4A_6E), radius: 1, y: 1)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(width: 172, height: 30)
                    .padding(.trailing, 14)

                    CountryFlagBadgeView(style: country.flag, width: 34, height: 22)
                        .rotationEffect(.degrees(10))
                        .shadow(color: Color.black.opacity(0.25), radius: 3, y: 2)
                }
            }
        }
    }

    private var modeSwitcherPill: some View {
        Button {
            quickMode = quickMode.next
        } label: {
            VStack(spacing: 2) {
                Text("MODE")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
                HStack(spacing: 6) {
                    Text(quickMode.pillTitle)
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(hex: quickMode.pillHex))
            )
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white, lineWidth: 2.5))
            .shadow(color: Color(hex: 0x0C_4A_6E).opacity(0.32), radius: 6, y: 4)
        }
    }
}
