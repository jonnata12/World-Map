//
//  LargeWidgets.swift
//  HoppyCenterWidgetsExtension
//

import WidgetKit
import SwiftUI

// MARK: - 9. Beer Journey Widget (Large)

struct BeerJourneyWidget: Widget {
    let kind: String = "BeerJourneyWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MediumWidgetProvider()) { entry in
            BeerJourneyWidgetView(entry: entry)
        }
        .configurationDisplayName("Beer Journey")
        .description("Complete overview of your beer journey.")
        .supportedFamilies([.systemLarge])
    }
}

struct BeerJourneyWidgetView: View {
    var entry: MediumWidgetEntry
    
    // Helper view for beer placeholder
    private var beerPlaceholder: some View {
        Text("🍺")
            .font(.system(size: 16))
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("🍻 Beer Journey")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.orange)
                
                Spacer()
                
                if entry.currentStreak > 0 {
                    HStack(spacing: 4) {
                        Text("🔥")
                        Text("\(entry.currentStreak)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.orange)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.orange.opacity(0.2))
                    )
                }
            }
            
            // Stats row
            HStack(spacing: 20) {
                StatBox(emoji: "🍺", value: "\(entry.beerCount)", label: "Beers")
                StatBox(emoji: "🌍", value: "\(entry.countryCount)", label: "Countries")
                StatBox(emoji: "🎨", value: "\(entry.styleCount)", label: "Styles")
                StatBox(emoji: "🏆", value: "\(entry.unlockedBadges)", label: "Badges")
            }
            
            Divider()
                .background(Color.white.opacity(0.2))
            
            // Recent beers section
            VStack(alignment: .leading, spacing: 8) {
                Text("Recent Beers")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                
                if entry.recentBeers.isEmpty {
                    HStack {
                        Spacer()
                        Text("No beers logged yet")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.4))
                        Spacer()
                    }
                    .padding(.vertical, 20)
                } else {
                    ForEach(entry.recentBeers.prefix(3)) { beer in
                        HStack(spacing: 12) {
                            // Beer image from cache
                            Group {
                                if let imageData = SharedDataManager.shared.getCachedImageData(for: beer.id),
                                   let uiImage = UIImage(data: imageData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                } else {
                                    beerPlaceholder
                                }
                            }
                            .frame(width: 35, height: 35)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(beer.name)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                
                                Text("\(beer.style) • \(beer.country)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.5))
                                    .lineLimit(1)
                            }
                            
                            Spacer()
                            
                            if beer.rating > 0 {
                                HStack(spacing: 2) {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 10))
                                        .foregroundColor(.yellow)
                                    Text(String(format: "%.1f", beer.rating))
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(.yellow)
                                }
                            }
                        }
                    }
                }
            }
            
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(hex: "1a1a1a"), Color(hex: "0d0d0d")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

struct StatBox: View {
    let emoji: String
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text(emoji)
                .font(.system(size: 20))
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 10. World Map Progress Widget (Large)

struct WorldMapProgressWidget: Widget {
    let kind: String = "WorldMapProgressWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MediumWidgetProvider()) { entry in
            WorldMapProgressWidgetView(entry: entry)
        }
        .configurationDisplayName("World Map")
        .description("Visual map of your beer exploration.")
        .supportedFamilies([.systemLarge])
    }
}

