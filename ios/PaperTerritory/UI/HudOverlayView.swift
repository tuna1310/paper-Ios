import SwiftUI

/// Paper.io 2-style in-match HUD overlay showing territory % bar (or Red vs Blue Team bar),
/// kill badge, Top 5 leaderboard, floating combat callouts, pause modal, and Revive/Summary overlay.
struct HudOverlayView: View {
    let hudState: ArenaHUDState
    var rewardSummary: MatchRewardBreakdown?
    var playerDiamonds: Int = 0
    var playerSkinHex: UInt32 = SkinPalette.playerDefault.baseHex
    let onTogglePause: () -> Void
    let onRestart: () -> Void
    var onRevive: () -> Void = {}
    var onExitHome: () -> Void = {}

    @State private var activeCallout: CombatCallout?

    var body: some View {
        ZStack {
            VStack(spacing: 10) {
                if let teamScore = hudState.teamScore {
                    teamBattleTopBar(teamScore)
                } else {
                    topProgressBar
                }

                HStack(alignment: .top) {
                    leftActionCluster
                    Spacer()
                    leaderboardStack
                }

                if let callout = activeCallout, hudState.gameState == .playing {
                    calloutBanner(callout)
                        .transition(.scale.combined(with: .opacity))
                }

                Spacer()

                if hudState.gameState == .playing {
                    Text("Drag anywhere to steer 360°")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(Color(hex: 0x0C_4A_6E).opacity(0.65))
                        .padding(.bottom, 16)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)

            matchStateOverlay
        }
        .onChange(of: hudState.latestCallout?.id) { _ in
            handleCalloutChanged()
        }
    }

    @ViewBuilder
    private var matchStateOverlay: some View {
        if hudState.gameState == .paused {
            pauseOverlay
        } else if case let .gameOver(reason) = hudState.gameState {
            MatchEndOverlayView(
                title: L10n.gameOverTitle,
                subtitle: reason.localizedDescription,
                isVictory: false,
                peakPercentage: hudState.peakPercentage,
                kills: hudState.kills,
                rewardSummary: rewardSummary,
                canRevive: hudState.canRevive,
                playerDiamonds: playerDiamonds,
                playerSkinHex: playerSkinHex,
                onRevive: onRevive,
                onExitHome: onExitHome,
                onRestart: onRestart
            )
        } else if hudState.gameState == .victory {
            MatchEndOverlayView(
                title: L10n.victoryTitle,
                subtitle: L10n.endVictorySubtitle,
                isVictory: true,
                peakPercentage: hudState.peakPercentage,
                kills: hudState.kills,
                rewardSummary: rewardSummary,
                canRevive: false,
                playerDiamonds: playerDiamonds,
                playerSkinHex: playerSkinHex,
                onRevive: onRevive,
                onExitHome: onExitHome,
                onRestart: onRestart
            )
        }
    }

    private func handleCalloutChanged() {
        guard let next = hudState.latestCallout else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
            activeCallout = next
        }
        let shownId = next.id
        Task {
            try? await Task.sleep(nanoseconds: 1_350_000_000)
            if activeCallout?.id == shownId {
                withAnimation(.easeOut(duration: 0.25)) {
                    activeCallout = nil
                }
            }
        }
    }

    private func calloutBanner(_ callout: CombatCallout) -> some View {
        Text(callout.text)
            .font(.system(size: 24, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 7)
            .background(Capsule().fill(Color(hex: callout.accentHex)))
            .overlay(Capsule().stroke(Color.white, lineWidth: 2.5))
            .shadow(color: Color.black.opacity(0.32), radius: 6, y: 3)
            .padding(.top, 8)
    }

    private func teamBattleTopBar(_ score: TeamScoreSnapshot) -> some View {
        let total = max(0.1, score.bluePercentage + score.redPercentage)
        let blueRatio = CGFloat(min(0.92, max(0.08, score.bluePercentage / total)))
        let seconds = hudState.remainingSeconds ?? 0

        return VStack(spacing: 5) {
            HStack {
                Text("BLUE \(L10n.percentageText(score.bluePercentage))")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(hex: 0x25_63_EB)))

                Spacer()

                Text("\(seconds)s")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(hex: 0xFA_CC_15)))

