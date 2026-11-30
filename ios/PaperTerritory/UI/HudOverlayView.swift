import SwiftUI

/// Authentic Paper.io 2 in-match HUD matching the original app:
/// top-center progress bar + star crest, top-left white kill pill, compact top-right Top 3 bars,
/// bold arcade combat callouts, and Heart Countdown Revive / Country Fill overlay.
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
                    leftKillAndPauseCluster
                    Spacer()
                    leaderboardStack
                }

                if let callout = activeCallout, hudState.gameState == .playing {
                    calloutBanner(callout)
                        .transition(.scale.combined(with: .opacity))
                }

                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)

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
        withAnimation(.spring(response: 0.25, dampingFraction: 0.62)) {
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
            .font(.system(size: 30, weight: .black, design: .rounded))
            .foregroundColor(Color(hex: 0xFF_F1_4A))
            .shadow(color: Color(hex: 0x17_2C_78), radius: 0, x: 2, y: 2)
            .shadow(color: Color(hex: 0x17_2C_78), radius: 0, x: -2, y: -2)
            .shadow(color: Color(hex: 0x17_2C_78), radius: 0, x: 2, y: -2)
            .shadow(color: Color(hex: 0x17_2C_78), radius: 0, x: -2, y: 2)
            .shadow(color: Color.black.opacity(0.35), radius: 6, y: 4)
            .padding(.top, 10)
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
        ZStack(alignment: .trailing) {
            GeometryReader { geo in
                let target = max(1.0, hudState.targetPercentage)
                let fraction = CGFloat(min(1.0, max(0.0, hudState.percentage / target)))
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(hex: 0x3B_4D_A0))
                        .overlay(Capsule().stroke(Color(hex: 0x17_2C_78), lineWidth: 2.5))

                    Capsule()
                        .fill(Color(hex: playerSkinHex))
                        .frame(width: max(26, (geo.size.width - 14) * fraction))
                        .padding(2.5)

                    Text("\(Int(hudState.percentage.rounded()))%")
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: Color(hex: 0x17_2C_78), radius: 1, y: 1)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 24)
            .padding(.trailing, 16)

            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 34, height: 34)
                    .overlay(Circle().stroke(Color(hex: 0x17_2C_78), lineWidth: 2.2))
                Image(systemName: "star.fill")
                    .font(.system(size: 17, weight: .black))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
            }
        }
        .padding(.horizontal, 18)
    }

    private var leftKillAndPauseCluster: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 32, height: 32)
                        .overlay(Circle().stroke(Color(hex: 0x3B_82_F6), lineWidth: 2))
                    Image(systemName: "bolt.circle.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Color(hex: 0x1E_3A_8A))
                }

                Text("\(hudState.kills)")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x1E_3A_8A))
                    .padding(.trailing, 10)
            }
            .padding(2)
            .background(Capsule().fill(Color.white.opacity(0.96)))
            .overlay(Capsule().stroke(Color(hex: 0x93_C5_FD), lineWidth: 2))
            .shadow(color: Color.black.opacity(0.14), radius: 4, y: 2)

            Button(action: onTogglePause) {
                Image(systemName: hudState.gameState == .paused ? "play.fill" : "pause.fill")
                    .font(.system(size: 13, weight: .black))
                    .foregroundColor(Color(hex: 0x1E_3A_8A))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.white.opacity(0.92)))
                    .overlay(Circle().stroke(Color(hex: 0x93_C5_FD), lineWidth: 2))
            }
        }
    }

    private var leaderboardStack: some View {
        let topThree = Array(hudState.leaderboard.topFive.prefix(3))
        let playerExtra = hudState.leaderboard.topFive.dropFirst(3).first(where: \.isPlayer)
            ?? hudState.leaderboard.playerOutsideTopFive
        return VStack(alignment: .trailing, spacing: 6) {
            ForEach(topThree) { entry in
                leaderboardRow(entry)
            }

            if let playerExtra {
                leaderboardRow(playerExtra)
            }
        }
    }

    private func leaderboardRow(_ entry: LeaderboardEntry) -> some View {
        HStack(spacing: 6) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white)
                    .frame(width: 28, height: 28)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(hex: entry.colorHex), lineWidth: 2)
                    )
                Circle()
                    .fill(Color(hex: entry.colorHex))
                    .frame(width: 14, height: 14)
                    .offset(y: 7)
                if entry.rank == 1 {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: 0xFA_CC_15))
                        .offset(y: -8)
                }
            }

            Text(String(format: "%.2f%%", entry.percentage))
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .shadow(color: Color.black.opacity(0.25), radius: 1, y: 1)
                .frame(minWidth: 56, alignment: .trailing)
                .padding(.trailing, 8)
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 11)
                .fill(Color(hex: entry.colorHex))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11)
                .stroke(Color.white, lineWidth: entry.isPlayer ? 2.5 : 1.5)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 3, y: 2)
    }

    private var pauseOverlay: some View {
        VStack(spacing: 16) {
            Text(L10n.pausedTitle)
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundColor(.white)

            HStack(spacing: 12) {
                Button(action: onTogglePause) {
                    Text(L10n.resumeButton)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(Color(hex: 0x22_C5_5E)))
                        .overlay(Capsule().stroke(Color.white, lineWidth: 2.2))
                }

                Button(action: onRestart) {
                    Text(L10n.restartButton)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(Color(hex: 0x25_63_EB)))
                        .overlay(Capsule().stroke(Color.white, lineWidth: 2.2))
                }
            }

            Button(action: onExitHome) {
                Text("Home")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x0F_17_2A))
                    .padding(.horizontal, 28)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(Color.white))
            }
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 26).fill(Color(hex: 0x1D_8C_FF)))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.white, lineWidth: 3))
        .shadow(color: Color.black.opacity(0.35), radius: 14, y: 6)
    }
}
