//
//  SmallWidgets.swift
//  HoppyCenterWidgetsExtension
//

import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Shared Entry for Small Widgets

struct SmallWidgetEntry: TimelineEntry {
    let date: Date
    let beerCount: Int
    let countryCount: Int
    let styleCount: Int
    let currentStreak: Int
    let randomBeer: SharedBeer?
    let topCountries: [CountryBeerCount]
    let topStyles: [StyleBeerCount]
    let displayMode: BeerCounterDisplayMode
}

// MARK: - Display Mode

enum BeerCounterDisplayMode: String {
    case topCountries
    case topStyles
    case randomBeer
}

// MARK: - Widget Configuration Intent

enum DisplayModeOption: String, AppEnum {
    case rotate = "rotate"
    case topCountries = "topCountries"
    case topStyles = "topStyles"
    case randomBeer = "randomBeer"
    
    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "Display Mode"
    }
    
    static var caseDisplayRepresentations: [DisplayModeOption: DisplayRepresentation] {
        [
            .rotate: "Rotate (Every 2 hours)",
            .topCountries: "Top Countries",
            .topStyles: "Top Styles",
            .randomBeer: "Random Beer"
        ]
    }
}

struct BeerCounterConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Beer Counter Display"
    static var description = IntentDescription("Choose what to display in the widget")
    
    @Parameter(title: "Display Mode", default: .rotate)
    var displayMode: DisplayModeOption
}

// MARK: - Small Widget Provider (Configurable)

