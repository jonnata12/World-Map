//
//  HoppyCenterWidgets.swift
//  HoppyCenterWidgetsExtension
//

import WidgetKit
import SwiftUI

// MARK: - Simple Timeline Provider

struct SimpleProvider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), beerCount: 42)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        let entry = SimpleEntry(date: Date(), beerCount: SharedDataManager.shared.getBeerCount())
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let entry = SimpleEntry(date: Date(), beerCount: SharedDataManager.shared.getBeerCount())
        let timeline = Timeline(entries: [entry], policy: .atEnd)
        completion(timeline)
    }
}

// MARK: - Simple Entry

struct SimpleEntry: TimelineEntry {
    let date: Date
    let beerCount: Int
}

// MARK: - Widget View

struct HoppyCenterWidgetsEntryView: View {
    var entry: SimpleProvider.Entry
    
    var body: some View {
        ZStack {
            Color.black
            
            VStack(spacing: 8) {
                Text("🍺")
                    .font(.system(size: 40))
                
                Text("\(entry.beerCount)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Beers")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
}

// MARK: - Widget Configuration

struct HoppyCenterWidgets: Widget {
    let kind: String = "HoppyCenterWidgets"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SimpleProvider()) { entry in
            HoppyCenterWidgetsEntryView(entry: entry)
        }
        .configurationDisplayName("Beer Counter")
        .description("Shows your total beer count.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    HoppyCenterWidgets()
} timeline: {
    SimpleEntry(date: .now, beerCount: 42)
}
