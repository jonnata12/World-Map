//
//  MediumWidgets.swift
//  HoppyCenterWidgetsExtension
//

import WidgetKit
import SwiftUI

// MARK: - Medium Widget Entry

struct MediumWidgetEntry: TimelineEntry {
    let date: Date
    let beerCount: Int
    let countryCount: Int
    let styleCount: Int
    let currentStreak: Int
    let recentBeers: [SharedBeer]
    let weeklyBeers: [WeeklyBeerData]
    let unlockedBadges: Int
    let totalBadges: Int
    let nextBadge: SharedBadge?
    let countriesExplored: [String]
}

// MARK: - Medium Widget Provider

struct MediumWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> MediumWidgetEntry {
        MediumWidgetEntry(
            date: Date(),
            beerCount: 42,
            countryCount: 12,
            styleCount: 15,
            currentStreak: 5,
            recentBeers: [],
            weeklyBeers: [],
            unlockedBadges: 10,
            totalBadges: 54,
            nextBadge: nil,
            countriesExplored: ["United States", "Germany", "Belgium"]
        )
    }
    
    func getSnapshot(in context: Context, completion: @escaping (MediumWidgetEntry) -> Void) {
        let entry = createEntry()
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<MediumWidgetEntry>) -> Void) {
        let entry = createEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
    
    private func createEntry() -> MediumWidgetEntry {
        let manager = SharedDataManager.shared
        
        return MediumWidgetEntry(
            date: Date(),
            beerCount: manager.getBeerCount(),
            countryCount: manager.getCountryCount(),
            styleCount: manager.getStyleCount(),
            currentStreak: manager.getCurrentStreak(),
            recentBeers: manager.getRecentBeers(),
            weeklyBeers: manager.getWeeklyBeers(),
            unlockedBadges: manager.getUnlockedBadgesCount(),
            totalBadges: manager.getTotalBadgesCount(),
            nextBadge: manager.getNextBadge(),
            countriesExplored: manager.getCountriesExplored()
        )
    }
}

// MARK: - Country Flag Helper

func countryToFlag(_ country: String) -> String {
    return CountryISOMapper.flag(from: country)
}

// MARK: - 5. Recent Beers Widget

struct RecentBeersWidget: Widget {
    let kind: String = "RecentBeersWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MediumWidgetProvider()) { entry in
            RecentBeersWidgetView(entry: entry)
        }
        .configurationDisplayName("Recent Beers")
        .description("Shows your recently logged beers.")
        .supportedFamilies([.systemMedium])
    }
}

struct RecentBeersWidgetView: View {
    var entry: MediumWidgetEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("🍺 Recent Beers")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.orange)
                
                Spacer()
                
                Text("\(entry.beerCount) total")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            if entry.recentBeers.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Text("🍻")
                            .font(.system(size: 30))
                        Text("No beers yet")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    Spacer()
                }
                .padding(.vertical, 10)
            } else {
                HStack(spacing: 12) {
                    ForEach(entry.recentBeers.prefix(3)) { beer in
                        VStack(spacing: 4) {
                            // Beer image from cache
                            Group {
                                if let imageData = SharedDataManager.shared.getCachedImageData(for: beer.id),
                                   let uiImage = UIImage(data: imageData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                } else {
                                    Text("🍺")
                                        .font(.system(size: 20))
                                }
                            }
                            .frame(width: 45, height: 45)
                            
                            Text(beer.name)
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(.white)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .frame(width: 60)
                            
                            if beer.rating > 0 {
                                HStack(spacing: 1) {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 7))
                                        .foregroundColor(.yellow)
                                    Text(String(format: "%.1f", beer.rating))
                                        .font(.system(size: 8, weight: .medium))
                                        .foregroundColor(.yellow)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(12)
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

// MARK: - 6. Country Progress Widget

struct CountryProgressWidget: Widget {
    let kind: String = "CountryProgressWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MediumWidgetProvider()) { entry in
            CountryProgressWidgetView(entry: entry)
        }
        .configurationDisplayName("World Explorer")
        .description("Shows your beer world exploration.")
        .supportedFamilies([.systemMedium])
    }
}

struct CountryProgressWidgetView: View {
    var entry: MediumWidgetEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("🌍 Beer World Explorer")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.blue)
                
                Spacer()
                
                Text("\(entry.countryCount)/195 countries")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * CGFloat(entry.countryCount) / 195.0, height: 8)
                }
            }
            .frame(height: 8)
            
            // Country flags - using the helper function
            if !entry.countriesExplored.isEmpty {
                HStack(spacing: 4) {
                    ForEach(entry.countriesExplored.prefix(10), id: \.self) { country in
                        Text(countryToFlag(country))
                            .font(.system(size: 18))
                    }
                    
                    if entry.countriesExplored.count > 10 {
                        Text("+\(entry.countriesExplored.count - 10)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
            } else {
                Text("Start your beer journey!")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Percentage
            Text(String(format: "%.1f%% of the world explored", Double(entry.countryCount) / 195.0 * 100))
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.cyan)
        }
        .padding(12)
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

// MARK: - 7. Badge Progress Widget

struct BadgeProgressWidget: Widget {
    let kind: String = "BadgeProgressWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MediumWidgetProvider()) { entry in
            BadgeProgressWidgetView(entry: entry)
        }
        .configurationDisplayName("Badge Progress")
        .description("Shows your badge collection progress.")
        .supportedFamilies([.systemMedium])
    }
}

struct BadgeProgressWidgetView: View {
    var entry: MediumWidgetEntry
    