struct SmallWidgetProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SmallWidgetEntry {
        SmallWidgetEntry(
            date: Date(),
            beerCount: 230,
            countryCount: 58,
            styleCount: 31,
            currentStreak: 5,
            randomBeer: nil,
            topCountries: [
                CountryBeerCount(country: "United States", count: 45, flag: "🇺🇸"),
                CountryBeerCount(country: "Germany", count: 32, flag: "🇩🇪"),
                CountryBeerCount(country: "Belgium", count: 28, flag: "🇧🇪")
            ],
            topStyles: [
                StyleBeerCount(style: "IPA", count: 52),
                StyleBeerCount(style: "Lager", count: 38),
                StyleBeerCount(style: "Stout", count: 25)
            ],
            displayMode: .topCountries
        )
    }
    
    func snapshot(for configuration: BeerCounterConfigurationIntent, in context: Context) async -> SmallWidgetEntry {
        return createEntry(for: configuration)
    }
    
    func timeline(for configuration: BeerCounterConfigurationIntent, in context: Context) async -> Timeline<SmallWidgetEntry> {
        var entries: [SmallWidgetEntry] = []
        let currentDate = Date()
        
        if configuration.displayMode == .rotate {
            // Create entries that rotate through 3 modes every 2 hours
            // Countries → Styles → Random Beer → Countries → ...
            let modes: [BeerCounterDisplayMode] = [.topCountries, .topStyles, .randomBeer]
            
            for hourOffset in stride(from: 0, to: 24, by: 2) {
                let entryDate = Calendar.current.date(byAdding: .hour, value: hourOffset, to: currentDate)!
                let modeIndex = (hourOffset / 2) % 3
                let entry = createEntry(
                    for: configuration,
                    date: entryDate,
                    forceMode: modes[modeIndex]
                )
                entries.append(entry)
            }
            
            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 2, to: currentDate)!
            return Timeline(entries: entries, policy: .after(nextUpdate))
            
        } else if configuration.displayMode == .randomBeer {
            // Random beer mode: change every 12 minutes
            // Create 10 entries for the next 2 hours (120 min / 12 min = 10 entries)
            let recentBeers = SharedDataManager.shared.getRecentBeers()
            var shuffledBeers = recentBeers.shuffled()
            
            for i in 0..<10 {
                let entryDate = Calendar.current.date(byAdding: .minute, value: i * 12, to: currentDate)!
                
                // Cycle through shuffled beers, reshuffle if needed
                if shuffledBeers.isEmpty {
                    shuffledBeers = recentBeers.shuffled()
                }
                let randomBeer = shuffledBeers.isEmpty ? nil : shuffledBeers.removeFirst()
                
                let entry = createEntry(
                    for: configuration,
                    date: entryDate,
                    forceMode: .randomBeer,
                    specificBeer: randomBeer
                )
                entries.append(entry)
            }
            
            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 2, to: currentDate)!
            return Timeline(entries: entries, policy: .after(nextUpdate))
            
        } else {
            // Single entry for fixed mode (countries or styles)
            let entry = createEntry(for: configuration)
            entries.append(entry)
            
            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 2, to: currentDate)!
            return Timeline(entries: entries, policy: .after(nextUpdate))
        }
    }
    
    private func createEntry(
        for configuration: BeerCounterConfigurationIntent,
        date: Date = Date(),
        forceMode: BeerCounterDisplayMode? = nil,
        specificBeer: SharedBeer? = nil
    ) -> SmallWidgetEntry {
        let manager = SharedDataManager.shared
        let recentBeers = manager.getRecentBeers()
        let randomBeer = specificBeer ?? recentBeers.randomElement()
        
        // Get top countries and styles from SharedDataManager
        var topCountries = manager.getTopCountries()
        var topStyles = manager.getTopStyles()
        
        // Debug: Print what we got
        print("🔍 Widget loading - topCountries: \(topCountries.count), topStyles: \(topStyles.count)")
        
        // Fallback: If no top countries saved, calculate from recent beers
        if topCountries.isEmpty && !recentBeers.isEmpty {
            var countryCount: [String: Int] = [:]
            for beer in recentBeers {
                if !beer.country.isEmpty {
                    countryCount[beer.country, default: 0] += 1
                }
            }
            topCountries = countryCount
                .sorted { $0.value > $1.value }
                .prefix(3)
                .map { CountryBeerCount(country: $0.key, count: $0.value, flag: CountryISOMapper.flagEmoji(from: CountryISOMapper.isoCode(from: $0.key))) }
            print("🔍 Widget: Calculated fallback topCountries: \(topCountries.count)")
        }
        
        // Fallback: If no top styles saved, calculate from recent beers
        if topStyles.isEmpty && !recentBeers.isEmpty {
            var styleCount: [String: Int] = [:]
            for beer in recentBeers {
                if !beer.style.isEmpty {
                    styleCount[beer.style, default: 0] += 1
                }
            }
            topStyles = styleCount
                .sorted { $0.value > $1.value }
                .prefix(3)
                .map { StyleBeerCount(style: $0.key, count: $0.value) }
            print("🔍 Widget: Calculated fallback topStyles: \(topStyles.count)")
        }
        
        let displayMode: BeerCounterDisplayMode
        if let forced = forceMode {
            displayMode = forced
        } else {
            switch configuration.displayMode {
            case .rotate, .topCountries:
                displayMode = .topCountries
            case .topStyles:
                displayMode = .topStyles
            case .randomBeer:
                displayMode = .randomBeer
            }
        }
        
        return SmallWidgetEntry(
            date: date,
            beerCount: manager.getBeerCount(),
            countryCount: manager.getCountryCount(),
            styleCount: manager.getStyleCount(),
            currentStreak: manager.getCurrentStreak(),
            randomBeer: randomBeer,
            topCountries: topCountries,
            topStyles: topStyles,
            displayMode: displayMode
        )
    }
}

// MARK: - Country Flag Helper (using CountryISOMapper)

/// Convert country name to flag emoji using CountryISOMapper
func countryToFlagSmall(_ country: String) -> String {
    return CountryISOMapper.flagEmoji(from: CountryISOMapper.isoCode(from: country))
}

// MARK: - Short Country Name Helper

func shortCountryName(_ name: String) -> String {
    return CountryISOMapper.shortName(from: name)
}