struct WorldMapProgressWidgetView: View {
    var entry: MediumWidgetEntry
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("🌍 Beer Explorer")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.blue)
                
                Spacer()
                
                Text(String(format: "%.1f%%", Double(entry.countryCount) / 195.0 * 100))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.cyan)
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 12)
                    
                    RoundedRectangle(cornerRadius: 6)
                        .fill(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * CGFloat(entry.countryCount) / 195.0, height: 12)
                }
            }
            .frame(height: 12)
            
            // Stats
            HStack(spacing: 30) {
                VStack {
                    Text("\(entry.countryCount)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Countries")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                
                VStack {
                    Text("195")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.3))
                    Text("Total")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                
                VStack {
                    Text("\(195 - entry.countryCount)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.cyan)
                    Text("Remaining")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            
            Divider()
                .background(Color.white.opacity(0.2))
            
            // Countries grid
            VStack(alignment: .leading, spacing: 8) {
                Text("Countries Explored")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                
                if entry.countriesExplored.isEmpty {
                    HStack {
                        Spacer()
                        VStack(spacing: 8) {
                            Text("🗺️")
                                .font(.system(size: 40))
                            Text("Start exploring the world!")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.4))
                        }
                        Spacer()
                    }
                    .padding(.vertical, 20)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(entry.countriesExplored.prefix(18), id: \.self) { country in
                            VStack(spacing: 2) {
                                Text(CountryISOMapper.flagEmoji(from: CountryISOMapper.isoCode(from: country)))
                                    .font(.system(size: 24))
                                Text(CountryISOMapper.isoCode(from: country))
                                    .font(.system(size: 7, weight: .medium))
                                    .foregroundColor(.white.opacity(0.5))
                            }
                        }
                    }
                    
                    if entry.countriesExplored.count > 18 {
                        Text("+\(entry.countriesExplored.count - 18) more countries")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
            }
            
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(hex: "1a1a1a"), Color(hex: "0d0d0d")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

// MARK: - 11. Badge Showcase Widget (Large)

struct BadgeShowcaseWidget: Widget {
    let kind: String = "BadgeShowcaseWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BadgeWidgetProvider()) { entry in
            BadgeShowcaseWidgetView(entry: entry)
        }
        .configurationDisplayName("Badge Showcase")
        .description("Shows your badge collection.")
        .supportedFamilies([.systemLarge])
    }
}

// MARK: - Badge Widget Provider (Dedicated for better refresh)

struct BadgeWidgetEntry: TimelineEntry {
    let date: Date
    let unlockedBadges: Int
    let totalBadges: Int
    let nextBadge: SharedBadge?
    let isPlaceholder: Bool
    
    static var placeholder: BadgeWidgetEntry {
        BadgeWidgetEntry(
            date: .now,
            unlockedBadges: 0,
            totalBadges: 62,
            nextBadge: nil,
            isPlaceholder: true
        )
    }
}

struct BadgeWidgetProvider: TimelineProvider {
    typealias Entry = BadgeWidgetEntry
    
    func placeholder(in context: Context) -> BadgeWidgetEntry {
        return .placeholder
    }
    
    func getSnapshot(in context: Context, completion: @escaping (BadgeWidgetEntry) -> Void) {
        let entry = loadBadgeData()
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<BadgeWidgetEntry>) -> Void) {
        let entry = loadBadgeData()
        
        // Refresh more frequently - every 5 minutes
        let refreshDate = Calendar.current.date(byAdding: .minute, value: 5, to: Date()) ?? Date()
        
        let timeline = Timeline(entries: [entry], policy: .after(refreshDate))
        completion(timeline)
    }
    
    private func loadBadgeData() -> BadgeWidgetEntry {
        let sharedManager = SharedDataManager.shared
        
        // Load badge data using the correct methods
        let unlocked = sharedManager.getUnlockedBadgesCount()
        let total = sharedManager.getTotalBadgesCount()
        let nextBadge = sharedManager.getNextBadge()
        
        print("📊 Widget loading badge data: \(unlocked)/\(total), next: \(nextBadge?.name ?? "none")")
        
        return BadgeWidgetEntry(
            date: .now,
            unlockedBadges: unlocked,
            totalBadges: total,
            nextBadge: nextBadge,
            isPlaceholder: false
        )
    }
}

struct BadgeShowcaseWidgetView: View {
    var entry: BadgeWidgetEntry
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("🏆 Badge Collection")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.yellow)
                
                Spacer()
                
                Text("\(entry.unlockedBadges)/\(entry.totalBadges)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Progress circle
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 12)
                    .frame(width: 120, height: 120)
                
                Circle()
                    .trim(from: 0, to: CGFloat(entry.unlockedBadges) / CGFloat(max(entry.totalBadges, 1)))
                    .stroke(
                        LinearGradient(colors: [.yellow, .orange], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                
                VStack(spacing: 4) {
                    Text("🏆")
                        .font(.system(size: 30))
                    Text("\(Int(Double(entry.unlockedBadges) / Double(max(entry.totalBadges, 1)) * 100))%")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            
            // Stats
            HStack(spacing: 40) {
                VStack {
                    Text("\(entry.unlockedBadges)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.yellow)
                    Text("Unlocked")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                
                VStack {
                    Text("\(entry.totalBadges - entry.unlockedBadges)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                    Text("Remaining")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            
            // Next badge
            if let nextBadge = entry.nextBadge {
                VStack(spacing: 8) {
                    Divider()
                        .background(Color.white.opacity(0.2))
                    
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: nextBadge.categoryColor).opacity(0.2))
                                .frame(width: 50, height: 50)
                            
                            Image(systemName: nextBadge.sfSymbol)
                                .font(.system(size: 22))
                                .foregroundColor(Color(hex: nextBadge.categoryColor))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Next Badge")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                            
                            Text(nextBadge.name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                            
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color.white.opacity(0.1))
                                        .frame(height: 6)
                                    
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color(hex: nextBadge.categoryColor))
                                        .frame(width: geometry.size.width * nextBadge.progress, height: 6)
                                }
                            }
                            .frame(height: 6)
                        }
                        
                        Text("\(Int(nextBadge.progress * 100))%")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color(hex: nextBadge.categoryColor))
                    }
                }
            } else if !entry.isPlaceholder {
                // Show message when no next badge but data is loaded
                VStack(spacing: 8) {
                    Divider()
                        .background(Color.white.opacity(0.2))
                    
                    Text("Open the app to sync badge progress")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.4))
                        .padding(.vertical, 8)
                }
            }
            
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(hex: "1a1a1a"), Color(hex: "0d0d0d")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

