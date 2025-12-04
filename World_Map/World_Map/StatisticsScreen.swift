//
//  StatisticsScreen.swift
//  HoppyCenter
//

import SwiftUI

// MARK: - Time Period Enum

enum StatsPeriod: String, CaseIterable {
    case last7Days = "Last 7 days"
    case last30Days = "Last 30 days"
    case thisMonth = "This month"
    case lastMonth = "Last month"
    case thisYear = "This year"
    case lastYear = "Last year"
    case allTime = "All Time"
    
    var dateRange: (start: Date, end: Date) {
        let calendar = Calendar.current
        let now = Date()
        
        switch self {
        case .last7Days:
            let start = calendar.date(byAdding: .day, value: -7, to: now)!
            return (start, now)
            
        case .last30Days:
            let start = calendar.date(byAdding: .day, value: -30, to: now)!
            return (start, now)
            
        case .thisMonth:
            let start = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
            return (start, now)
            
        case .lastMonth:
            let thisMonthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
            let lastMonthStart = calendar.date(byAdding: .month, value: -1, to: thisMonthStart)!
            let lastMonthEnd = calendar.date(byAdding: .day, value: -1, to: thisMonthStart)!
            return (lastMonthStart, lastMonthEnd)
            
        case .thisYear:
            let start = calendar.date(from: calendar.dateComponents([.year], from: now))!
            return (start, now)
            
        case .lastYear:
            let thisYearStart = calendar.date(from: calendar.dateComponents([.year], from: now))!
            let lastYearStart = calendar.date(byAdding: .year, value: -1, to: thisYearStart)!
            let lastYearEnd = calendar.date(byAdding: .day, value: -1, to: thisYearStart)!
            return (lastYearStart, lastYearEnd)
        
        case .allTime:
            let start = Date.distantPast
            return (start, now)
        }
    }
}

// MARK: - Statistics Screen

struct StatisticsScreen: View {
    @ObservedObject var beerService: BeerService
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPeriod: StatsPeriod = .thisYear
    @State private var showPeriodPicker = false
    
    // MARK: - Filtered Data
    
    private var filteredBeers: [BeerStatItem] {
        if selectedPeriod == .allTime {
            return beerService.myBeerStats
        }
        let range = selectedPeriod.dateRange
        return beerService.myBeerStats.filter { beer in
            guard let addedDate = beer.addedAt else { return false }
            return addedDate >= range.start && addedDate <= range.end
        }
    }
    
    private var filteredCountries: Set<String> {
        Set(filteredBeers.map { $0.country }).filter { !$0.isEmpty }
    }
    
    // MARK: - Computed Stats
    
    private var totalBeers: Int {
        filteredBeers.count
    }
    
    private var totalCountries: Int {
        filteredCountries.count
    }
    
    private var averageRating: Double {
        let validRatings = filteredBeers.filter { $0.userRating > 0 }
        guard !validRatings.isEmpty else { return 0 }
        return validRatings.map { $0.userRating }.reduce(0, +) / Double(validRatings.count)
    }
    
    private var favoriteStyle: String {
        var styleCounts: [String: Int] = [:]
        for beer in filteredBeers where !beer.beerStyle.isEmpty {
            styleCounts[beer.beerStyle, default: 0] += 1
        }
        return styleCounts.max(by: { $0.value < $1.value })?.key ?? "N/A"
    }
    
