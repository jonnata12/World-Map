//
//  LockScreenWidgets.swift
//  HoppyCenterWidgetsExtension
//

import WidgetKit
import SwiftUI

// MARK: - Lock Screen Entry

struct LockScreenEntry: TimelineEntry {
    let date: Date
    let beerCount: Int
    let currentStreak: Int
    let countryCount: Int
}

// MARK: - Lock Screen Provider

struct LockScreenProvider: TimelineProvider {
    func placeholder(in context: Context) -> LockScreenEntry {
        LockScreenEntry(date: Date(), beerCount: 42, currentStreak: 5, countryCount: 12)
    }
    
    func getSnapshot(in context: Context, completion: @escaping (LockScreenEntry) -> Void) {
        let manager = SharedDataManager.shared
        let entry = LockScreenEntry(
            date: Date(),
            beerCount: manager.getBeerCount(),
            currentStreak: manager.getCurrentStreak(),
            countryCount: manager.getCountryCount()
        )
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<LockScreenEntry>) -> Void) {
        let manager = SharedDataManager.shared
        let entry = LockScreenEntry(
            date: Date(),
            beerCount: manager.getBeerCount(),
            currentStreak: manager.getCurrentStreak(),
            countryCount: manager.getCountryCount()
        )
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

// MARK: - 12. Lock Screen Beer Count Widget

struct LockScreenBeerCountWidget: Widget {
    let kind: String = "LockScreenBeerCountWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockScreenProvider()) { entry in
            LockScreenBeerCountView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Beer Count")
        .description("Shows your total beer count on lock screen.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct LockScreenBeerCountView: View {
    var entry: LockScreenEntry
    @Environment(\.widgetFamily) var family
    
    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: "mug.fill")
                        .font(.system(size: 12))
                    Text("\(entry.beerCount)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
            }
        case .accessoryRectangular:
            HStack(spacing: 6) {
                Image(systemName: "mug.fill")
                    .font(.system(size: 20))
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(entry.beerCount)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("Beers Logged")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        case .accessoryInline:
            Label("\(entry.beerCount) Beers", systemImage: "mug.fill")
        default:
            Text("\(entry.beerCount)")
        }
    }
}

// MARK: - 13. Lock Screen Streak Widget

struct LockScreenStreakWidget: Widget {
    let kind: String = "LockScreenStreakWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockScreenProvider()) { entry in
            LockScreenStreakView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Streak")
        .description("Shows your logging streak on lock screen.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct LockScreenStreakView: View {
    var entry: LockScreenEntry
    @Environment(\.widgetFamily) var family
    
    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 12))
                    Text("\(entry.currentStreak)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
            }
        case .accessoryRectangular:
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 20))
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(entry.currentStreak)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text(entry.currentStreak == 1 ? "Day Streak" : "Days Streak")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        case .accessoryInline:
            Label("\(entry.currentStreak) Day Streak", systemImage: "flame.fill")
        default:
            Text("\(entry.currentStreak)")
        }
    }
}

// MARK: - 14. Lock Screen Countries Widget

struct LockScreenCountriesWidget: Widget {
    let kind: String = "LockScreenCountriesWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockScreenProvider()) { entry in
            LockScreenCountriesView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Countries")
        .description("Shows countries explored on lock screen.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct LockScreenCountriesView: View {
    var entry: LockScreenEntry
    @Environment(\.widgetFamily) var family
    
    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: "globe")
                        .font(.system(size: 12))
                    Text("\(entry.countryCount)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
            }
        case .accessoryRectangular:
            HStack(spacing: 6) {
                Image(systemName: "globe")
                    .font(.system(size: 20))
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(entry.countryCount)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("Countries")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        case .accessoryInline:
            Label("\(entry.countryCount) Countries", systemImage: "globe")
        default:
            Text("\(entry.countryCount)")
        }
    }
}

// MARK: - Previews

#Preview("Beer Count Circular", as: .accessoryCircular) {
    LockScreenBeerCountWidget()
} timeline: {
    LockScreenEntry(date: .now, beerCount: 42, currentStreak: 5, countryCount: 12)
}

#Preview("Streak Rectangular", as: .accessoryRectangular) {
    LockScreenStreakWidget()
} timeline: {
    LockScreenEntry(date: .now, beerCount: 42, currentStreak: 7, countryCount: 12)
}

#Preview("Countries Inline", as: .accessoryInline) {
    LockScreenCountriesWidget()
} timeline: {
    LockScreenEntry(date: .now, beerCount: 42, currentStreak: 5, countryCount: 12)
}
