//
//  BadgesScreen.swift
//  HoppyCenter
//

import SwiftUI

struct BadgesScreen: View {
    @ObservedObject var badgeService: BadgeService
    @ObservedObject var beerService: BeerService
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedCategory: BadgeCategory? = nil
    @State private var showBadgeDetail: Badge? = nil
    
    private var displayedBadges: [Badge] {
        if let category = selectedCategory {
            return badgeService.badges.filter { $0.category == category }
        }
        return badgeService.badges
    }
    
    private var unlockedCount: Int {
        badgeService.badges.filter { $0.isUnlocked }.count
    }
    
    private var totalCount: Int {
        badgeService.badges.count
    }
    
    // Get badges grouped by category
    private var badgesByCategory: [(category: BadgeCategory, badges: [Badge], unlocked: Int, total: Int)] {
        BadgeCategory.allCases.map { category in
            let categoryBadges = badgeService.badges.filter { $0.category == category }
            let unlockedCount = categoryBadges.filter { $0.isUnlocked }.count
            return (category: category, badges: categoryBadges, unlocked: unlockedCount, total: categoryBadges.count)
        }
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Progress Summary
                progressSummaryView
                
                // Category Filter
                categoryFilterView
                
                // Badges Grid
                ScrollView {
                    if selectedCategory == nil {
                        // Show all badges organized by sections
                        LazyVStack(spacing: 24, pinnedViews: []) {
                            ForEach(badgesByCategory, id: \.category) { section in
                                BadgeSectionView(
                                    category: section.category,
                                    badges: section.badges,
                                    unlocked: section.unlocked,
                                    total: section.total,
                                    onBadgeTap: { badge in
                                        showBadgeDetail = badge
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                    } else {
                        // Show filtered badges (no sections)
                        LazyVGrid(columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ], spacing: 16) {
                            ForEach(displayedBadges) { badge in
                                BadgeCardView(badge: badge)
                                    .onTapGesture {
                                        showBadgeDetail = badge
                                    }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                    }
                }
            }
            
            // Badge Detail Sheet
            if let badge = showBadgeDetail {
                BadgeDetailOverlay(
                    badge: badge,
                    isPresented: $showBadgeDetail,
                    badgeService: badgeService
                )
            }
            
            // Unlock Animation
            if badgeService.showUnlockAnimation, let badge = badgeService.recentlyUnlocked {
                BadgeUnlockAnimation(badge: badge) {
                    badgeService.showUnlockAnimation = false
                    badgeService.recentlyUnlocked = nil
                }
            }
        }
        .onAppear {
            // Fetch post count first, then refresh badges
            badgeService.fetchPostCount {
                refreshBadges()
            }
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Text("Badges")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Spacer()
            
            Color.clear.frame(width: 18, height: 18)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
    
    // MARK: - Progress Summary View
    
    private var progressSummaryView: some View {
        VStack(spacing: 12) {
            // Trophy icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.yellow.opacity(0.3), Color.orange.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                
                Image(systemName: "trophy.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.yellow)
            }
            
            // Count
            Text("\(unlockedCount) / \(totalCount)")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Badges Unlocked")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [.yellow, .orange],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: totalCount > 0 ? geometry.size.width * CGFloat(unlockedCount) / CGFloat(totalCount) : 0, height: 8)
                }
            }
            .frame(height: 8)
            .padding(.horizontal, 40)
        }
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 0.15, green: 0.15, blue: 0.15))
        )
        .padding(.horizontal, 16)
    }
    
    // MARK: - Category Filter View
    
    private var categoryFilterView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // All button
                CategoryPill(
                    title: "All",
                    icon: "square.grid.2x2.fill",
                    isSelected: selectedCategory == nil,
                    color: .gray
                ) {
                    selectedCategory = nil
                }
                