// MARK: - 1. Beer Counter Widget (Configurable - Flighty Style)

struct BeerCounterWidget: Widget {
    let kind: String = "BeerCounterWidget"
    
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: BeerCounterConfigurationIntent.self, provider: SmallWidgetProvider()) { entry in
            BeerCounterWidgetView(entry: entry)
        }
        .configurationDisplayName("Beer Tracking")
        .description("See interesting stats and special moments from your beer collection.")
        .supportedFamilies([.systemSmall])
    }
}

struct BeerCounterWidgetView: View {
    var entry: SmallWidgetEntry
    
    private var maxCount: Int {
        if entry.displayMode == .topCountries {
            return entry.topCountries.first?.count ?? 1
        } else {
            return entry.topStyles.first?.count ?? 1
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Different layout for Random Beer mode
            if entry.displayMode == .randomBeer, let beer = entry.randomBeer {
                // Random Beer Header
                Text("Recent Beers")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.bottom, 8)
                
                // Random Beer Content (larger)
                RandomBeerRow(beer: beer)
                
            } else {
                // Standard layout for Countries/Styles
                // Header
                Text("Total Beers")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
                
                // Big number
                Text("\(entry.beerCount)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.top, -4)
                    .padding(.bottom, 8)
                
                // Content based on display mode
                if entry.displayMode == .topCountries && !entry.topCountries.isEmpty {
                    // Top Countries
                    VStack(spacing: 6) {
                        ForEach(entry.topCountries.prefix(3)) { country in
                            CountryRow(
                                flag: country.flag,
                                name: country.country,
                                count: country.count,
                                maxCount: maxCount
                            )
                        }
                    }
                } else if entry.displayMode == .topStyles && !entry.topStyles.isEmpty {
                    // Top Styles
                    VStack(spacing: 6) {
                        ForEach(entry.topStyles.prefix(3)) { style in
                            StyleRow(
                                name: style.style,
                                count: style.count,
                                maxCount: maxCount
                            )
                        }
                    }
                } else {
                    // Fallback: Show basic stats when no top items available
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            Text("🌍")
                                .font(.system(size: 12))
                            Text("\(entry.countryCount) countries")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.7))
                        }
                        HStack(spacing: 4) {
                            Text("🍺")
                                .font(.system(size: 12))
                            Text("\(entry.styleCount) styles")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.7))
                        }
                        if entry.currentStreak > 0 {
                            HStack(spacing: 4) {
                                Text("🔥")
                                    .font(.system(size: 12))
                                Text("\(entry.currentStreak) day streak")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.white.opacity(0.7))
                            }
                        }
                    }
                }
            }
            
            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) {
            Color.black
        }
    }
}

// MARK: - Country Row (Flag Only)

struct CountryRow: View {
    let flag: String
    let name: String
    let count: Int
    let maxCount: Int
    
    private var fillRatio: CGFloat {
        CGFloat(count) / CGFloat(max(maxCount, 1))
    }
    
    var body: some View {
        HStack(spacing: 6) {
            Text(flag)
                .font(.system(size: 16))
            
            // Progress bar
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white.opacity(0.2))
                    .frame(height: 4)
                
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 60 * fillRatio, height: 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("\(count)")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 28, alignment: .trailing)
        }
    }
}

// MARK: - Style Row (Compact)

struct StyleRow: View {
    let name: String
    let count: Int
    let maxCount: Int
    
    private var shortName: String {
        if name.count > 12 {
            return String(name.prefix(11)) + "…"
        }
        return name
    }
    
    private var fillRatio: CGFloat {
        CGFloat(count) / CGFloat(max(maxCount, 1))
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Text(shortName)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(1)
            
            Spacer(minLength: 2)
            
            // Progress bar
            ZStack(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 30, height: 3)
                
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 30 * fillRatio, height: 3)
            }
            .frame(width: 30, height: 3)
            
            Text("\(count)")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 24, alignment: .trailing)
        }
    }
}