    // Beers by style for pie chart
    private var beersByStyle: [(style: String, count: Int)] {
        var styleCounts: [String: Int] = [:]
        for beer in filteredBeers {
            let style = beer.beerStyle.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = style.isEmpty ? "Unknown" : style
            styleCounts[key, default: 0] += 1
        }
        return styleCounts.map { (style: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }
    
    // Beers by country for bar chart
    private var beersByCountry: [(country: String, count: Int, iso: String)] {
        var countryCounts: [String: Int] = [:]
        for beer in filteredBeers where !beer.country.isEmpty {
            countryCounts[beer.country, default: 0] += 1
        }
        return countryCounts.map { countryName, count in
            let iso = CountryISOMapper.isoCode(from: countryName)
            return (country: countryName, count: count, iso: iso)
        }
        .sorted { $0.count > $1.count }
    }
    
    // Rating distribution
    private var ratingDistribution: [Int: Int] {
        var distribution: [Int: Int] = [1: 0, 2: 0, 3: 0, 4: 0, 5: 0]
        for beer in filteredBeers where beer.userRating > 0 {
            let roundedRating = min(5, max(1, Int(beer.userRating.rounded())))
            distribution[roundedRating, default: 0] += 1
        }
        return distribution
    }
    
    // Timeline data (beers per month)
    private var timelineData: [(month: String, count: Int)] {
        let calendar = Calendar.current
        let range = selectedPeriod.dateRange
        
        var monthCounts: [String: Int] = [:]
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM\nyy"
        
        for beer in filteredBeers {
            guard let date = beer.addedAt else { continue }
            let monthKey = dateFormatter.string(from: date)
            monthCounts[monthKey, default: 0] += 1
        }
        
        var allMonths: [(month: String, count: Int)] = []
        var currentDate = range.start
        var seenMonths: Set<String> = []
        
        while currentDate <= range.end {
            let monthKey = dateFormatter.string(from: currentDate)
            if !seenMonths.contains(monthKey) {
                seenMonths.insert(monthKey)
                allMonths.append((month: monthKey, count: monthCounts[monthKey] ?? 0))
            }
            currentDate = calendar.date(byAdding: .month, value: 1, to: currentDate) ?? range.end
        }
        
        return Array(allMonths.suffix(6))
    }
    
    // Records
    private var highestRatedBeer: BeerStatItem? {
        filteredBeers.filter { $0.userRating > 0 }.max(by: { $0.userRating < $1.userRating })
    }
    
    private var lowestRatedBeer: BeerStatItem? {
        filteredBeers.filter { $0.userRating > 0 }.min(by: { $0.userRating < $1.userRating })
    }
    
    private var firstBeer: BeerStatItem? {
        filteredBeers.filter { $0.addedAt != nil }.min(by: { ($0.addedAt ?? Date()) < ($1.addedAt ?? Date()) })
    }
    
    private var mostRecentBeer: BeerStatItem? {
        filteredBeers.filter { $0.addedAt != nil }.max(by: { ($0.addedAt ?? Date()) < ($1.addedAt ?? Date()) })
    }
    
    private var topRatedCountry: (country: String, iso: String, rating: Double)? {
        var countryRatings: [String: [Double]] = [:]
        for beer in filteredBeers where beer.userRating > 0 && !beer.country.isEmpty {
            countryRatings[beer.country, default: []].append(beer.userRating)
        }
        let countryAvgs = countryRatings.mapValues { $0.reduce(0, +) / Double($0.count) }
        if let top = countryAvgs.max(by: { $0.value < $1.value }) {
            let iso = CountryISOMapper.isoCode(from: top.key)
            return (country: top.key, iso: iso, rating: top.value)
        }
        return nil
    }
    
    // Fun facts - existing
    private var mostProductiveMonth: (month: String, count: Int)? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM yyyy"
        var monthCounts: [String: Int] = [:]
        for beer in filteredBeers {
            if let date = beer.addedAt {
                let monthKey = dateFormatter.string(from: date)
                monthCounts[monthKey, default: 0] += 1
            }
        }
        return monthCounts.max(by: { $0.value < $1.value }).map { (month: $0.key, count: $0.value) }
    }
    
    private var highestRatedStyle: (style: String, rating: Double)? {
        var styleRatings: [String: [Double]] = [:]
        for beer in filteredBeers where beer.userRating > 0 && !beer.beerStyle.isEmpty {
            styleRatings[beer.beerStyle, default: []].append(beer.userRating)
        }
        let styleAvgs = styleRatings.mapValues { $0.reduce(0, +) / Double($0.count) }
        return styleAvgs.max(by: { $0.value < $1.value }).map { (style: $0.key, rating: $0.value) }
    }
    
    // MARK: - NEW Fun Facts Computed Properties
    
    // 1. Most Active Day
    private var mostActiveDay: String {
        let calendar = Calendar.current
        var dayCounts: [Int: Int] = [:]
        
        for beer in filteredBeers {
            if let date = beer.addedAt {
                let weekday = calendar.component(.weekday, from: date)
                dayCounts[weekday, default: 0] += 1
            }
        }
        
        if let topDay = dayCounts.max(by: { $0.value < $1.value }) {
            let dayNames = ["", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
            return dayNames[topDay.key]
        }
        return "N/A"
    }
    
    // 2. Most Active Month
    private var mostActiveMonth: (month: String, count: Int)? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMMM"
        var monthCounts: [String: Int] = [:]
        
        for beer in filteredBeers {
            if let date = beer.addedAt {
                let monthKey = dateFormatter.string(from: date)
                monthCounts[monthKey, default: 0] += 1
            }
        }
        
        return monthCounts.max(by: { $0.value < $1.value }).map { (month: $0.key, count: $0.value) }
    }
    
    // 4. Longest Streak
    private var longestStreak: Int {
        let calendar = Calendar.current
        let dates = filteredBeers.compactMap { $0.addedAt }
            .map { calendar.startOfDay(for: $0) }
        
        let uniqueDates = Set(dates).sorted()
        guard !uniqueDates.isEmpty else { return 0 }
        
        var maxStreak = 1
        var currentStreak = 1
        
        for i in 1..<uniqueDates.count {
            let daysDiff = calendar.dateComponents([.day], from: uniqueDates[i-1], to: uniqueDates[i]).day ?? 0
            if daysDiff == 1 {
                currentStreak += 1
                maxStreak = max(maxStreak, currentStreak)
            } else {
                currentStreak = 1
            }
        }
        
        return maxStreak
    }
    
    // 5. Average Beers Per Week
    private var averageBeersPerWeek: Double {
        guard let firstDate = filteredBeers.compactMap({ $0.addedAt }).min(),
              !filteredBeers.isEmpty else { return 0 }
        
        let calendar = Calendar.current
        let weeks = max(1, calendar.dateComponents([.weekOfYear], from: firstDate, to: Date()).weekOfYear ?? 1)
        return Double(filteredBeers.count) / Double(weeks)
    }
    
    // 11. Regional Specialist (Top Continent)
    private var topContinent: (name: String, percentage: Int)? {
        var continentCounts: [String: Int] = [:]
        for beer in filteredBeers where !beer.country.isEmpty {
            let cont = CountryISOMapper.continent(from: beer.country)
            if cont != "Unknown" {
                continentCounts[cont, default: 0] += 1
            }
        }
        
        guard !continentCounts.isEmpty, !filteredBeers.isEmpty else { return nil }
        
        if let top = continentCounts.max(by: { $0.value < $1.value }) {
            let percentage = Int((Double(top.value) / Double(filteredBeers.count)) * 100)
            return (name: top.key, percentage: percentage)
        }
        return nil
    }
    
    // 12. Unexplored Continents
    private var unexploredContinents: [String] {
        let allContinents = ["North America", "South America", "Europe", "Asia", "Africa", "Oceania"]
        
        var exploredContinents: Set<String> = []
        for beer in filteredBeers where !beer.country.isEmpty {
            let cont = CountryISOMapper.continent(from: beer.country)
            if cont != "Unknown" {
                exploredContinents.insert(cont)
            }
        }
        
        return allContinents.filter { !exploredContinents.contains($0) }
    }
    
    // 14. Style Adventurer (unique styles count)
    private var uniqueStylesCount: Int {
        let styles = Set(filteredBeers.map { $0.beerStyle }.filter { !$0.isEmpty })
        return styles.count
    }
    
    // 15. Comfort Zone Style (percentage of favorite style)
    private var comfortZoneStyle: (style: String, percentage: Int)? {
        guard !filteredBeers.isEmpty else { return nil }
        var styleCounts: [String: Int] = [:]
        for beer in filteredBeers where !beer.beerStyle.isEmpty {
            styleCounts[beer.beerStyle, default: 0] += 1
        }
        if let top = styleCounts.max(by: { $0.value < $1.value }) {
            let percentage = Int((Double(top.value) / Double(filteredBeers.count)) * 100)
            return (style: top.key, percentage: percentage)
        }
        return nil
    }
    
    // Style Rating vs Other Users - Compare user's personal rating to other users' ratings
    // Data is fetched from Firebase by BeerService
    private var styleRatingComparison: StyleComparisonData? {
        // Return the comparison with the biggest difference (most interesting)
        return beerService.styleComparisons.first
    }
    
    // 20. Strongest Beer (placeholder - needs ABV data)
    private var strongestBeer: (name: String, abv: Double)? {
        // This would need ABV data in BeerStatItem
        // For now, return nil or implement if you have ABV
        return nil
    }
    
    // 21. Lightest Beer (placeholder - needs ABV data)
    private var lightestBeer: (name: String, abv: Double)? {
        // This would need ABV data in BeerStatItem
        return nil
    }
    
    // 29. Beer Milestone
    private var beersToNextMilestone: (current: Int, next: Int, remaining: Int)? {
        let count = filteredBeers.count
        let milestones = [10, 25, 50, 75, 100, 150, 200, 250, 300, 400, 500, 750, 1000]
        if let nextMilestone = milestones.first(where: { $0 > count }) {
            return (current: count, next: nextMilestone, remaining: nextMilestone - count)
        }
        return nil
    }
    
    // 30. Country Milestone
    private var countriesToNextMilestone: (current: Int, next: Int, remaining: Int)? {
        let count = totalCountries
        let milestones = [5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 195]
        if let nextMilestone = milestones.first(where: { $0 > count }) {
            return (current: count, next: nextMilestone, remaining: nextMilestone - count)
        }
        return nil
    }
    
    // 34. Beer Personality
    private var beerPersonality: (title: String, description: String, emoji: String) {
        let countryCount = totalCountries
        let styleCount = uniqueStylesCount
        let avgRating = averageRating
        
        // Explorer - many countries
        if countryCount >= 20 {
            return ("The Explorer", "Always seeking beers from new lands!", "🧭")
        }
        // Style Master - many styles
        else if styleCount >= 15 {
            return ("The Connoisseur", "A true student of beer styles!", "🎓")
        }
        // Critic - high standards (low average rating)
        else if avgRating > 0 && avgRating < 3.0 {
            return ("The Critic", "You have refined taste and high standards!", "🧐")
        }
        // Enthusiast - loves everything (high average rating)
        else if avgRating >= 4.5 {
            return ("The Enthusiast", "You find joy in every brew!", "🥳")
        }
        // Collector - many beers
        else if totalBeers >= 100 {
            return ("The Collector", "Building an impressive beer journey!", "📚")
        }
        // Beginner
        else if totalBeers < 20 {
            return ("The Newcomer", "Your beer adventure is just beginning!", "🌱")
        }
        // Default
        else {
            return ("The Beer Lover", "A well-rounded appreciation for beer!", "🍺")
        }
    }
    
    // 35. Rarity Score (percentage of less common countries)
    private var rarityScore: Int {
        let commonCountries = ["United States", "Germany", "Belgium", "United Kingdom", "Ireland", "Netherlands", "Czech Republic", "Czechia", "Mexico", "Japan"]
        
        let rareBeers = filteredBeers.filter { !commonCountries.contains($0.country) && !$0.country.isEmpty }
        guard !filteredBeers.isEmpty else { return 0 }
        
        return Int((Double(rareBeers.count) / Double(filteredBeers.count)) * 100)
    }
    
    // Continents explored count
    private var continentsExplored: Int {
        var continents: Set<String> = []
        for beer in filteredBeers where !beer.country.isEmpty {
            let cont = CountryISOMapper.continent(from: beer.country)
            if cont != "Unknown" {
                continents.insert(cont)
            }
        }
        return continents.count
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    Text("Statistics")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Color.clear.frame(width: 18, height: 18)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 12)
                
                // Period Selector
                Button(action: { showPeriodPicker = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .font(.system(size: 14, weight: .medium))
                        
                        Text(selectedPeriod.rawValue)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                        
                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(UIColor.systemYellow))
                    )
                }
                .padding(.bottom, 16)
                
