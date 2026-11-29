import SwiftUI

/// Seasonal Events screen featuring Halloween & Christmas limited-time arenas and exclusive skin rewards.
struct EventsView: View {
    @ObservedObject var store: PlayerProfileStore
    let onPlayEvent: (SeasonalEvent) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: 0x1E_1B_4B), Color(hex: 0x09_0E_1F)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        ForEach(SeasonalEventCatalog.all) { event in
                            eventCard(event)
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Seasonal Events")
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

    private func eventCard(_ event: SeasonalEvent) -> some View {
        let points = store.eventPoints(for: event.id)
        let maxPts = event.milestones.last?.requiredPoints ?? 600

        return VStack(alignment: .leading, spacing: 12) {
            eventHeader(event)

            Text(event.subtitle)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.86))

            eventProgressBar(points: points, maxPoints: maxPts, accentHex: event.accentHex)

            HStack(spacing: 8) {
                ForEach(event.milestones) { milestone in
                    milestoneTile(milestone, event: event, currentPoints: points)
                }
            }

            Button {
                dismiss()
                onPlayEvent(event)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("PLAY \(event.title.uppercased())")
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .lineLimit(1)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Capsule().fill(Color(hex: event.accentHex)))
                .overlay(Capsule().stroke(Color.white.opacity(0.85), lineWidth: 1.5))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: event.themeHex).opacity(0.9), Color(hex: 0x0F_17_2A)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color(hex: event.accentHex).opacity(0.8), lineWidth: 2)
        )
    }

    private func eventHeader(_ event: SeasonalEvent) -> some View {
        HStack(spacing: 12) {
            Image(systemName: event.iconName)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(Color(hex: event.accentHex))
                .frame(width: 50, height: 50)
                .background(Circle().fill(Color.white.opacity(0.14)))

            VStack(alignment: .leading, spacing: 3) {
                Text(event.badgeText)
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
                Text(event.title)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            Spacer()
        }
    }

    private func eventProgressBar(points: Int, maxPoints: Int, accentHex: UInt32) -> some View {
        let progress = min(1.0, Double(points) / Double(max(1, maxPoints)))
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Event Progress")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.8))
                Spacer()
                Text("\(points) / \(maxPoints) pts")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0xFA_CC_15))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.18))
                    Capsule()
                        .fill(Color(hex: accentHex))
                        .frame(width: max(10, geo.size.width * CGFloat(progress)))
                }
            }
            .frame(height: 10)
        }
    }

    private func milestoneTile(
        _ milestone: EventMilestone,
        event: SeasonalEvent,
        currentPoints: Int
    ) -> some View {
        let skin = SkinCatalog.skin(withId: milestone.rewardSkinId)
        let claimed = store.profile.claimedEventMilestoneIds.contains(milestone.id)
        let unlocked = currentPoints >= milestone.requiredPoints

        return VStack(spacing: 6) {
            SkinAvatarView(skin: skin, size: 42)
            Text(skin.name)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
            Text("\(milestone.requiredPoints) pts")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.75))

            Button {
                store.claimEventMilestone(milestone, in: event)
            } label: {
                Text(claimed ? "Claimed" : (unlocked ? "Claim" : "Locked"))
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(
                            claimed ? Color.gray.opacity(0.45)
                                : (unlocked ? Color(hex: 0x22_C5_5E) : Color.white.opacity(0.16))
                        )
                    )
            }
            .disabled(claimed || !unlocked)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.1)))
    }
}
