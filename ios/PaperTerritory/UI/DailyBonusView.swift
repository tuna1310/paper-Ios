import SwiftUI

/// Daily Bonus sheet combining the 7-Day Daily Login Gift calendar and the Daily Lucky Spin Wheel.
struct DailyBonusView: View {
    @ObservedObject var store: PlayerProfileStore
    @Environment(\.dismiss) private var dismiss

    @State private var wheelRotation: Double = 0
    @State private var isSpinning = false
    @State private var lastPrizeLabel: String?

    private let loginColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: 0x0B_3B_8C), Color(hex: 0x09_1E_42)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        dailyLoginSection
                        luckySpinSection
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Daily Rewards")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var dailyLoginSection: some View {
        let canClaim = store.canClaimDailyLogin()
        let activeIndex = store.profile.dailyLogin.streakIndex

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
                Text("7-Day Login Gift")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("Day \(activeIndex + 1)/7")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
            }

            LazyVGrid(columns: loginColumns, spacing: 8) {
                ForEach(DailyBonusSystem.sevenDaySchedule) { item in
                    loginDayTile(item, activeIndex: activeIndex, canClaim: canClaim)
                }
            }

            Button {
                store.claimDailyLoginGift()
            } label: {
                Text(canClaim ? "CLAIM DAY \(activeIndex + 1) GIFT" : "CLAIMED TODAY")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(canClaim ? Color(hex: 0x22_C5_5E) : Color.gray.opacity(0.45)))
            }
            .disabled(!canClaim)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color.white.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.3), lineWidth: 1.5))
    }

    private func loginDayTile(
        _ item: DailyLoginRewardSpec,
        activeIndex: Int,
        canClaim: Bool
    ) -> some View {
        let isToday = item.dayIndex == activeIndex
        let isPast = item.dayIndex < activeIndex

        return VStack(spacing: 4) {
            Text("Day \(item.dayNumber)")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundColor(isToday ? Color(hex: 0xFA_CC_15) : .white.opacity(0.8))
            Image(systemName: iconForLogin(item, isPast: isPast))
                .font(.system(size: 20))
                .foregroundColor(isPast ? Color(hex: 0x22_C5_5E) : Color(hex: 0xFA_CC_15))
            Text(item.title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 74)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isToday && canClaim ? Color(hex: 0x25_63_EB).opacity(0.55) : Color.white.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isToday ? Color(hex: 0xFA_CC_15) : Color.white.opacity(0.2), lineWidth: isToday ? 2 : 1)
        )
    }

    private func iconForLogin(_ item: DailyLoginRewardSpec, isPast: Bool) -> String {
        if isPast {
            return "checkmark.circle.fill"
        }
        if item.guaranteesSkin {
            return "crown.fill"
        }
        if item.chestTier != nil {
            return "shippingbox.fill"
        }
        return item.diamonds > 0 ? "diamond.fill" : "circle.fill"
    }

    private var luckySpinSection: some View {
        let isFree = store.canFreeSpinToday()
        return VStack(spacing: 14) {
            HStack {
                Image(systemName: "sparkles")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Color(hex: 0x38_BD_F8))
                Text("Lucky Spin Wheel")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text(isFree ? "1 FREE SPIN" : "\(GameConfig.spinWheelGoldCost)G / Spin")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x6E_E7_B7))
            }

            ZStack {
                wheelGraphic
                    .rotationEffect(.degrees(wheelRotation))
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 24))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
                    .offset(y: -102)
            }
            .frame(height: 215)

            if let prize = lastPrizeLabel {
                Text("Last Spin: \(prize)")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
            }

            Button(action: triggerSpin) {
                Text(isFree ? "FREE DAILY SPIN" : "SPIN (\(GameConfig.spinWheelGoldCost) GOLD)")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Color(hex: 0x93_33_EA)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 1.5))
            }
            .disabled(isSpinning)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color.white.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.3), lineWidth: 1.5))
    }

    private var wheelGraphic: some View {
        ZStack {
            ForEach(DailyBonusSystem.spinSlices) { slice in
                let angle = Double(slice.id) * 45.0
                VStack(spacing: 4) {
                    Text(slice.label)
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(hex: slice.colorHex)))
                    Spacer()
                }
                .frame(height: 170)
                .rotationEffect(.degrees(angle))
            }
            Circle()
                .stroke(Color.white.opacity(0.8), lineWidth: 4)
                .frame(width: 192, height: 192)
            Circle()
                .fill(Color(hex: 0xFA_CC_15))
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: "star.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(hex: 0x0F_17_2A))
                )
        }
    }

    private func triggerSpin() {
        guard !isSpinning, let result = store.spinLuckyWheel() else { return }
        isSpinning = true
        lastPrizeLabel = result.slice.label
        let targetAngle = 720.0 - Double(result.slice.id) * 45.0
        withAnimation(.easeOut(duration: 1.1)) {
            wheelRotation += targetAngle
        }
        Task {
            try? await Task.sleep(nanoseconds: 1_150_000_000)
            isSpinning = false
        }
    }
}
