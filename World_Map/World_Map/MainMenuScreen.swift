//
//  MainMenuScreen.swift
//  HoppyCenter
//

import SwiftUI

struct MainMenuScreen: View {
    @StateObject private var beerService = BeerService(userId: "mztdOm0GfLf5Z5GzKRz2vLlfvM83")
    @StateObject private var badgeService = BadgeService(userId: "mztdOm0GfLf5Z5GzKRz2vLlfvM83")
    
    @State private var showWorldMap = false
    @State private var showMemoryGame = false
    @State private var showStatistics = false
    @State private var showShotRoulette = false
    @State private var showKingsGame = false
    @State private var showBadges = false
    
    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Welcome Section
                        welcomeSection
                        
                        // Quick Stats
                        quickStatsSection
                        
                        // Main Menu Grid
                        menuGridSection
                        
                        // Recent Activity
                        recentActivitySection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            
            // Badge Unlock Animation
            if badgeService.showUnlockAnimation, let badge = badgeService.recentlyUnlocked {
                BadgeUnlockAnimation(badge: badge) {
                    badgeService.showUnlockAnimation = false
                    badgeService.recentlyUnlocked = nil
                }
            }
        }
        .fullScreenCover(isPresented: $showWorldMap) {
            WorldMapView()
        }
        .fullScreenCover(isPresented: $showMemoryGame) {
            MemoryGameScreen(beerService: beerService, badgeService: badgeService)
        }
        .fullScreenCover(isPresented: $showStatistics) {
            StatisticsScreen(beerService: beerService)
        }
        .fullScreenCover(isPresented: $showShotRoulette) {
            ShotRouletteScreen(badgeService: badgeService)
        }
        .fullScreenCover(isPresented: $showKingsGame) {
            KingsGameScreen(badgeService: badgeService)
        }
        .fullScreenCover(isPresented: $showBadges) {
            BadgesScreen(badgeService: badgeService, beerService: beerService)
        }
        .onAppear {
            beerService.refreshVisitedCountries()
            if beerService.allBeers.isEmpty {
                beerService.loadAllBeers()
            }
            beerService.loadStatistics()
            
            // Delay badge refresh to allow stats to load first
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                refreshBadges()
            }
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("HoppyCenter")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Your Beer Journey")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            // Badges button
            Button(action: { showBadges = true }) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 24))
                        .foregroundColor(Color(UIColor.systemYellow))
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.1))
                        )
                    
                    // Badge count
                    let unlockedCount = badgeService.badges.filter { $0.isUnlocked }.count
                    if unlockedCount > 0 {
                        Text("\(unlockedCount)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                            .frame(width: 18, height: 18)
                            .background(
                                Circle()
                                    .fill(Color(UIColor.systemYellow))
                            )
                            .offset(x: 4, y: -4)
                    }
                }
            }
            
            Button(action: {
                // TODO: Show profile
            }) {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 36))
                    .foregroundColor(Color(UIColor.systemYellow))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 20)
    }
    
    // MARK: - Welcome Section
    
    private var welcomeSection: some View {
        HStack(spacing: 16) {
            Text("🍺")
                .font(.system(size: 50))
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome back!")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Ready to explore more beers?")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
            
            Spacer()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.3, green: 0.35, blue: 0.2), Color(red: 0.2, green: 0.25, blue: 0.15)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
    }
    
    // MARK: - Quick Stats Section
    
    private var quickStatsSection: some View {
        HStack(spacing: 12) {
            MainMenuStatCard(
                icon: "🍺",
                value: "\(beerService.myBeerIds.count)",
                label: "Beers"
            )
            
            MainMenuStatCard(
                icon: "🌍",
                value: "\(beerService.visitedCountryISO.count)",
                label: "Countries"
            )
            
            MainMenuStatCard(
                icon: "🏆",
                value: "\(badgeService.badges.filter { $0.isUnlocked }.count)",
                label: "Badges"
            )
        }
    }
    
    // MARK: - Menu Grid Section

    private var menuGridSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Explore")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ], spacing: 16) {
                // World Map
                MainMenuCard(
                    icon: "🗺️",
                    title: "World Map",
                    subtitle: "Explore countries",
                    color: Color(red: 0.2, green: 0.4, blue: 0.3),
                    action: { showWorldMap = true }
                )
                
                // Badges
                MainMenuCard(
                    icon: "🏆",
                    title: "Badges",
                    subtitle: "\(badgeService.badges.filter { $0.isUnlocked }.count)/\(badgeService.badges.count) unlocked",
                    color: Color(red: 0.4, green: 0.35, blue: 0.2),
                    action: { showBadges = true }
                )
                
                // Statistics
                MainMenuCard(
                    icon: "📊",
                    title: "Statistics",
                    subtitle: "Your beer stats",
                    color: Color(red: 0.3, green: 0.25, blue: 0.4),
                    action: { showStatistics = true }
                )
                
                // Memory Game
                MainMenuCard(
                    icon: "🧠",
                    title: "Memory Game",
                    subtitle: "Test your skills",
                    color: Color(red: 0.4, green: 0.3, blue: 0.2),
                    action: { showMemoryGame = true }
                )
                
                // Shot Roulette
                MainMenuCard(
                    icon: "🎰",
                    title: "Shot Roulette",
                    subtitle: "Spin to drink!",
                    color: Color(red: 0.5, green: 0.2, blue: 0.2),
                    action: { showShotRoulette = true }
                )
                
                // Kings
                MainMenuCard(
                    icon: "👑",
                    title: "Kings",
                    subtitle: "Ring of Fire",
                    color: Color(red: 0.4, green: 0.2, blue: 0.4),
                    action: { showKingsGame = true }
                )
            }
        }
    }
    
    // MARK: - Recent Activity Section
    
    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Recent Activity")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                Button(action: { showStatistics = true }) {
                    Text("See All")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color(UIColor.systemYellow))
                }
            }
            
            if beerService.myBeerStats.isEmpty {
                VStack(spacing: 12) {
                    Text("🍺")
                        .font(.system(size: 40))
                    
                    Text("No beers yet")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Text("Start exploring the world map to add your first beer!")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.08))
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(beerService.myBeerStats.sorted(by: { ($0.addedAt ?? Date.distantPast) > ($1.addedAt ?? Date.distantPast) }).prefix(3), id: \.id) { beer in
                        MainMenuRecentBeerRow(beer: beer)
                    }
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.08))
                )
            }
        }
    }
    
    // MARK: - Refresh Badges
    
    private func refreshBadges() {
        // Make sure we have data to work with
        guard !beerService.myBeerStats.isEmpty else {
            print("⚠️ No beer stats loaded yet, skipping badge refresh")
            return
        }
        
        print("🏆 Refreshing badges with \(beerService.myBeerStats.count) beers")
        
        // Calculate all stats for badge checking
        let beerCount = beerService.myBeerStats.count
        let countryCount = Set(beerService.myBeerStats.map { $0.country }).filter { !$0.isEmpty }.count
        
        // Continents
        var continentsExplored: Set<String> = []
        let continentMapping: [String: String] = [
            "United States": "North America", "USA": "North America", "Canada": "North America", "Mexico": "North America",
            "Brazil": "South America", "Argentina": "South America", "Chile": "South America", "Colombia": "South America", "Peru": "South America", "Ecuador": "South America", "Bolivia": "South America", "Paraguay": "South America",
            "Germany": "Europe", "Belgium": "Europe", "Czech Republic": "Europe", "Czechia": "Europe", "United Kingdom": "Europe", "UK": "Europe", "Ireland": "Europe", "Netherlands": "Europe", "France": "Europe", "Italy": "Europe", "Spain": "Europe", "Portugal": "Europe", "Poland": "Europe", "Austria": "Europe", "Denmark": "Europe", "Sweden": "Europe", "Norway": "Europe", "Finland": "Europe", "Greece": "Europe", "Croatia": "Europe", "Serbia": "Europe", "Bulgaria": "Europe", "Ukraine": "Europe", "Russia": "Europe", "Estonia": "Europe", "Latvia": "Europe", "Belarus": "Europe", "Iceland": "Europe",
            "China": "Asia", "Japan": "Asia", "South Korea": "Asia", "Thailand": "Asia", "Vietnam": "Asia", "India": "Asia", "Philippines": "Asia", "Singapore": "Asia", "Indonesia": "Asia", "Cambodia": "Asia", "Nepal": "Asia", "Lebanon": "Asia", "Palestine": "Asia", "Azerbaijan": "Asia",
            "Australia": "Oceania", "New Zealand": "Oceania", "Fiji": "Oceania",
            "South Africa": "Africa", "Egypt": "Africa", "Nigeria": "Africa", "Kenya": "Africa", "Morocco": "Africa", "DRC": "Africa"
        ]
        for beer in beerService.myBeerStats {
            if let continent = continentMapping[beer.country] {
                continentsExplored.insert(continent)
            }
        }
        
        // Styles
        let styleCount = Set(beerService.myBeerStats.map { $0.beerStyle }).filter { !$0.isEmpty }.count
        
        // Ratings
        let ratedBeers = beerService.myBeerStats.filter { $0.rating > 0 }
        let ratedBeersCount = ratedBeers.count
        let fiveStarCount = beerService.myBeerStats.filter { $0.rating == 5.0 }.count
        let averageRating = ratedBeersCount > 0 ? ratedBeers.map { $0.rating }.reduce(0, +) / Double(ratedBeersCount) : 0
        
        // Streak
        let longestStreak = calculateLongestStreak()
        
        // Beers by country
        var beersByCountry: [String: Int] = [:]
        for beer in beerService.myBeerStats {
            if !beer.country.isEmpty {
                beersByCountry[beer.country, default: 0] += 1
            }
        }
        
        // Beers by style
        var beersByStyle: [String: Int] = [:]
        for beer in beerService.myBeerStats {
            if !beer.beerStyle.isEmpty {
                beersByStyle[beer.beerStyle, default: 0] += 1
            }
        }
        
        print("🏆 Badge check - Beers: \(beerCount), Countries: \(countryCount), Styles: \(styleCount), Continents: \(continentsExplored.count)")
        
        // Check badges
        badgeService.checkBadges(
            beerCount: beerCount,
            countryCount: countryCount,
            continentsExplored: continentsExplored,
            styleCount: styleCount,
            ratedBeersCount: ratedBeersCount,
            fiveStarCount: fiveStarCount,
            averageRating: averageRating,
            longestStreak: longestStreak,
            beersByCountry: beersByCountry,
            beersByStyle: beersByStyle
        )
    }
    
    private func calculateLongestStreak() -> Int {
        let calendar = Calendar.current
        let dates = beerService.myBeerStats.compactMap { $0.addedAt }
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
}