                // Content
                ScrollView {
                    VStack(spacing: 20) {
                        overviewSection
                        
                        if !beersByStyle.isEmpty {
                            styleChartSection
                        }
                        
                        if !beersByCountry.isEmpty {
                            countryChartSection
                        }
                        
                        ratingDistributionSection
                        
                        if !timelineData.isEmpty {
                            timelineSection
                        }
                        
                        recordsSection
                        
                        funFactsSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
        .sheet(isPresented: $showPeriodPicker) {
            PeriodPickerSheet(selectedPeriod: $selectedPeriod)
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
                .presentationBackground(.black)
        }
        .onAppear {
            beerService.loadStatistics()
        }
    }
    
    // MARK: - Overview Section
    
    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Overview")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                OverviewCard(icon: "🍺", value: "\(totalBeers)", title: "Beers Tried", color: Color(red: 0.3, green: 0.35, blue: 0.2))
                OverviewCard(icon: "🌍", value: "\(totalCountries)", title: "Countries", color: Color(red: 0.25, green: 0.35, blue: 0.2))
                OverviewCard(icon: "⭐", value: averageRating > 0 ? String(format: "%.1f", averageRating) : "N/A", title: "Avg Rating", color: Color(red: 0.3, green: 0.35, blue: 0.2))
                OverviewCard(icon: "❤️", value: favoriteStyle, title: "Favorite Style", color: Color(red: 0.35, green: 0.25, blue: 0.25))
            }
        }
    }
    
    // MARK: - Style Chart Section
    
    private var styleChartSection: some View {
        // Prepare chart data with "Other" category
        let topStyles = Array(beersByStyle.prefix(7))
        let otherCount = beersByStyle.dropFirst(7).reduce(0) { $0 + $1.count }
        var chartData = topStyles
        if otherCount > 0 {
            chartData.append((style: "Other", count: otherCount))
        }
        
        return VStack(alignment: .leading, spacing: 12) {
            Text("Beers by Style")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            HStack(spacing: 16) {
                PieChartView(data: chartData)
                    .frame(width: 140, height: 140)
                
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(chartData.enumerated()), id: \.offset) { index, item in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(pieChartColors[index % pieChartColors.count])
                                .frame(width: 10, height: 10)
                            
                            Text(item.style)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            Text("\(item.count)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
                )
        }
    }
    
    private let pieChartColors: [Color] = [.yellow, .orange, .green, .teal, .blue, .purple, .pink, .red]
    
    // MARK: - Country Chart Section
    
    private var countryChartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top Countries")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            VStack(spacing: 10) {
                ForEach(Array(beersByCountry.prefix(6).enumerated()), id: \.offset) { index, item in
                    HStack(spacing: 12) {
                        Text(item.iso.flagEmoji)
                            .font(.system(size: 20))
                            .frame(width: 30)
                        
                        Text(item.country)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 80, alignment: .leading)
                            .lineLimit(1)
                        
                        GeometryReader { geometry in
                            let maxCount = beersByCountry.first?.count ?? 1
                            let width = (CGFloat(item.count) / CGFloat(maxCount)) * geometry.size.width
                            
                            RoundedRectangle(cornerRadius: 4)
                                .fill(LinearGradient(colors: [.green, .teal], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(width, 20), height: 20)
                        }
                        .frame(height: 20)
                        
                        Text("\(item.count)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 30)
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
            )
        }
    }
    
    // MARK: - Rating Distribution Section
    
    private var ratingDistributionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rating Distribution")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            HStack(alignment: .bottom, spacing: 16) {
                ForEach(1...5, id: \.self) { rating in
                    VStack(spacing: 8) {
                        Text("\(ratingDistribution[rating] ?? 0)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                        
                        let maxCount = ratingDistribution.values.max() ?? 1
                        let height = maxCount > 0 ? CGFloat(ratingDistribution[rating] ?? 0) / CGFloat(maxCount) * 100 : 0
                        
                        RoundedRectangle(cornerRadius: 6)
                            .fill(LinearGradient(colors: [.orange, .yellow], startPoint: .bottom, endPoint: .top))
                            .frame(width: 40, height: max(height, 10))
                        
                        HStack(spacing: 2) {
                            Text("\(rating)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.7))
                            Image(systemName: "star.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.yellow)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
            )
        }
    }
    
    // MARK: - Timeline Section
    
    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Beers Added Over Time")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(timelineData, id: \.month) { item in
                    VStack(spacing: 8) {
                        Text("\(item.count)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                        
                        let maxCount = timelineData.map { $0.count }.max() ?? 1
                        let height = maxCount > 0 ? CGFloat(item.count) / CGFloat(maxCount) * 80 : 0
                        
                        RoundedRectangle(cornerRadius: 6)
                            .fill(LinearGradient(colors: [Color(UIColor.systemYellow).opacity(0.6), Color(UIColor.systemYellow)], startPoint: .bottom, endPoint: .top))
                            .frame(height: max(height, 8))
                        
                        Text(item.month)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
            )
        }
    }
    
    // MARK: - Records Section
    
    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Records & Highlights")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            VStack(spacing: 8) {
                if let highest = highestRatedBeer {
                    RecordRowNew(
                        iconEmoji: "🏆",
                        iconBgColor: Color.yellow.opacity(0.2),
                        title: "Highest Rated",
                        value: highest.name,
                        trailingIcon: "star.fill",
                        trailingText: String(format: "%.1f", highest.userRating)
                    )
                }
                
                if let lowest = lowestRatedBeer {
                    RecordRowNew(
                        iconEmoji: "⬇️",
                        iconBgColor: Color.gray.opacity(0.3),
                        title: "Lowest Rated",
                        value: lowest.name,
                        trailingIcon: "star.fill",
                        trailingText: String(format: "%.1f", lowest.userRating)
                    )
                }
                
                if let first = firstBeer, let date = first.addedAt {
                    RecordRowNew(
                        iconEmoji: "🚩",
                        iconBgColor: Color.green.opacity(0.2),
                        title: "First Beer",
                        value: first.name,
                        trailingIcon: nil,
                        trailingText: formatDate(date)
                    )
                }
                
                if let recent = mostRecentBeer, let date = recent.addedAt {
                    RecordRowNew(
                        iconEmoji: "🕐",
                        iconBgColor: Color.blue.opacity(0.2),
                        title: "Most Recent",
                        value: recent.name,
                        trailingIcon: nil,
                        trailingText: formatDate(date)
                    )
                }
                
                if let topCountry = topRatedCountry {
                    RecordRowNew(
                        iconEmoji: "⭐",
                        iconBgColor: Color.yellow.opacity(0.2),
                        title: "Top Rated Country",
                        value: "\(topCountry.iso.flagEmoji) \(topCountry.country)",
                        trailingIcon: "star.fill",
                        trailingText: String(format: "%.1f avg", topCountry.rating)
                    )
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
            )
        }
    }
    
    // MARK: - Fun Facts Section (EXPANDED)
    
    private var funFactsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Fun Facts")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            VStack(spacing: 8) {
                // Beer Personality (34)
                let personality = beerPersonality
                FunFactRowNew(
                    emoji: personality.emoji,
                    text: "You're \(personality.title)! \(personality.description)"
                )
                
                // Style Rating Comparison vs Other Users
                if let comparison = styleRatingComparison {
                    let direction = comparison.isHigher ? "higher" : "lower"
                    let arrow = comparison.isHigher ? "↑" : "↓"
                    FunFactRowNew(
                        emoji: comparison.isHigher ? "📈" : "📉",
                        text: "Your \(comparison.style) rating (\(String(format: "%.1f", comparison.userAvg))⭐) is \(direction) than other users (\(String(format: "%.1f", comparison.othersAvg))⭐) \(arrow)"
                    )
                }
                
                // Most Active Day (1)
                if mostActiveDay != "N/A" {
                    FunFactRowNew(
                        emoji: "📅",
                        text: "You log most beers on \(mostActiveDay)s"
                    )
                }
                
                // Most Active Month (2)
                if let activeMonth = mostActiveMonth {
                    FunFactRowNew(
                        emoji: "🗓️",
                        text: "\(activeMonth.month) is your biggest beer month with \(activeMonth.count) beers!"
                    )
                }
                
                // Longest Streak (4)
                if longestStreak > 1 {
                    FunFactRowNew(
                        emoji: "🔥",
                        text: "Your longest daily streak was \(longestStreak) days!"
                    )
                }
                
                // Average Beers Per Week (5)
                if averageBeersPerWeek > 0 {
                    FunFactRowNew(
                        emoji: "📊",
                        text: "You average \(String(format: "%.1f", averageBeersPerWeek)) beers per week"
                    )
                }
                
                // Regional Specialist (11)
                if let continent = topContinent {
                    FunFactRowNew(
                        emoji: "🗺️",
                        text: "\(continent.percentage)% of your beers are from \(continent.name)"
                    )
                }
                
                // Unexplored Continents (12)
                if !unexploredContinents.isEmpty && unexploredContinents.count < 6 {
                    let continentList = unexploredContinents.prefix(2).joined(separator: " & ")
                    FunFactRowNew(
                        emoji: "🧭",
                        text: "You haven't explored \(continentList) yet - adventure awaits!"
                    )
                }
                
                // Style Adventurer (14)
                FunFactRowNew(
                    emoji: "🎨",
                    text: "You've tried \(uniqueStylesCount) different beer styles!"
                )
                
                // Comfort Zone (15)
                if let comfort = comfortZoneStyle, comfort.percentage > 15 {
                    FunFactRowNew(
                        emoji: "🛋️",
                        text: "\(comfort.style) is your comfort zone (\(comfort.percentage)% of beers)"
                    )
                }
                
                // Country Percentage (existing)
                let countryPercentage = (Double(totalCountries) / 195.0) * 100
                FunFactRowNew(
                    emoji: "🌍",
                    text: "You've tried beers from \(String(format: "%.1f", countryPercentage))% of all countries!"
                )
                
                // Beer Milestone (29)
                if let milestone = beersToNextMilestone {
                    FunFactRowNew(
                        emoji: "🎯",
                        text: "Only \(milestone.remaining) more beers to reach \(milestone.next)!"
                    )
                }
                
                // Country Milestone (30)
                if let countryMilestone = countriesToNextMilestone {
                    FunFactRowNew(
                        emoji: "🏁",
                        text: "\(countryMilestone.remaining) more countries to reach \(countryMilestone.next)!"
                    )
                }
                
                // Rarity Score (35)
                if rarityScore > 10 {
                    FunFactRowNew(
                        emoji: "💎",
                        text: "\(rarityScore)% of your beers are from rare countries - nice finds!"
                    )
                }
                
                // Highest Rated Style (existing)
                if let topStyle = highestRatedStyle {
                    FunFactRowNew(
                        emoji: "🏆",
                        text: "You rate \(topStyle.style) the highest at ⭐ \(String(format: "%.1f", topStyle.rating)) avg!"
                    )
                }
                
                // Top Country (existing)
                if let topCountry = beersByCountry.first {
                    FunFactRowNew(
                        emoji: topCountry.iso.flagEmoji,
                        text: "\(topCountry.country) is your most explored with \(topCountry.count) beers!"
                    )
                }
                
                // Continents Explored
                if continentsExplored > 0 {
                    FunFactRowNew(
                        emoji: "🌐",
                        text: "You've explored \(continentsExplored) out of 6 continents!"
                    )
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
            )
        }
    }
    
    // MARK: - Helper Functions
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Period Picker Sheet

