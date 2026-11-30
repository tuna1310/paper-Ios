import SwiftUI

/// Bright Paper.io 2-style Play lobby showcasing the active country's cumulative land fill (0% -> 100%),
/// floating 3D-style skin avatar, giant golden PLAY button, Team Battle, Seasonal Events, and Daily Rewards.
struct HomeView: View {
    @ObservedObject var store: PlayerProfileStore
    let onPlayActiveCountry: () -> Void
    let onPlayTeamBattle: (TeamSide) -> Void
    let onOpenWorld: () -> Void
    let onOpenEvents: () -> Void
    let onOpenDailyBonus: () -> Void
    let onOpenShop: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                activeCountryHeader
                countryHeroStage
                primaryPlayCluster
                dailyAndEventStrip
                teamBattleCard
                quickStatsRow
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 22)
        }
    }

    private var activeCountryHeader: some View {
        let country = store.activeCountry
        let continentName = WorldMapCatalog.continent(withId: country.continentId)?.name ?? "Asia"
        let pct = store.countryProgress(for: country.id)
        let fraction = CGFloat(min(1.0, max(0.0, pct / 100.0)))

        return VStack(spacing: 6) {
            Text("\(continentName.uppercased()) • \(country.name.uppercased())")
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)

            HStack(spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(hex: 0x0C_4A_6E).opacity(0.75))
                            .overlay(Capsule().stroke(Color.white, lineWidth: 2))

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: store.equippedSkin.palette.baseHex), Color(hex: 0xFA_CC_15)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(22, geo.size.width * fraction))
                            .padding(2)

                        Text("\(Int(pct.rounded()))%")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(width: 170, height: 26)

                CountryFlagBadgeView(style: country.flag, width: 34, height: 22)
            }
        }
        .padding(.top, 4)
    }

    private var countryHeroStage: some View {
        let country = store.activeCountry
        let pct = store.countryProgress(for: country.id)

        return VStack(spacing: 8) {
            CountryLandSilhouetteView(
                country: country,
                progressPercent: pct,
                fillHex: store.equippedSkin.palette.baseHex,
                equippedSkin: store.equippedSkin,
                width: 264,
                height: 136
            )

            HStack(spacing: 10) {
                Button(action: onOpenShop) {
                    Label(
                        "\(store.equippedSkin.name) (\(store.profile.ownedSkinIds.count)/\(SkinCatalog.all.count))",
                        systemImage: "paintpalette.fill"
                    )
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.92)))
                }

                Button(action: onOpenWorld) {
                    let cleared = store.profile.completedCountryIds.count
                    let total = WorldMapCatalog.allCountries.count
                    Label("Map \(cleared)/\(total)", systemImage: "globe.americas.fill")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color(hex: 0x1D_4E_D8)))
                        .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 1.5))
                }
            }
        }
    }

    private var primaryPlayCluster: some View {
        VStack(spacing: 6) {
            Button(action: onPlayActiveCountry) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0xFE_F0_8A), Color(hex: 0xFA_CC_15), Color(hex: 0xEA_B3_08)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 92, height: 92)
                        .overlay(Circle().stroke(Color.white, lineWidth: 4.5))
                        .shadow(color: Color(hex: 0x0C_4A_6E).opacity(0.45), radius: 10, y: 6)

                    Image(systemName: "play.fill")
                        .font(.system(size: 38, weight: .black))
                        .foregroundColor(.white)
                        .shadow(color: Color(hex: 0xA1_62_07).opacity(0.6), radius: 2, y: 2)
                        .offset(x: 3)
                }
            }

            Text("TAP TO CONQUER \(store.activeCountry.name.uppercased())")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
        }
    }

    private var dailyAndEventStrip: some View {
        let giftReady = store.canClaimDailyLogin()
        let spinReady = store.canFreeSpinToday()
        return HStack(spacing: 10) {
            Button(action: onOpenDailyBonus) {
                HStack(spacing: 6) {
                    Image(systemName: "gift.fill")
                        .foregroundColor(Color(hex: 0xFA_CC_15))
                    Text(giftReady ? "Daily Gift!" : "Gift & Spin")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    if giftReady || spinReady {
                        Circle().fill(Color(hex: 0xEF_44_44)).frame(width: 8, height: 8)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color(hex: 0x4F_46_E5)))
                .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 1.5))
            }

            Button(action: onOpenEvents) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .foregroundColor(Color(hex: 0xFD_E0_47))
                    Text("Seasonal Events")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color(hex: 0x93_33_EA)))
                .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 1.5))
            }
        }
    }

    private var teamBattleCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "flag.2.crossed.fill")
                    .foregroundColor(Color(hex: 0xFA_CC_15))
                Text("TEAM BATTLE (RED vs BLUE)")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("Wins: \(store.profile.teamWins)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
            }

            HStack(spacing: 10) {
                teamButton(title: "Blue Team", side: .blue, hex: 0x25_63_EB)
                teamButton(title: "Red Team", side: .red, hex: 0xEF_44_44)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(hex: 0x0C_4A_6E).opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.45), lineWidth: 1.5))
    }

    private func teamButton(title: String, side: TeamSide, hex: UInt32) -> some View {
        Button {
            onPlayTeamBattle(side)
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color(hex: hex)))
                .overlay(Capsule().stroke(Color.white, lineWidth: 1.5))
        }
    }

    private var quickStatsRow: some View {
        HStack(spacing: 10) {
            statTile(title: "Best Match", value: L10n.percentageText(store.profile.bestPercentage))
            statTile(title: "Total Kills", value: "\(store.profile.totalKills)")
            statTile(
                title: "Countries",
                value: "\(store.profile.completedCountryIds.count)/\(WorldMapCatalog.allCountries.count)"
            )
        }
    }

    private func statTile(title: String, value: String) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.82))
            Text(value)
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(hex: 0x0C_4A_6E).opacity(0.48)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.35), lineWidth: 1))
    }
}