    var body: some View {
        HStack(spacing: 16) {
            // Left side - Progress circle
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 8)
                        .frame(width: 70, height: 70)
                    
                    Circle()
                        .trim(from: 0, to: CGFloat(entry.unlockedBadges) / CGFloat(max(entry.totalBadges, 1)))
                        .stroke(
                            LinearGradient(colors: [.yellow, .orange], startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 70, height: 70)
                        .rotationEffect(.degrees(-90))
                    
                    VStack(spacing: 0) {
                        Text("🏆")
                            .font(.system(size: 20))
                        Text("\(entry.unlockedBadges)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }
                }
                
                Text("\(entry.unlockedBadges)/\(entry.totalBadges)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Right side - Next badge
            VStack(alignment: .leading, spacing: 8) {
                Text("🎖️ Badge Progress")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.yellow)
                
                if let nextBadge = entry.nextBadge {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: nextBadge.categoryColor).opacity(0.2))
                                .frame(width: 40, height: 40)
                            
                            Image(systemName: nextBadge.sfSymbol)
                                .font(.system(size: 18))
                                .foregroundColor(Color(hex: nextBadge.categoryColor))
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Next: \(nextBadge.name)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white)
                            
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Color.white.opacity(0.1))
                                        .frame(height: 4)
                                    
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Color(hex: nextBadge.categoryColor))
                                        .frame(width: geometry.size.width * nextBadge.progress, height: 4)
                                }
                            }
                            .frame(height: 4)
                            
                            Text("\(Int(nextBadge.progress * 100))% complete")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                } else {
                    Text("Keep logging beers!")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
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

// MARK: - 8. Weekly Stats Widget

struct WeeklyStatsWidget: Widget {
    let kind: String = "WeeklyStatsWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MediumWidgetProvider()) { entry in
            WeeklyStatsWidgetView(entry: entry)
        }
        .configurationDisplayName("Weekly Stats")
        .description("Shows your beer logging activity this week.")
        .supportedFamilies([.systemMedium])
    }
}

struct WeeklyStatsWidgetView: View {
    var entry: MediumWidgetEntry
    
    private var weeklyTotal: Int {
        entry.weeklyBeers.reduce(0) { $0 + $1.count }
    }
    
    private var maxCount: Int {
        entry.weeklyBeers.map { $0.count }.max() ?? 1
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("📊 This Week")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.green)
                
                Spacer()
                
                Text("\(weeklyTotal) beers")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Bar chart
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(entry.weeklyBeers, id: \.day) { dayData in
                    VStack(spacing: 4) {
                        // Bar
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                dayData.count > 0
                                    ? LinearGradient(colors: [.green, .mint], startPoint: .bottom, endPoint: .top)
                                    : LinearGradient(colors: [Color.white.opacity(0.1), Color.white.opacity(0.1)], startPoint: .bottom, endPoint: .top)
                            )
                            .frame(width: 30, height: maxCount > 0 ? CGFloat(dayData.count) / CGFloat(maxCount) * 50 + 4 : 4)
                        
                        // Count
                        if dayData.count > 0 {
                            Text("\(dayData.count)")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white)
                        }
                        
                        // Day label
                        Text(dayData.day)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 80)
        }
        .padding(12)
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

// MARK: - Previews

#Preview("Recent Beers", as: .systemMedium) {
    RecentBeersWidget()
} timeline: {
    MediumWidgetEntry(
        date: .now,
        beerCount: 230,
        countryCount: 58,
        styleCount: 31,
        currentStreak: 2,
        recentBeers: [
            SharedBeer(id: "1", name: "Pilsner Urquell", brewery: "Pilsner", style: "Pilsner", country: "Czech Republic", rating: 4.5, imageURL: nil, addedAt: Date()),
            SharedBeer(id: "2", name: "Guinness", brewery: "Guinness", style: "Stout", country: "Ireland", rating: 4.8, imageURL: nil, addedAt: Date()),
            SharedBeer(id: "3", name: "Heineken", brewery: "Heineken", style: "Lager", country: "Netherlands", rating: 3.5, imageURL: nil, addedAt: Date())
        ],
        weeklyBeers: [],
        unlockedBadges: 29,
        totalBadges: 54,
        nextBadge: nil,
        countriesExplored: []
    )
}

#Preview("Country Progress", as: .systemMedium) {
    CountryProgressWidget()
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
        countriesExplored: ["Brazil", "Mexico", "Belgium", "Germany", "USA", "Japan", "Thailand", "Indonesia", "India", "Colombia", "Peru", "Ecuador"]
    )
}

#Preview("Weekly Stats", as: .systemMedium) {
    WeeklyStatsWidget()
} timeline: {
    MediumWidgetEntry(
        date: .now,
        beerCount: 230,
        countryCount: 58,
        styleCount: 31,
        currentStreak: 2,
        recentBeers: [],
        weeklyBeers: [
            WeeklyBeerData(day: "Mon", count: 2, date: Date()),
            WeeklyBeerData(day: "Tue", count: 0, date: Date()),
            WeeklyBeerData(day: "Wed", count: 3, date: Date()),
            WeeklyBeerData(day: "Thu", count: 1, date: Date()),
            WeeklyBeerData(day: "Fri", count: 4, date: Date()),
            WeeklyBeerData(day: "Sat", count: 5, date: Date()),
            WeeklyBeerData(day: "Sun", count: 2, date: Date())
        ],
        unlockedBadges: 29,
        totalBadges: 54,
        nextBadge: nil,
        countriesExplored: []
    )
}