// MARK: - 12. Continent Explorer Widget (Large) - Rotating World Map Status

struct ContinentExplorerWidget: Widget {
    let kind: String = "ContinentExplorerWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ContinentWidgetProvider()) { entry in
            ContinentExplorerWidgetView(entry: entry)
        }
        .configurationDisplayName("Continent Explorer")
        .description("Rotating view of your beer exploration by continent.")
        .supportedFamilies([.systemLarge])
    }
}

// MARK: - Continent Data

struct ContinentData: Identifiable {
    let id = UUID()
    let name: String
    let sfSymbol: String  // SF Symbol instead of emoji
    let countries: Int
    let totalCountries: Int
    let color: Color
    
    var progress: Double {
        totalCountries > 0 ? Double(countries) / Double(totalCountries) : 0
    }
    
    var percentage: Int {
        Int(progress * 100)
    }
}

// MARK: - Continent Widget Entry

struct ContinentWidgetEntry: TimelineEntry {
    let date: Date
    let totalCountries: Int
    let totalPossible: Int
    let continents: [ContinentData]
    let featuredContinentIndex: Int
    let countriesExplored: [String]
    
    var featuredContinent: ContinentData? {
        guard featuredContinentIndex < continents.count else { return nil }
        return continents[featuredContinentIndex]
    }
    
    static var placeholder: ContinentWidgetEntry {
        ContinentWidgetEntry(
            date: .now,
            totalCountries: 0,
            totalPossible: 195,
            continents: [
                ContinentData(name: "Europe", sfSymbol: "globe.europe.africa.fill", countries: 0, totalCountries: 44, color: .blue),
                ContinentData(name: "Asia", sfSymbol: "globe.asia.australia.fill", countries: 0, totalCountries: 49, color: .red),
                ContinentData(name: "Africa", sfSymbol: "globe.europe.africa.fill", countries: 0, totalCountries: 54, color: .orange),
                ContinentData(name: "North America", sfSymbol: "globe.americas.fill", countries: 0, totalCountries: 23, color: .green),
                ContinentData(name: "South America", sfSymbol: "globe.americas.fill", countries: 0, totalCountries: 12, color: .yellow),
                ContinentData(name: "Oceania", sfSymbol: "globe.asia.australia.fill", countries: 0, totalCountries: 14, color: .cyan)
            ],
            featuredContinentIndex: 0,
            countriesExplored: []
        )
    }
}

// MARK: - Continent Widget Provider

struct ContinentWidgetProvider: TimelineProvider {
    typealias Entry = ContinentWidgetEntry
    
    // Continent total countries (UN recognized)
    private let continentTotals: [String: Int] = [
        "Europe": 44,
        "Asia": 49,
        "Africa": 54,
        "North America": 23,
        "South America": 12,
        "Oceania": 14
    ]
    
    private let continentSymbols: [String: String] = [
        "Europe": "globe.europe.africa.fill",
        "Asia": "globe.asia.australia.fill",
        "Africa": "globe.europe.africa.fill",
        "North America": "globe.americas.fill",
        "South America": "globe.americas.fill",
        "Oceania": "globe.asia.australia.fill"
    ]
    
    private let continentColors: [String: Color] = [
        "Europe": .blue,
        "Asia": .red,
        "Africa": .orange,
        "North America": .green,
        "South America": .yellow,
        "Oceania": .cyan
    ]
    
    func placeholder(in context: Context) -> ContinentWidgetEntry {
        return .placeholder
    }
    