struct PeriodPickerSheet: View {
    @Binding var selectedPeriod: StatsPeriod
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Select Period")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            
            VStack(spacing: 0) {
                ForEach(StatsPeriod.allCases, id: \.self) { period in
                    Button(action: {
                        selectedPeriod = period
                        dismiss()
                    }) {
                        HStack {
                            Text(period.rawValue)
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            if selectedPeriod == period {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(Color(UIColor.systemYellow))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                    }
                    
                    if period != StatsPeriod.allCases.last {
                        Divider()
                            .background(Color.white.opacity(0.1))
                            .padding(.horizontal, 20)
                    }
                }
            }
            .padding(.top, 16)
            
            Spacer()
        }
    }
}

// MARK: - Overview Card

struct OverviewCard: View {
    let icon: String
    let value: String
    let title: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(icon)
                .font(.system(size: 24))
            
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(color)
        )
    }
}

// MARK: - Record Row

struct RecordRowNew: View {
    let iconEmoji: String
    let iconBgColor: Color
    let title: String
    let value: String
    let trailingIcon: String?
    let trailingText: String
    
    var body: some View {
        HStack(spacing: 12) {
            Text(iconEmoji)
                .font(.system(size: 20))
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(iconBgColor)
                )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                
                Text(value)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            
            Spacer()
            
            HStack(spacing: 4) {
                if let icon = trailingIcon {
                    Image(systemName: icon)
                        .font(.system(size: 12))
                        .foregroundColor(.yellow)
                }
                Text(trailingText)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.2, green: 0.25, blue: 0.15))
        )
    }
}