                ForEach(BadgeCategory.allCases, id: \.self) { category in
                    let count = badgeService.badges.filter { $0.category == category && $0.isUnlocked }.count
                    let total = badgeService.badges.filter { $0.category == category }.count
                    
                    CategoryPill(
                        title: "\(count)/\(total)",
                        icon: category.icon,
                        isSelected: selectedCategory == category,
                        color: categoryColor(for: category)
                    ) {
                        selectedCategory = category
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
    
    // MARK: - Helper Functions
    
    private func categoryColor(for category: BadgeCategory) -> Color {
        switch category {
        case .beerCount: return .orange
        case .countries: return .blue
        case .continents: return .green
        case .styles: return .purple
        case .ratings: return .yellow
        case .streaks: return .red
        case .special: return .pink
        case .games: return .cyan
        case .posts: return .indigo
        }
    }
    
    private func refreshBadges() {
        // Calculate all stats
        let beerCount = beerService.myBeerStats.count
        let countries = beerService.myBeerStats.map { $0.country }.filter { !$0.isEmpty }
        let countryCount = Set(countries).count
        
        // Continents - use CountryISOMapper
        let continentsExplored = CountryISOMapper.continentsExplored(from: countries)
        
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
            beersByCountry[beer.country, default: 0] += 1
        }
        
        // Beers by style
        var beersByStyle: [String: Int] = [:]
        for beer in beerService.myBeerStats {
            if !beer.beerStyle.isEmpty {
                beersByStyle[beer.beerStyle, default: 0] += 1
            }
        }
        
        // Check badges with post count from badgeService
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
            beersByStyle: beersByStyle,
            postCount: badgeService.postCount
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

// MARK: - Badge Section View

struct BadgeSectionView: View {
    let category: BadgeCategory
    let badges: [Badge]
    let unlocked: Int
    let total: Int
    let onBadgeTap: (Badge) -> Void
    
    private var progress: Double {
        total > 0 ? Double(unlocked) / Double(total) : 0
    }
    
    private var categoryColor: Color {
        switch category {
        case .beerCount: return .orange
        case .countries: return .blue
        case .continents: return .green
        case .styles: return .purple
        case .ratings: return .yellow
        case .streaks: return .red
        case .special: return .pink
        case .games: return .cyan
        case .posts: return .indigo
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section Header
            HStack(spacing: 12) {
                // Category icon
                ZStack {
                    Circle()
                        .fill(categoryColor.opacity(0.2))
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: category.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(categoryColor)
                }
                
                // Category name
                Text(category.rawValue)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                // Progress indicator
                HStack(spacing: 8) {
                    // Progress text
                    Text("\(unlocked)/\(total)")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                    
                    // Circular progress
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.1), lineWidth: 3)
                            .frame(width: 32, height: 32)
                        
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(categoryColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .frame(width: 32, height: 32)
                            .rotationEffect(.degrees(-90))
                        
                        // Checkmark if complete
                        if unlocked == total {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(categoryColor)
                        } else {
                            Text("\(Int(progress * 100))%")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
            
            // Badges Grid
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(badges) { badge in
                    BadgeCardView(badge: badge)
                        .onTapGesture {
                            onBadgeTap(badge)
                        }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 0.12, green: 0.12, blue: 0.12))
        )
    }
}

// MARK: - Category Pill

struct CategoryPill: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(isSelected ? .black : .white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? color : Color.white.opacity(0.1))
            )
        }
    }
}

// MARK: - Badge Card View