    func getSnapshot(in context: Context, completion: @escaping (ContinentWidgetEntry) -> Void) {
        let entry = loadContinentData(featuredIndex: 0)
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<ContinentWidgetEntry>) -> Void) {
        var entries: [ContinentWidgetEntry] = []
        let currentDate = Date()
        
        // Create 6 entries, one for each continent, rotating every 10 minutes
        for i in 0..<6 {
            let entryDate = Calendar.current.date(byAdding: .minute, value: i * 10, to: currentDate) ?? currentDate
            let entry = loadContinentData(featuredIndex: i, date: entryDate)
            entries.append(entry)
        }
        
        // After showing all continents, refresh
        let refreshDate = Calendar.current.date(byAdding: .hour, value: 1, to: currentDate) ?? currentDate
        
        let timeline = Timeline(entries: entries, policy: .after(refreshDate))
        completion(timeline)
    }
    
    private func loadContinentData(featuredIndex: Int, date: Date = .now) -> ContinentWidgetEntry {
        let sharedManager = SharedDataManager.shared
        let countriesExplored = sharedManager.getCountriesExplored()
        
        // Count countries per continent
        var continentCounts: [String: Int] = [:]
        for country in countriesExplored {
            let continent = CountryISOMapper.continent(from: country)
            if continent != "Unknown" {
                continentCounts[continent, default: 0] += 1
            }
        }
        
        // Build continent data
        let continentOrder = ["Europe", "Asia", "Africa", "North America", "South America", "Oceania"]
        let continents = continentOrder.map { name in
            ContinentData(
                name: name,
                sfSymbol: continentSymbols[name] ?? "globe",
                countries: continentCounts[name] ?? 0,
                totalCountries: continentTotals[name] ?? 0,
                color: continentColors[name] ?? .gray
            )
        }
        
        return ContinentWidgetEntry(
            date: date,
            totalCountries: countriesExplored.count,
            totalPossible: 195,
            continents: continents,
            featuredContinentIndex: featuredIndex % 6,
            countriesExplored: countriesExplored
        )
    }
}

// MARK: - Continent Explorer Widget View

struct ContinentExplorerWidgetView: View {
    var entry: ContinentWidgetEntry
    
    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                Text("🌍 Beer World Status")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(entry.totalCountries)/195")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.cyan)
            }
            
            // Featured Continent (Rotating)
            if let featured = entry.featuredContinent {
                FeaturedContinentView(continent: featured, countries: countriesInContinent(featured.name))
            }
            
            Divider()
                .background(Color.white.opacity(0.2))
            
            // All Continents Grid
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(entry.continents) { continent in
                    ContinentMiniCard(
                        continent: continent,
                        isFeatured: continent.name == entry.featuredContinent?.name
                    )
                }
            }
            
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(hex: "1a1a1a"), Color(hex: "0d0d0d")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private func countriesInContinent(_ continentName: String) -> [String] {
        entry.countriesExplored.filter { country in
            CountryISOMapper.continent(from: country) == continentName
        }
    }
}

// MARK: - Featured Continent View

struct FeaturedContinentView: View {
    let continent: ContinentData
    let countries: [String]
    
    var body: some View {
        HStack(spacing: 16) {
            // Progress Ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 8)
                    .frame(width: 80, height: 80)
                
                Circle()
                    .trim(from: 0, to: continent.progress)
                    .stroke(
                        continent.color,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))
                
                Image(systemName: continent.sfSymbol)
                    .font(.system(size: 28))
                    .foregroundColor(continent.color)
            }
            