                Spacer()

                Text("RED \(L10n.percentageText(score.redPercentage))")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(hex: 0xEF_44_44)))
            }

            GeometryReader { geo in
                HStack(spacing: 0) {
                    Color(hex: 0x25_63_EB).frame(width: geo.size.width * blueRatio)
                    Color(hex: 0xEF_44_44)
                }
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white, lineWidth: 2))
            }
            .frame(height: 12)
        }
    }

    private var topProgressBar: some View {
        HStack(spacing: 8) {
            GeometryReader { geo in
                let target = max(1.0, hudState.targetPercentage)
                let fraction = CGFloat(min(1.0, max(0.0, hudState.percentage / target)))
                let barColors = [Color(hex: playerSkinHex), Color(hex: 0xFA_CC_15)]
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(hex: 0x1E_3A_8A))
                        .overlay(Capsule().stroke(Color.white, lineWidth: 2.2))

                    Capsule()
                        .fill(LinearGradient(colors: barColors, startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(28, geo.size.width * fraction))
                        .padding(2)

                    Text(progressBarLabel())
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 28)

            Image(systemName: "star.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(Color(hex: 0xFA_CC_15))
                .padding(7)
                .background(Circle().fill(Color(hex: 0x1E_3A_8A)))
                .overlay(Circle().stroke(Color.white, lineWidth: 2))
        }
    }

    private func progressBarLabel() -> String {
        let pctText = L10n.percentageText(hudState.percentage)
        if let stage = hudState.stageTitle {
            return "\(stage) • \(pctText)"
        }
        return pctText
    }

    private var leftActionCluster: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundColor(Color(hex: 0xEF_44_44))
                Text("\(hudState.kills)")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.95)))
            .overlay(Capsule().stroke(Color(hex: 0x1E_3A_8A), lineWidth: 1.8))

            Button(action: onTogglePause) {
                Image(systemName: hudState.gameState == .paused ? "play.fill" : "pause.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Circle().fill(Color(hex: 0x1D_4E_D8)))
                    .overlay(Circle().stroke(Color.white, lineWidth: 1.8))
            }
        }
    }

    private var leaderboardStack: some View {
        VStack(alignment: .trailing, spacing: 4) {
            ForEach(hudState.leaderboard.topFive.prefix(4)) { entry in
                leaderboardRow(entry)
            }

            if let playerExtra = hudState.leaderboard.playerOutsideTopFive {
                leaderboardRow(playerExtra)
            }
        }
    }

    private func leaderboardRow(_ entry: LeaderboardEntry) -> some View {
        HStack(spacing: 5) {
            if entry.rank == 1 {
                Image(systemName: "crown.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
            } else {
                Text("#\(entry.rank)")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }

            Circle()
                .fill(Color(hex: entry.colorHex))
                .frame(width: 9, height: 9)
                .overlay(Circle().stroke(Color.white, lineWidth: 1))

            Text(entry.name)
                .font(.system(size: 11, weight: entry.isPlayer ? .black : .bold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(width: 52, alignment: .leading)

            Text(L10n.percentageText(entry.percentage))
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 44, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color(hex: entry.colorHex).opacity(entry.isPlayer ? 0.96 : 0.85)))
        .overlay(
            Capsule().stroke(Color.white, lineWidth: entry.isPlayer ? 2.2 : 1.2)
        )
    }

    private var pauseOverlay: some View {
        VStack(spacing: 16) {
            Text(L10n.pausedTitle)
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundColor(.white)

            HStack(spacing: 12) {
                Button(action: onTogglePause) {
                    Text(L10n.resumeButton)
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color(hex: 0x22_C5_5E)))
                        .overlay(Capsule().stroke(Color.white, lineWidth: 2))
                }

                Button(action: onRestart) {
                    Text(L10n.restartButton)
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color(hex: 0x25_63_EB)))
                        .overlay(Capsule().stroke(Color.white, lineWidth: 2))
                }
            }

            Button(action: onExitHome) {
                Text("Home")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.22)))
            }
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color(hex: 0x02_84_C7).opacity(0.96)))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white, lineWidth: 2.5))
    }
}
