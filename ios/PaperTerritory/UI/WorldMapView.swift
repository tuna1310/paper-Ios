import SwiftUI

/// World Conquest screen showing all 6 continents (6 representative countries each, starting from Asia).
/// Match territory % accumulates cumulatively per country until 100%; conquering 6/6 unlocks the next continent.
struct WorldMapView: View {
    @ObservedObject var store: PlayerProfileStore
    let onPlayCountry: (CountryStage) -> Void

    @State private var selectedContinentId = WorldMapCatalog.continents[0].id
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    private var selectedContinent: Continent {
        WorldMapCatalog.continent(withId: selectedContinentId) ?? WorldMapCatalog.continents[0]
    }

    var body: some View {
        VStack(spacing: 12) {
            continentStrip
            continentHeaderCard

            ScrollView {
                let unlocked = WorldMapCatalog.isContinentUnlocked(
                    selectedContinent.id,
                    completedCountryIds: store.profile.completedCountryIds
                )
                if unlocked {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(selectedContinent.countries) { country in
                            countryCard(country)
                        }
                    }
                    .padding(.bottom, 24)
                } else {
                    lockedContinentBanner
                }
            }
        }
        .padding(.horizontal, 14)
    }

    private var continentStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(WorldMapCatalog.continents) { continent in
                    let unlocked = WorldMapCatalog.isContinentUnlocked(
                        continent.id,
                        completedCountryIds: store.profile.completedCountryIds
                    )
                    let done = WorldMapCatalog.completedCount(
                        in: continent,
                        completedCountryIds: store.profile.completedCountryIds
                    )
                    let selected = continent.id == selectedContinent.id

                    Button {
                        selectedContinentId = continent.id
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: unlocked ? "globe.americas.fill" : "lock.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text(continent.name)
                                .font(.system(size: 13, weight: .black, design: .rounded))
                            Text("\(done)/\(continent.countries.count)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .opacity(0.85)
                        }
                        .foregroundColor(selected ? Color(hex: 0x0F_17_2A) : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(selected ? Color(hex: 0xFA_CC_15) : Color(hex: 0x0C_4A_6E).opacity(0.6))
                        )
                    }
                }
            }
        }
    }

    private var continentHeaderCard: some View {
        let done = WorldMapCatalog.completedCount(
            in: selectedContinent,
            completedCountryIds: store.profile.completedCountryIds
        )
        let total = selectedContinent.countries.count
        return HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(selectedContinent.name)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("Fill all \(total) countries to 100% cumulatively to unlock the next continent")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.88))
            }
            Spacer()
            Text("\(done)/\(total)")
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(Color(hex: 0xFA_CC_15))
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: selectedContinent.themeHex).opacity(0.9), Color(hex: 0x0F_17_2A)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.65), lineWidth: 1.5))
    }

    private func countryCard(_ country: CountryStage) -> some View {
        let progress = store.countryProgress(for: country.id)
        let completed = progress >= 100.0
        let isActive = store.activeCountry.id == country.id

        return VStack(spacing: 8) {
            HStack {
                CountryFlagBadgeView(style: country.flag, width: 38, height: 25)
                Spacer()
                if completed {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 20))
                        .foregroundColor(Color(hex: 0x22_C5_5E))
                } else {
                    Text("\(Int(progress.rounded()))%")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(Color(hex: 0xFA_CC_15))
                }
            }

            CountryLandSilhouetteView(
                country: country,
                progressPercent: progress,
                fillHex: store.equippedSkin.palette.baseHex,
                equippedSkin: nil,
                width: 112,
                height: 56
            )

            Text(country.name)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.22))
                    Capsule()
                        .fill(completed ? Color(hex: 0x22_C5_5E) : Color(hex: 0xFA_CC_15))
                        .frame(width: max(6, geo.size.width * CGFloat(progress / 100.0)))
                }
            }
            .frame(height: 7)

            Button {
                store.selectActiveCountry(country.id)
                onPlayCountry(country)
            } label: {
                Text(completed ? "Replay" : "Play (+\(Int((100 - progress).rounded()))% left)")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(completed ? Color(hex: 0x25_63_EB) : Color(hex: 0x22_C5_5E)))
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(hex: 0x0C_4A_6E).opacity(0.65)))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    isActive ? Color(hex: 0xFA_CC_15)
                        : (completed ? Color(hex: 0x22_C5_5E) : Color.white.opacity(0.35)),
                    lineWidth: isActive ? 2.5 : 1.5
                )
        )
    }

    private var lockedContinentBanner: some View {
        let prevName = WorldMapCatalog.previousContinentName(for: selectedContinent) ?? "the previous continent"
        let lockMsg = "Conquer all 6 countries in \(prevName) (100% each) to unlock \(selectedContinent.name)."
        return VStack(spacing: 12) {
            Image(systemName: "lock.circle.fill")
                .font(.system(size: 52))
                .foregroundColor(Color(hex: 0xFA_CC_15))
            Text("\(selectedContinent.name) is Locked")
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text(lockMsg)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.88))
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color(hex: 0x0C_4A_6E).opacity(0.6)))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.45), lineWidth: 1.5))
        .padding(.top, 18)
    }
}
