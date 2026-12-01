import SwiftUI

/// Authentic Paper.io 2 royal-blue Profile popup showing player badge, Rank tier, Kills, Countries, and Best %.
struct ProfileModalView: View {
    @ObservedObject var store: PlayerProfileStore
    let onOpenRankLadder: () -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 16) {
                VStack(spacing: 0) {
                    Text("PROFILE")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: Color(hex: 0x0C_4A_6E), radius: 2, y: 2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [Color(hex: 0x38_BD_F8), Color(hex: 0x1D_8C_FF)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    VStack(spacing: 14) {
                        playerIdentityHeader
                        statsGrid
                        Button {
                            onClose()
                            onOpenRankLadder()
                        } label: {
                            Text("View 10-Tier Rank Ladder")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(Color(hex: 0x1D_8C_FF)))
                                .overlay(Capsule().stroke(Color.white, lineWidth: 2))
                        }
                    }
                    .padding(16)
                    .background(Color(hex: 0xD8_F3_FF))
                }
                .clipShape(RoundedRectangle(cornerRadius: 26))
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color(hex: 0x1D_8C_FF), lineWidth: 4))
                .shadow(color: Color.black.opacity(0.32), radius: 14, y: 8)
                .padding(.horizontal, 26)

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 20, weight: .black))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(Color(hex: 0x1D_8C_FF)))
                        .overlay(Circle().stroke(Color.white, lineWidth: 3))
                        .shadow(color: Color.black.opacity(0.28), radius: 6, y: 3)
                }
            }
        }
    }

    private var playerIdentityHeader: some View {
        HStack(spacing: 12) {
            SkinAvatarView(skin: store.equippedSkin, size: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text("Player")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
                HStack(spacing: 6) {
                    RankBadgeView(tier: store.currentRankTier, compact: true)
                    Text("\(store.profile.rankPoints) RP")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(Color(hex: 0x1E_3A_8A))
                }
            }
            Spacer()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: 0x7D_D3_FC), lineWidth: 2))
    }

    private var statsGrid: some View {
        let cleared = store.profile.completedCountryIds.count
        let total = WorldMapCatalog.allCountries.count
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                statTile(
                    icon: store.currentRankTier.symbolName,
                    iconHex: store.currentRankTier.primaryHex,
                    label: "Rank",
                    value: store.currentRankTier.displayName
                )
                statTile(
                    icon: "flame.fill",
                    iconHex: 0xEF_44_44,
                    label: "Eliminations",
                    value: "\(store.profile.totalKills)"
                )
            }
            HStack(spacing: 10) {
                statTile(
                    icon: "globe.americas.fill",
                    iconHex: 0x22_C5_5E,
                    label: "Countries",
                    value: "\(cleared)/\(total)"
                )
                statTile(
                    icon: "star.fill",
                    iconHex: 0xFA_CC_15,
                    label: "Best Area",
                    value: L10n.percentageText(store.profile.bestPercentage)
                )
            }
        }
    }

    private func statTile(icon: String, iconHex: UInt32, label: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 34, height: 34)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: iconHex)))
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(Color(hex: 0x47_55_69))
                Text(value)
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x7D_D3_FC), lineWidth: 1.8))
    }
}
