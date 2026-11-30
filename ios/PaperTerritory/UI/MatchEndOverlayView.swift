import SwiftUI

/// Paper.io 2-style end-of-match flow:
/// 1) Animated Heart Countdown Revive screen (15 Gems) when eliminated,
/// 2) Animated Cumulative Country Land Fill celebration + Gold / Gems / Rank rewards.
struct MatchEndOverlayView: View {
    let title: String
    let subtitle: String
    let isVictory: Bool
    let peakPercentage: Double
    let kills: Int
    let rewardSummary: MatchRewardBreakdown?
    var canRevive: Bool = false
    var playerDiamonds: Int = 0
    var playerSkinHex: UInt32 = SkinPalette.playerDefault.baseHex
    var onRevive: () -> Void = {}
    let onExitHome: () -> Void
    let onRestart: () -> Void

    @State private var countdown = 5
    @State private var skippedRevive = false
    @State private var animatedCountryPct: Double = 0

    private var showingRevivePrompt: Bool {
        !isVictory && canRevive && !skippedRevive && countdown > 0
    }

    private var progressCountry: CountryStage? {
        guard let countryId = rewardSummary?.countryProgressId else { return nil }
        return WorldMapCatalog.country(withId: countryId)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x02_84_C7).opacity(0.92), Color(hex: 0x0F_17_2A).opacity(0.95)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if showingRevivePrompt {
                heartReviveCard
            } else {
                summaryAndCountryFillCard
            }
        }
        .task {
            await runHeartCountdownIfNeeded()
        }
        .onChange(of: showingRevivePrompt) { isPrompt in
            if !isPrompt {
                triggerCountryPourAnimation()
            }
        }
        .onAppear {
            if !showingRevivePrompt {
                triggerCountryPourAnimation()
            }
        }
    }

    private var heartReviveCard: some View {
        let enoughGems = playerDiamonds >= GameConfig.reviveDiamondCost
        let fillRatio = CGFloat(countdown) / 5.0

        return VStack(spacing: 18) {
            Text(subtitle)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color(hex: 0x0F_17_2A).opacity(0.7)))

            Text("Game Over!")
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundColor(.white)

            ZStack {
                Image(systemName: "heart.fill")
                    .font(.system(size: 120))
                    .foregroundColor(Color(hex: 0x1E_3A_8A))
                Image(systemName: "heart.fill")
                    .font(.system(size: 120))
                    .foregroundColor(Color(hex: 0xEF_44_44))
                    .mask(
                        VStack(spacing: 0) {
                            Spacer(minLength: 0)
                            Rectangle().frame(height: 120 * fillRatio)
                        }
                        .frame(height: 120)
                    )
                    .animation(.easeInOut(duration: 0.4), value: countdown)
                Image(systemName: "heart")
                    .font(.system(size: 120, weight: .light))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
                Text("\(countdown)")
                    .font(.system(size: 46, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            .frame(height: 136)

            Button(action: onRevive) {
                HStack(spacing: 8) {
                    Image(systemName: "diamond.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(hex: 0xF4_72_B6))
                    Text("Revive (\(GameConfig.reviveDiamondCost) Gems)")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 30)
                .padding(.vertical, 14)
                .background(Capsule().fill(enoughGems ? Color(hex: 0x22_C5_5E) : Color.gray.opacity(0.55)))
                .overlay(Capsule().stroke(Color.white, lineWidth: 2.5))
            }
            .disabled(!enoughGems)

            if !enoughGems {
                Text("You have \(playerDiamonds) Gems (\(GameConfig.reviveDiamondCost) needed)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.8))
            }

            Button {
                skippedRevive = true
            } label: {
                Text("No, thanks")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .padding(.top, 4)
            }
        }
        .padding(24)
    }

    private var summaryAndCountryFillCard: some View {
        VStack(spacing: 14) {
            Text(title)
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundColor(isVictory ? Color(hex: 0xFA_CC_15) : .white)

            Text(subtitle)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.9))
                .multilineTextAlignment(.center)

            if let rewards = rewardSummary, let country = progressCountry {
                cumulativeCountryBlock(country: country, rewards: rewards)
            }

            HStack(spacing: 14) {
                statBadge(label: L10n.bestLabel, value: L10n.percentageText(peakPercentage))
                statBadge(label: L10n.killsLabel, value: L10n.killsText(kills))
            }

            if let rewards = rewardSummary {
                matchRewardsBlock(rewards)
            }

            HStack(spacing: 12) {
                Button(action: onExitHome) {
                    Text("Home")
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Color.white.opacity(0.22)))
                        .overlay(Capsule().stroke(Color.white, lineWidth: 1.8))
                }

                Button(action: onRestart) {
                    Text(L10n.playAgainButton)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Color(hex: 0x22_C5_5E)))
                        .overlay(Capsule().stroke(Color.white, lineWidth: 2))
                }
            }
            .padding(.top, 4)
        }
        .padding(22)
        .background(RoundedRectangle(cornerRadius: 26).fill(Color(hex: 0x0C_4A_6E).opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.white, lineWidth: 2.5))
        .padding(.horizontal, 20)
    }

    private func cumulativeCountryBlock(country: CountryStage, rewards: MatchRewardBreakdown) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Text(country.name.uppercased())
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("+\(Int(rewards.countryAddedPercent.rounded()))%")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color(hex: 0xFA_CC_15)))
            }

            CountryLandSilhouetteView(
                country: country,
                progressPercent: animatedCountryPct,
                fillHex: playerSkinHex,
                equippedSkin: nil,
                width: 210,
                height: 98
            )

            Text("\(Int(animatedCountryPct.rounded()))% / 100% Unlocked")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundColor(Color(hex: 0x6E_E7_B7))
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.12)))
    }

    private func matchRewardsBlock(_ rewards: MatchRewardBreakdown) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                rewardChip(icon: "circle.fill", hex: 0xFA_CC_15, text: "+\(rewards.goldEarned)")
                rewardChip(icon: "diamond.fill", hex: 0xF4_72_B6, text: "+\(rewards.diamondsEarned)")
                rewardChip(icon: "star.fill", hex: 0x38_BD_F8, text: "+\(rewards.rankPointsDelta) RP")
            }
            if rewards.didRankUp {
                Text("RANK UP: \(rewards.newTier.displayName)!")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
            }
            if let country = rewards.countryConqueredName {
                Text("100% CONQUERED \(country.uppercased())!")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x6E_E7_B7))
            }
            if let continent = rewards.continentUnlockedName {
                Text("NEW CONTINENT UNLOCKED: \(continent.uppercased())!")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x38_BD_F8))
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.12)))
    }

    private func rewardChip(icon: String, hex: UInt32, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Color(hex: hex))
            Text(text)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(Color.black.opacity(0.25)))
    }

    private func statBadge(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.78))
            Text(value)
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.14)))
    }

    private func runHeartCountdownIfNeeded() async {
        guard showingRevivePrompt else { return }
        while countdown > 0 && !skippedRevive {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard !Task.isCancelled else { return }
            if countdown > 0 {
                countdown -= 1
            }
        }
    }

    private func triggerCountryPourAnimation() {
        guard let rewards = rewardSummary else { return }
        animatedCountryPct = rewards.countryPreviousPercent
        Task {
            try? await Task.sleep(nanoseconds: 180_000_000)
            withAnimation(.easeOut(duration: 0.75)) {
                animatedCountryPct = rewards.countryNewPercent
            }
        }
    }
}
