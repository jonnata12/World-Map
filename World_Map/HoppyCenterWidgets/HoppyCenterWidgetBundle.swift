//
//  HoppyCenterWidgetsBundle.swift
//  HoppyCenterWidgetsExtension
//

import WidgetKit
import SwiftUI

@main
struct HoppyCenterWidgetsBundle: WidgetBundle {
    var body: some Widget {
        // Small Widgets
        BeerCounterWidget()      // Configurable: Top Countries / Top Styles / Rotate
        
        // Medium Widgets
        RecentBeersWidget()      // Recent beers list
        CountryProgressWidget()  // World Explorer
        BadgeProgressWidget()    // Badge progress
        WeeklyStatsWidget()      // Weekly bar chart
        
        // Large Widgets
        BeerJourneyWidget()      // Complete overview
        WorldMapProgressWidget() // World map with flags
        BadgeShowcaseWidget()    // Badge showcase
        ContinentExplorerWidget() // Rotating continent status
    }
}
