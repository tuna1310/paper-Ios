import SwiftUI

/// Authentic Paper.io 2 royal-blue rounded Settings popup for rules, bot difficulty, bot count, and StoreKit restore.
struct SettingsView: View {
    @ObservedObject var store: PlayerProfileStore
    @ObservedObject var storeKit: StoreKitManager
    let onClose: () -> Void

    @State private var draft = MatchSettings.default

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture(perform: saveAndClose)

            VStack(spacing: 16) {
                VStack(spacing: 0) {
                    Text("SETTINGS")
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

                    VStack(spacing: 12) {
                        settingRow(title: "Bot Difficulty") {
                            Picker("Bot Difficulty", selection: $draft.botDifficulty) {
                                Text("Easy").tag(BotDifficulty.easy)
                                Text("Normal").tag(BotDifficulty.normal)
                                Text("Hard").tag(BotDifficulty.hard)
                            }
                            .pickerStyle(.segmented)
                        }

                        settingRow(title: "Arena Border") {
                            Picker("Arena Border", selection: $draft.edgeRule) {
                                Text("Smooth Glide").tag(EdgeRule.block)
                                Text("Eliminate").tag(EdgeRule.die)
                            }
                            .pickerStyle(.segmented)
                        }

                        settingRow(title: "Head-On Clash") {
                            Picker("Head-On Clash", selection: $draft.headOnRule) {
                                Text("Larger Wins").tag(HeadOnRule.largerTerritoryWins)
                                Text("Both Out").tag(HeadOnRule.bothDie)
                            }
                            .pickerStyle(.segmented)
                        }

                        HStack {
                            Text("Arena Bots: \(draft.botCount)")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundColor(Color(hex: 0x0F_17_2A))
                            Spacer()
                            Stepper("", value: $draft.botCount, in: 10...15)
                                .labelsHidden()
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x7D_D3_FC), lineWidth: 1.8))

                        Button {
                            Task {
                                await storeKit.restorePurchases()
                            }
                        } label: {
                            Text("Restore Purchases")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color(hex: 0x1D_8C_FF)))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white, lineWidth: 2))
                        }

                        if let status = storeKit.statusMessage {
                            Text(status)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(Color(hex: 0x1E_3A_8A))
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(16)
                    .background(Color(hex: 0xD8_F3_FF))
                }
                .clipShape(RoundedRectangle(cornerRadius: 26))
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color(hex: 0x1D_8C_FF), lineWidth: 4))
                .shadow(color: Color.black.opacity(0.32), radius: 14, y: 8)
                .padding(.horizontal, 24)

                Button(action: saveAndClose) {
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
        .onAppear {
            draft = store.profile.settings
        }
    }

    private func settingRow<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(Color(hex: 0x0F_17_2A))
            content()
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x7D_D3_FC), lineWidth: 1.8))
    }

    private func saveAndClose() {
        store.updateSettings(draft)
        onClose()
    }
}