struct BadgeCardView: View {
    let badge: Badge
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Background circle
                Circle()
                    .fill(
                        badge.isUnlocked
                            ? LinearGradient(
                                colors: [badge.categoryColor.opacity(0.3), badge.categoryColor.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            : LinearGradient(
                                colors: [Color.gray.opacity(0.2), Color.gray.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                    )
                    .frame(width: 70, height: 70)
                
                // Progress ring (if not unlocked)
                if !badge.isUnlocked && badge.progress > 0 {
                    Circle()
                        .trim(from: 0, to: badge.progress)
                        .stroke(badge.categoryColor.opacity(0.5), lineWidth: 3)
                        .frame(width: 70, height: 70)
                        .rotationEffect(.degrees(-90))
                }
                
                // Icon
                Image(systemName: badge.sfSymbol)
                    .font(.system(size: 28))
                    .foregroundColor(badge.isUnlocked ? badge.categoryColor : .gray.opacity(0.4))
                
                // Lock overlay if not unlocked
                if !badge.isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                        .offset(x: 22, y: 22)
                }
            }
            
            Text(badge.name)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(badge.isUnlocked ? .white : .gray)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(height: 30)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(badge.isUnlocked ? 0.08 : 0.03))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(badge.isUnlocked ? badge.categoryColor.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - Badge Detail Overlay

struct BadgeDetailOverlay: View {
    let badge: Badge
    @Binding var isPresented: Badge?
    @ObservedObject var badgeService: BadgeService
    
    // Pulse animation
    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 0.6
    
    // Icon animation
    @State private var iconScale: CGFloat = 1.0
    @State private var iconBounce: CGFloat = 0
    
    // Friends data
    @State private var showAllFriends: Bool = false
    
    private var friendsWithBadge: [FriendBadgeInfo] {
        badgeService.friendsWithBadge[badge.id] ?? []
    }
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()
                .onTapGesture {
                    isPresented = nil
                }
            
            ScrollView {
                VStack(spacing: 20) {
                    // Icon container with fixed size to prevent layout shifts
                    ZStack {
                        // Pulsing circles (only for unlocked badges)
                        if badge.isUnlocked {
                            // Outer pulse
                            Circle()
                                .stroke(badge.categoryColor.opacity(pulseOpacity * 0.3), lineWidth: 2)
                                .frame(width: 120 * pulseScale, height: 120 * pulseScale)
                            
                            // Middle pulse
                            Circle()
                                .stroke(badge.categoryColor.opacity(pulseOpacity * 0.5), lineWidth: 3)
                                .frame(width: 120 * (pulseScale * 0.85), height: 120 * (pulseScale * 0.85))
                            
                            // Inner glow pulse
                            Circle()
                                .fill(badge.categoryColor.opacity(pulseOpacity * 0.15))
                                .frame(width: 140, height: 140)
                                .scaleEffect(pulseScale * 0.9)
                        }
                        
                        // Main badge circle (static)
                        Circle()
                            .fill(
                                badge.isUnlocked
                                    ? LinearGradient(
                                        colors: [badge.categoryColor.opacity(0.4), badge.categoryColor.opacity(0.2)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : LinearGradient(
                                        colors: [Color.gray.opacity(0.3), Color.gray.opacity(0.1)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                            )
                            .frame(width: 120, height: 120)
                        
                        // Animated Icon (contained in its own ZStack)
                        ZStack {
                            Image(systemName: badge.sfSymbol)
                                .font(.system(size: 50))
                                .foregroundColor(badge.isUnlocked ? badge.categoryColor : .gray)
                                .scaleEffect(iconScale)
                                .offset(y: iconBounce)
                                .shadow(color: badge.isUnlocked ? badge.categoryColor.opacity(0.5) : .clear, radius: 10)
                        }
                        .frame(width: 50, height: 50)
                    }
                    .frame(width: 160, height: 160)
                    .onAppear {
                        if badge.isUnlocked {
                            startPulsingAnimation()
                            startIconAnimation()
                        }
                        // Fetch friends with this badge
                        badgeService.fetchFriendsWithBadge(badgeId: badge.id)
                    }
                    
                    // Name (static)
                    Text(badge.name)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    // Description (static)
                    Text(badge.description)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                    
                    // Category (static)
                    HStack(spacing: 6) {
                        Image(systemName: badge.category.icon)
                            .font(.system(size: 14))
                        Text(badge.category.rawValue)
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundColor(badge.categoryColor)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(badge.categoryColor.opacity(0.2))
                    )
                    
                    // Friends who earned this badge section
                    FriendsWithBadgeView(
                        friends: friendsWithBadge,
                        isLoading: badgeService.isLoadingFriends,
                        showAllFriends: $showAllFriends
                    )
                    
                    // Status (static)
                    if badge.isUnlocked {
                        if let date = badge.unlockedAt {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 14))
                                Text("Unlocked on \(formatDate(date))")
                                    .font(.system(size: 14, weight: .medium))
                            }
                            .foregroundColor(.green)
                        }
                    } else {
                        // Progress
                        VStack(spacing: 8) {
                            Text("\(Int(badge.progress * 100))% Complete")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white.opacity(0.6))
                            
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.white.opacity(0.1))
                                        .frame(height: 8)
                                    
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(badge.categoryColor)
                                        .frame(width: geometry.size.width * badge.progress, height: 8)
                                }
                            }
                            .frame(height: 8)
                            .frame(width: 200)
                        }
                    }
                    
                    // Close button (static)
                    Button(action: { isPresented = nil }) {
                        Text("Close")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(width: 120, height: 44)
                            .background(
                                RoundedRectangle(cornerRadius: 22)
                                    .fill(Color.white)
                            )
                    }
                    .padding(.top, 10)
                }
                .padding(30)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(red: 0.1, green: 0.1, blue: 0.1))
                )
                .padding(30)
            }
        }
        .sheet(isPresented: $showAllFriends) {
            AllFriendsWithBadgeView(
                badge: badge,
                friends: friendsWithBadge
            )
        }
    }
    
    // MARK: - Animations
    
    private func startPulsingAnimation() {
        withAnimation(
            .easeInOut(duration: 1.5)
            .repeatForever(autoreverses: true)
        ) {
            pulseScale = 1.3
            pulseOpacity = 0.2
        }
    }
    
    private func startIconAnimation() {
        // Gentle breathing scale
        withAnimation(
            .easeInOut(duration: 2.0)
            .repeatForever(autoreverses: true)
        ) {
            iconScale = 1.1
        }
        
        // Gentle bounce
        withAnimation(
            .easeInOut(duration: 1.2)
            .repeatForever(autoreverses: true)
        ) {
            iconBounce = -5
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Friends With Badge View

struct FriendsWithBadgeView: View {
    let friends: [FriendBadgeInfo]
    let isLoading: Bool
    @Binding var showAllFriends: Bool
    
    private let maxDisplayCount = 5
    
    var body: some View {
        VStack(spacing: 12) {
            // Title
            if friends.isEmpty {
                Text("No friends have earned this badge")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
            } else {
                Text("\(friends.count) friend\(friends.count == 1 ? "" : "s") earned this badge")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
            }
            
            // Friend avatars row
            HStack(spacing: -8) {
                if isLoading {
                    // Loading placeholders
                    ForEach(0..<5, id: \.self) { _ in
                        FriendPlaceholderCircle()
                    }
                } else if friends.isEmpty {
                    // Empty state placeholders
                    ForEach(0..<5, id: \.self) { _ in
                        FriendPlaceholderCircle()
                    }
                } else {
                    // Actual friends
                    ForEach(friends.prefix(maxDisplayCount)) { friend in
                        FriendAvatarCircle(friend: friend)
                    }
                    
                    // Fill remaining spots with placeholders
                    if friends.count < maxDisplayCount {
                        ForEach(0..<(maxDisplayCount - friends.count), id: \.self) { _ in
                            FriendPlaceholderCircle()
                        }
                    }
                }
            }
            
            // View All button
            Button(action: { showAllFriends = true }) {
                HStack(spacing: 4) {
                    Text("VIEW ALL")
                        .font(.system(size: 13, weight: .bold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(Color(red: 0.4, green: 0.6, blue: 1.0))
            }
            .disabled(friends.isEmpty)
            .opacity(friends.isEmpty ? 0.5 : 1.0)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 0.18, green: 0.18, blue: 0.18))
        )
    }
}

// MARK: - Friend Avatar Circle

struct FriendAvatarCircle: View {
    let friend: FriendBadgeInfo
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(red: 0.25, green: 0.25, blue: 0.25), style: StrokeStyle(lineWidth: 2, dash: []))
                .frame(width: 50, height: 50)
            
            if let avatarURL = friend.avatarURL, let url = URL(string: avatarURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 44, height: 44)
                            .clipShape(Circle())
                    case .failure, .empty:
                        defaultAvatar
                    @unknown default:
                        defaultAvatar
                    }
                }
            } else {
                defaultAvatar
            }
        }
        .background(Color(red: 0.15, green: 0.15, blue: 0.15))
        .clipShape(Circle())
    }
    
    private var defaultAvatar: some View {
        Circle()
            .fill(Color(red: 0.25, green: 0.25, blue: 0.25))
            .frame(width: 44, height: 44)
            .overlay(
                Image(systemName: "person.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.gray)
            )
    }
}