// MARK: - Fun Fact Row

struct FunFactRowNew: View {
    let emoji: String
    let text: String
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(emoji)
                .font(.system(size: 28))
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(Color.white.opacity(0.1))
                )
            
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.2, green: 0.25, blue: 0.15))
        )
    }
}

// MARK: - Pie Chart View

struct PieChartView: View {
    let data: [(style: String, count: Int)]
    
    private let colors: [Color] = [.yellow, .orange, .green, .teal, .blue, .purple, .pink, .red]
    
    private var total: Int {
        data.reduce(0) { $0 + $1.count }
    }
    
    var body: some View {
        ZStack {
            ForEach(Array(data.enumerated()), id: \.offset) { index, item in
                PieSlice(startAngle: startAngle(for: index), endAngle: endAngle(for: index), color: colors[index % colors.count])
            }
            
            Circle()
                .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
                .frame(width: 60, height: 60)
            
            Text("\(total)")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
    }
    
    private func startAngle(for index: Int) -> Double {
        guard total > 0 else { return -90 }
        let precedingTotal = data.prefix(index).reduce(0) { $0 + $1.count }
        return Double(precedingTotal) / Double(total) * 360 - 90
    }
    
    private func endAngle(for index: Int) -> Double {
        guard total > 0 else { return -90 }
        let includingTotal = data.prefix(index + 1).reduce(0) { $0 + $1.count }
        return Double(includingTotal) / Double(total) * 360 - 90
    }
}

// MARK: - Pie Slice

struct PieSlice: View {
    let startAngle: Double
    let endAngle: Double
    let color: Color
    
    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = min(geometry.size.width, geometry.size.height) / 2
            
            Path { path in
                path.move(to: center)
                path.addArc(center: center, radius: radius, startAngle: .degrees(startAngle), endAngle: .degrees(endAngle), clockwise: false)
                path.closeSubpath()
            }
            .fill(color)
        }
    }
}

#Preview {
    StatisticsScreen(beerService: BeerService(userId: "test"))
}