// MARK: - Random Beer Row (Compact for rotation)

struct RandomBeerRow: View {
    let beer: SharedBeer
    
    var body: some View {
        VStack(spacing: 6) {
            // Beer image - centered
            Group {
                if let imageData = SharedDataManager.shared.getCachedImageData(for: beer.id),
                   let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else {
                    Text("🍺")
                        .font(.system(size: 40))
                }
            }
            .frame(height: 70)
            
            // Beer name - full width
            Text(beer.name)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            
            // Style + Flag + Rating row
            HStack(spacing: 6) {
                Text(beer.style)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(1)
                
                Text("•")
                    .font(.system(size: 8))
                    .foregroundColor(.white.opacity(0.4))
                
                Text(countryToFlagSmall(beer.country))
                    .font(.system(size: 12))
                
                if beer.rating > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f", beer.rating))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.yellow)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Previews

#Preview("Beer Counter - Countries", as: .systemSmall) {
    BeerCounterWidget()
} timeline: {
    SmallWidgetEntry(
        date: .now,
        beerCount: 230,
        countryCount: 58,
        styleCount: 31,
        currentStreak: 2,
        randomBeer: SharedBeer(id: "1", name: "Pliny the Elder", brewery: "Russian River", style: "Double IPA", country: "United States", rating: 4.8, imageURL: nil, addedAt: Date()),
        topCountries: [
            CountryBeerCount(country: "United States", count: 45, flag: "🇺🇸"),
            CountryBeerCount(country: "Germany", count: 32, flag: "🇩🇪"),
            CountryBeerCount(country: "Belgium", count: 28, flag: "🇧🇪")
        ],
        topStyles: [
            StyleBeerCount(style: "IPA", count: 52),
            StyleBeerCount(style: "Lager", count: 38),
            StyleBeerCount(style: "Stout", count: 25)
        ],
        displayMode: .topCountries
    )
}

#Preview("Beer Counter - Styles", as: .systemSmall) {
    BeerCounterWidget()
} timeline: {
    SmallWidgetEntry(
        date: .now,
        beerCount: 230,
        countryCount: 58,
        styleCount: 31,
        currentStreak: 2,
        randomBeer: SharedBeer(id: "1", name: "Pliny the Elder", brewery: "Russian River", style: "Double IPA", country: "United States", rating: 4.8, imageURL: nil, addedAt: Date()),
        topCountries: [
            CountryBeerCount(country: "United States", count: 45, flag: "🇺🇸"),
            CountryBeerCount(country: "Germany", count: 32, flag: "🇩🇪"),
            CountryBeerCount(country: "Belgium", count: 28, flag: "🇧🇪")
        ],
        topStyles: [
            StyleBeerCount(style: "IPA", count: 52),
            StyleBeerCount(style: "Lager", count: 38),
            StyleBeerCount(style: "Stout", count: 25)
        ],
        displayMode: .topStyles
    )
}

#Preview("Beer Counter - Random Beer", as: .systemSmall) {
    BeerCounterWidget()
} timeline: {
    SmallWidgetEntry(
        date: .now,
        beerCount: 230,
        countryCount: 58,
        styleCount: 31,
        currentStreak: 2,
        randomBeer: SharedBeer(id: "1", name: "Pliny the Elder", brewery: "Russian River", style: "Double IPA", country: "United States", rating: 4.8, imageURL: nil, addedAt: Date()),
        topCountries: [
            CountryBeerCount(country: "United States", count: 45, flag: "🇺🇸"),
            CountryBeerCount(country: "Germany", count: 32, flag: "🇩🇪"),
            CountryBeerCount(country: "Belgium", count: 28, flag: "🇧🇪")
        ],
        topStyles: [
            StyleBeerCount(style: "IPA", count: 52),
            StyleBeerCount(style: "Lager", count: 38),
            StyleBeerCount(style: "Stout", count: 25)
        ],
        displayMode: .randomBeer
    )
}