// MARK: - Friend Placeholder Circle

struct FriendPlaceholderCircle: View {
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(red: 0.3, green: 0.3, blue: 0.3), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                .frame(width: 50, height: 50)
            
            Image(systemName: "person.fill")
                .font(.system(size: 20))
                .foregroundColor(Color(red: 0.35, green: 0.35, blue: 0.35))
        }
        .background(Color(red: 0.15, green: 0.15, blue: 0.15))
        .clipShape(Circle())
    }
}

// MARK: - All Friends With Badge View (Sheet)

struct AllFriendsWithBadgeView: View {
    let badge: Badge
    let friends: [FriendBadgeInfo]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                if friends.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "person.2.slash")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        
                        Text("No friends have earned this badge yet")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(friends) { friend in
                                FriendBadgeRow(friend: friend, badgeColor: badge.categoryColor)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("Friends with \(badge.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Friend Badge Row

struct FriendBadgeRow: View {
    let friend: FriendBadgeInfo
    let badgeColor: Color
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            if let avatarURL = friend.avatarURL, let url = URL(string: avatarURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 50, height: 50)
                            .clipShape(Circle())
                    case .failure, .empty:
                        defaultAvatar
                    @unknown default:
                        defaultAvatar
                    }
                }
            } else {
                defaultAvatar
            }
            
            // Name and date
            VStack(alignment: .leading, spacing: 4) {
                Text(friend.displayName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                
                if let date = friend.unlockedAt {
                    Text("Earned on \(formatDate(date))")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
            }
            
            Spacer()
            
            // Checkmark
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 20))
                .foregroundColor(badgeColor)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.12, green: 0.12, blue: 0.12))
        )
    }
    
    private var defaultAvatar: some View {
        Circle()
            .fill(Color(red: 0.25, green: 0.25, blue: 0.25))
            .frame(width: 50, height: 50)
            .overlay(
                Image(systemName: "person.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.gray)
            )
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Badge Unlock Animation

struct BadgeUnlockAnimation: View {
    let badge: Badge
    let onDismiss: () -> Void
    
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var rotation: Double = -30
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Celebration text
                Text("🎉 Badge Unlocked! 🎉")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.yellow)
                
                // Badge icon
                ZStack {
                    // Glow effect
                    Circle()
                        .fill(badge.categoryColor.opacity(0.3))
                        .frame(width: 160, height: 160)
                        .blur(radius: 20)
                    
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [badge.categoryColor.opacity(0.5), badge.categoryColor.opacity(0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 140, height: 140)
                    
                    Image(systemName: badge.sfSymbol)
                        .font(.system(size: 60))
                        .foregroundColor(badge.categoryColor)
                }
                .scaleEffect(scale)
                .rotationEffect(.degrees(rotation))
                
                // Badge name
                Text(badge.name)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                // Description
                Text(badge.description)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                // Continue button
                Button(action: onDismiss) {
                    Text("Awesome!")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.black)
                        .frame(width: 160, height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 25)
                                .fill(Color.yellow)
                        )
                }
                .padding(.top, 20)
            }
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                scale = 1.0
                opacity = 1.0
                rotation = 0
            }
        }
    }
}

#Preview {
    BadgesScreen(
        badgeService: BadgeService(userId: "test"),
        beerService: BeerService(userId: "test")
    )
}
