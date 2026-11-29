import SwiftUI

/// Diamond-purchased Hero Chests list (Common, Rare, Super) inside the Shop.
struct HeroChestsSectionView: View {
    @ObservedObject var store: PlayerProfileStore

    var body: some View {
        VStack(spacing: 14) {
            ForEach(HeroChestTier.allCases) { tier in
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: tier.primaryHex), Color(hex: tier.secondaryHex)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 66, height: 66)
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(tier.displayName)
                            .font(.system(size: 17, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text(tier.oddsDescription)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.8))
                    }

                    Spacer()

                    Button {
                        store.openHeroChest(tier)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "diamond.fill")
                                .font(.system(size: 12))
                            Text("\(tier.diamondCost)")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color(hex: 0x02_84_C7)))
                        .overlay(Capsule().stroke(Color.white.opacity(0.65), lineWidth: 1.5))
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.12)))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color(hex: tier.primaryHex).opacity(0.8), lineWidth: 1.5)
                )
            }
        }
        .padding(.bottom, 24)
    }
}

/// Real-money StoreKit 2 offers list (Gold packs or Diamond packs) inside the Shop.
struct RealMoneyOffersSectionView: View {
    let title: String
    let icon: String
    let iconHex: UInt32
    let offers: [StoreOffer]
    @ObservedObject var storeKit: StoreKitManager
    let onSelectOffer: (StoreOffer) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundColor(.white)

            ForEach(offers) { offer in
                HStack(spacing: 14) {
                    Image(systemName: icon)
                        .font(.system(size: 28))
                        .foregroundColor(Color(hex: iconHex))
                        .frame(width: 50, height: 50)
                        .background(Circle().fill(Color.white.opacity(0.12)))

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(offer.title)
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            if let badge = offer.badge {
                                Text(badge)
                                    .font(.system(size: 9, weight: .black, design: .rounded))
                                    .foregroundColor(Color(hex: 0x0F_17_2A))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color(hex: 0xFA_CC_15)))
                            }
                        }
                        Text(offer.subtitle)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.75))
                    }

                    Spacer()

                    Button {
                        onSelectOffer(offer)
                    } label: {
                        Text(storeKit.displayPrice(for: offer))
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Color(hex: 0x22_C5_5E)))
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18).fill(Color.white.opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.25), lineWidth: 1))
            }

            Text("Real-money purchases use Apple StoreKit and require Parent Gate confirmation.")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.65))
                .padding(.top, 4)
        }
        .padding(.bottom, 24)
    }
}