            // Info
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(continent.name)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text("\(continent.percentage)%")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(continent.color)
                }
                
                Text("\(continent.countries) of \(continent.totalCountries) countries")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.6))
                
                // Country flags (up to 8)
                if !countries.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(countries.prefix(8), id: \.self) { country in
                            Text(CountryISOMapper.flag(from: country))
                                .font(.system(size: 14))
                        }
                        if countries.count > 8 {
                            Text("+\(countries.count - 8)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                } else {
                    Text("No countries explored yet")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(continent.color.opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(continent.color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Continent Mini Card

struct ContinentMiniCard: View {
    let continent: ContinentData
    let isFeatured: Bool
    
    var body: some View {
        VStack(spacing: 4) {
            // SF Symbol and progress
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 3)
                    .frame(width: 44, height: 44)
                
                Circle()
                    .trim(from: 0, to: continent.progress)
                    .stroke(continent.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 44, height: 44)
                    .rotationEffect(.degrees(-90))
                
                Image(systemName: continent.sfSymbol)
                    .font(.system(size: 16))
                    .foregroundColor(isFeatured ? continent.color : .white.opacity(0.7))
            }
            
            // Count
            Text("\(continent.countries)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(isFeatured ? continent.color : .white)
            
            // Name (abbreviated)
            Text(abbreviatedName(continent.name))
                .font(.system(size: 8, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isFeatured ? continent.color.opacity(0.1) : Color.white.opacity(0.03))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isFeatured ? continent.color.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }
    
    private func abbreviatedName(_ name: String) -> String {
        switch name {
        case "North America": return "N. America"
        case "South America": return "S. America"
        default: return name
        }
    }
}

// MARK: - Previews

#Preview("Beer Journey", as: .systemLarge) {
    BeerJourneyWidget()
} timeline: {
    MediumWidgetEntry(
        date: .now,
        beerCount: 230,
        countryCount: 58,
        styleCount: 31,
        currentStreak: 2,
        recentBeers: [
            SharedBeer(id: "1", name: "Astika", brewery: "Astika", style: "Lager", country: "Bulgaria", rating: 4.5, imageURL: nil, addedAt: Date()),
            SharedBeer(id: "2", name: "Shumensko", brewery: "Shumensko", style: "Pilsner", country: "Bulgaria", rating: 4.2, imageURL: nil, addedAt: Date()),
            SharedBeer(id: "3", name: "Corona", brewery: "Grupo Modelo", style: "Lager", country: "Mexico", rating: 3.5, imageURL: nil, addedAt: Date())
        ],
        weeklyBeers: [],
        unlockedBadges: 29,
        totalBadges: 54,
        nextBadge: SharedBadge(id: "1", name: "Beer Master", sfSymbol: "crown.fill", categoryColor: "FF9500", unlockedAt: nil, progress: 0.65, isUnlocked: false),
        countriesExplored: ["Brazil", "Mexico", "Belgium", "Germany", "USA", "Japan"]
    )
}

#Preview("World Map", as: .systemLarge) {
    WorldMapProgressWidget()
} timeline: {
    MediumWidgetEntry(
        date: .now,
        beerCount: 230,
        countryCount: 58,
        styleCount: 31,
        currentStreak: 2,
        recentBeers: [],
        weeklyBeers: [],
        unlockedBadges: 29,
        totalBadges: 54,
        nextBadge: nil,
        countriesExplored: ["Brazil", "Mexico", "Belgium", "Germany", "USA", "Japan", "Thailand", "Indonesia", "India", "Colombia", "Peru", "Ecuador", "Bulgaria", "Serbia", "Croatia", "Palestine", "Lebanon", "Azerbaijan"]
    )
}

#Preview("Badge Showcase", as: .systemLarge) {
    BadgeShowcaseWidget()
} timeline: {
    BadgeWidgetEntry(
        date: .now,
        unlockedBadges: 29,
        totalBadges: 54,
        nextBadge: SharedBadge(id: "1", name: "World Explorer", sfSymbol: "globe.americas.fill", categoryColor: "007AFF", unlockedAt: nil, progress: 0.85, isUnlocked: false),
        isPlaceholder: false
    )
}

#Preview("Continent Explorer", as: .systemLarge) {
    ContinentExplorerWidget()
} timeline: {
    ContinentWidgetEntry(
        date: .now,
        totalCountries: 59,
        totalPossible: 195,
        continents: [
            ContinentData(name: "Europe", sfSymbol: "globe.europe.africa.fill", countries: 22, totalCountries: 44, color: .blue),
            ContinentData(name: "Asia", sfSymbol: "globe.asia.australia.fill", countries: 15, totalCountries: 49, color: .red),
            ContinentData(name: "Africa", sfSymbol: "globe.europe.africa.fill", countries: 8, totalCountries: 54, color: .orange),
            ContinentData(name: "North America", sfSymbol: "globe.americas.fill", countries: 7, totalCountries: 23, color: .green),
            ContinentData(name: "South America", sfSymbol: "globe.americas.fill", countries: 5, totalCountries: 12, color: .yellow),
            ContinentData(name: "Oceania", sfSymbol: "globe.asia.australia.fill", countries: 2, totalCountries: 14, color: .cyan)
        ],
        featuredContinentIndex: 0,
        countriesExplored: ["Germany", "Belgium", "France", "Spain", "Italy", "Japan", "Thailand", "Brazil", "Mexico", "Australia"]
    )
}