// MARK: - World Map View Wrapper

struct WorldMapView: View {
    @Environment(\.dismiss) private var dismiss
    @GestureState private var dragOffset: CGFloat = 0
    
    var body: some View {
        WorldMapScreen()
            .offset(x: dragOffset)
            .gesture(
                DragGesture()
                    .updating($dragOffset) { value, state, _ in
                        if value.startLocation.x < 30 && value.translation.width > 0 {
                            state = value.translation.width
                        }
                    }
                    .onEnded { value in
                        if value.startLocation.x < 30 && value.translation.width > 100 {
                            dismiss()
                        }
                    }
            )
            .animation(.interactiveSpring(), value: dragOffset)
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("DismissWorldMap"))) { _ in
                dismiss()
            }
    }
}

// MARK: - Main Menu Stat Card

struct MainMenuStatCard: View {
    let icon: String
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 6) {
            Text(icon)
                .font(.system(size: 24))
            
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.1))
        )
    }
}

// MARK: - Main Menu Card

struct MainMenuCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Text(icon)
                    .font(.system(size: 40))
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text(subtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .frame(height: 150)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [color, color.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
        }
    }
}

// MARK: - Main Menu Recent Beer Row

struct MainMenuRecentBeerRow: View {
    let beer: BeerStatItem
    
    var body: some View {
        HStack(spacing: 12) {
            if let imageURL = beer.imageURL, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    case .failure(_):
                        beerPlaceholder
                    case .empty:
                        ProgressView()
                            .tint(.white)
                    @unknown default:
                        beerPlaceholder
                    }
                }
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                beerPlaceholder
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(beer.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                HStack(spacing: 6) {
                    Text(beer.country)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    
                    if !beer.beerStyle.isEmpty {
                        Text("•")
                            .foregroundColor(.white.opacity(0.4))
                        
                        Text(beer.beerStyle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                            .lineLimit(1)
                    }
                }
            }
            
            Spacer()
            
            if beer.rating > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.yellow)
                    
                    Text(String(format: "%.1f", beer.rating))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.2, green: 0.25, blue: 0.15))
        )
    }
    
    private var beerPlaceholder: some View {
        Text("🍺")
            .font(.system(size: 24))
            .frame(width: 44, height: 44)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white.opacity(0.1))
            )
    }
}

#Preview {
    MainMenuScreen()
}
