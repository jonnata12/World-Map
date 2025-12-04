//
//  BadgeService.swift
//  HoppyCenter
//

import SwiftUI
import FirebaseFirestore
import Combine
import WidgetKit

// MARK: - Badge Model

struct Badge: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let description: String
    let sfSymbol: String
    let category: BadgeCategory
    let requirement: BadgeRequirement
    var isUnlocked: Bool = false
    var unlockedAt: Date? = nil
    var progress: Double = 0 // 0.0 to 1.0
    
    // Colors for each category
    var categoryColor: Color {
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
    
    static func == (lhs: Badge, rhs: Badge) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Badge Category

enum BadgeCategory: String, Codable, CaseIterable {
    case beerCount = "Beer Count"
    case countries = "Countries"
    case continents = "Continents"
    case styles = "Styles"
    case ratings = "Ratings"
    case streaks = "Streaks"
    case special = "Special"
    case games = "Games"
    case posts = "Posts"
    
    var icon: String {
        switch self {
        case .beerCount: return "mug.fill"
        case .countries: return "globe"
        case .continents: return "map.fill"
        case .styles: return "paintpalette.fill"
        case .ratings: return "star.fill"
        case .streaks: return "flame.fill"
        case .special: return "sparkles"
        case .games: return "gamecontroller.fill"
        case .posts: return "text.bubble.fill"
        }
    }
}

// MARK: - Badge Requirement

enum BadgeRequirement: Codable, Equatable {
    case beerCount(Int)
    case countryCount(Int)
    case continentCount(Int)
    case styleCount(Int)
    case ratingCount(Int)
    case streak(Int)
    case specificCountry(String, Int)
    case specificStyle(String, Int)
    case averageRating(Double, ComparisonType)
    case fiveStarCount(Int)
    case gameWins(String, Int)
    case memoryGameTime(Int)
    case rouletteSafe(Int)
    case kingsComplete(Int)
    case postCount(Int)
    
    enum ComparisonType: String, Codable {
        case greaterThan
        case lessThan
    }
}

// MARK: - Friend Badge Info

struct FriendBadgeInfo: Identifiable {
    let id: String          // User ID
    let displayName: String
    let avatarURL: String?
    let unlockedAt: Date?
}

// MARK: - Badge Library

struct BadgeLibrary {
    static let allBadges: [Badge] = [
        // MARK: - Beer Count Badges (8)
        Badge(id: "first_sip", name: "First Sip", description: "Log your first beer", sfSymbol: "drop.fill", category: .beerCount, requirement: .beerCount(1)),
        Badge(id: "beer_curious", name: "Beer Curious", description: "Log 10 beers", sfSymbol: "questionmark.circle.fill", category: .beerCount, requirement: .beerCount(10)),
        Badge(id: "beer_enthusiast", name: "Beer Enthusiast", description: "Log 25 beers", sfSymbol: "mug.fill", category: .beerCount, requirement: .beerCount(25)),
        Badge(id: "beer_lover", name: "Beer Lover", description: "Log 50 beers", sfSymbol: "heart.fill", category: .beerCount, requirement: .beerCount(50)),
        Badge(id: "century_club", name: "Century Club", description: "Log 100 beers", sfSymbol: "checkmark.seal.fill", category: .beerCount, requirement: .beerCount(100)),
        Badge(id: "beer_veteran", name: "Beer Veteran", description: "Log 250 beers", sfSymbol: "medal.fill", category: .beerCount, requirement: .beerCount(250)),
        Badge(id: "beer_master", name: "Beer Master", description: "Log 500 beers", sfSymbol: "crown.fill", category: .beerCount, requirement: .beerCount(500)),
        Badge(id: "beer_legend", name: "Beer Legend", description: "Log 1000 beers", sfSymbol: "trophy.fill", category: .beerCount, requirement: .beerCount(1000)),
        
        // MARK: - Country Badges (8)
        Badge(id: "local_drinker", name: "Local Drinker", description: "Try beer from 1 country", sfSymbol: "mappin.circle.fill", category: .countries, requirement: .countryCount(1)),
        Badge(id: "border_hopper", name: "Border Hopper", description: "Try beers from 5 countries", sfSymbol: "figure.walk", category: .countries, requirement: .countryCount(5)),
        Badge(id: "traveler", name: "Traveler", description: "Try beers from 10 countries", sfSymbol: "airplane", category: .countries, requirement: .countryCount(10)),
        Badge(id: "globetrotter", name: "Globetrotter", description: "Try beers from 25 countries", sfSymbol: "globe", category: .countries, requirement: .countryCount(25)),
        Badge(id: "world_explorer", name: "World Explorer", description: "Try beers from 50 countries", sfSymbol: "globe.americas.fill", category: .countries, requirement: .countryCount(50)),
        Badge(id: "beer_diplomat", name: "Beer Diplomat", description: "Try beers from 100 countries", sfSymbol: "globe.europe.africa.fill", category: .countries, requirement: .countryCount(100)),
        Badge(id: "world_champion", name: "World Champion", description: "Try beers from 150 countries", sfSymbol: "globe.asia.australia.fill", category: .countries, requirement: .countryCount(150)),
        Badge(id: "beer_ambassador", name: "Beer Ambassador", description: "Try beers from all 195 countries", sfSymbol: "star.circle.fill", category: .countries, requirement: .countryCount(195)),
        
        // MARK: - Continent Badges (6)
        Badge(id: "european_tour", name: "European Tour", description: "Try beers from 10 European countries", sfSymbol: "building.columns.fill", category: .continents, requirement: .specificCountry("Europe", 10)),
        Badge(id: "asian_adventure", name: "Asian Adventure", description: "Try beers from 5 Asian countries", sfSymbol: "leaf.fill", category: .continents, requirement: .specificCountry("Asia", 5)),
        Badge(id: "americas_explorer", name: "Americas Explorer", description: "Try beers from 5 American countries", sfSymbol: "mountain.2.fill", category: .continents, requirement: .specificCountry("North America", 5)),
        Badge(id: "south_america_explorer", name: "South America Explorer", description: "Try beers from 3 South American countries", sfSymbol: "leaf.arrow.circlepath", category: .continents, requirement: .specificCountry("South America", 3)),
        Badge(id: "african_safari", name: "African Safari", description: "Try beers from 3 African countries", sfSymbol: "sun.max.fill", category: .continents, requirement: .specificCountry("Africa", 3)),
        Badge(id: "oceania_surfer", name: "Oceania Surfer", description: "Try beers from 2 Oceania countries", sfSymbol: "water.waves", category: .continents, requirement: .specificCountry("Oceania", 2)),
        Badge(id: "continental_master", name: "Continental Master", description: "Try beers from all 6 continents", sfSymbol: "globe.central.south.asia.fill", category: .continents, requirement: .continentCount(6)),
        
        // MARK: - Style Badges (5)
        Badge(id: "style_starter", name: "Style Starter", description: "Try 5 different styles", sfSymbol: "paintbrush.fill", category: .styles, requirement: .styleCount(5)),
        Badge(id: "style_explorer", name: "Style Explorer", description: "Try 10 different styles", sfSymbol: "magnifyingglass", category: .styles, requirement: .styleCount(10)),
        Badge(id: "style_connoisseur", name: "Style Connoisseur", description: "Try 20 different styles", sfSymbol: "graduationcap.fill", category: .styles, requirement: .styleCount(20)),
        Badge(id: "style_master", name: "Style Master", description: "Try 35 different styles", sfSymbol: "rosette", category: .styles, requirement: .styleCount(35)),
        Badge(id: "style_guru", name: "Style Guru", description: "Try 50 different styles", sfSymbol: "wand.and.stars", category: .styles, requirement: .styleCount(50)),
        
        // MARK: - Rating Badges (6)
        Badge(id: "first_review", name: "First Review", description: "Rate your first beer", sfSymbol: "pencil.circle.fill", category: .ratings, requirement: .ratingCount(1)),
        Badge(id: "critic", name: "Critic", description: "Rate 25 beers", sfSymbol: "text.badge.checkmark", category: .ratings, requirement: .ratingCount(25)),
        Badge(id: "reviewer", name: "Reviewer", description: "Rate 100 beers", sfSymbol: "doc.text.fill", category: .ratings, requirement: .ratingCount(100)),
        Badge(id: "perfect_10", name: "Perfect 10", description: "Give 10 five-star ratings", sfSymbol: "star.fill", category: .ratings, requirement: .fiveStarCount(10)),
        Badge(id: "high_standards", name: "High Standards", description: "Average rating below 3.0", sfSymbol: "eye.fill", category: .ratings, requirement: .averageRating(3.0, .lessThan)),
        Badge(id: "easy_pleaser", name: "Easy Pleaser", description: "Average rating above 4.5", sfSymbol: "face.smiling.fill", category: .ratings, requirement: .averageRating(4.5, .greaterThan)),
        
        // MARK: - Streak Badges (6)
        Badge(id: "getting_started", name: "Getting Started", description: "2-day logging streak", sfSymbol: "flame", category: .streaks, requirement: .streak(2)),
        Badge(id: "consistent", name: "Consistent", description: "3-day logging streak", sfSymbol: "flame.fill", category: .streaks, requirement: .streak(3)),
        Badge(id: "dedicated", name: "Dedicated", description: "7-day logging streak", sfSymbol: "bolt.fill", category: .streaks, requirement: .streak(7)),
        Badge(id: "committed", name: "Committed", description: "14-day logging streak", sfSymbol: "target", category: .streaks, requirement: .streak(14)),
        Badge(id: "unstoppable", name: "Unstoppable", description: "30-day logging streak", sfSymbol: "bolt.heart.fill", category: .streaks, requirement: .streak(30)),
        Badge(id: "legendary_streak", name: "Legendary Streak", description: "60-day logging streak", sfSymbol: "bolt.shield.fill", category: .streaks, requirement: .streak(60)),
        
        // MARK: - Special Badges (10)
        Badge(id: "oktoberfest", name: "Oktoberfest", description: "Try 5 German beers", sfSymbol: "leaf.circle.fill", category: .special, requirement: .specificCountry("Germany", 5)),
        Badge(id: "belgian_master", name: "Belgian Master", description: "Try 5 Belgian beers", sfSymbol: "square.stack.3d.up.fill", category: .special, requirement: .specificCountry("Belgium", 5)),
        Badge(id: "irish_spirit", name: "Irish Spirit", description: "Try 5 Irish beers", sfSymbol: "leaf.fill", category: .special, requirement: .specificCountry("UK", 5)),
        Badge(id: "american_dream", name: "American Dream", description: "Try 10 American beers", sfSymbol: "flag.fill", category: .special, requirement: .specificCountry("USA", 10)),
        Badge(id: "ipa_lover", name: "IPA Lover", description: "Try 10 IPAs", sfSymbol: "leaf.arrow.circlepath", category: .special, requirement: .specificStyle("IPA", 10)),
        Badge(id: "stout_heart", name: "Stout Heart", description: "Try 10 Stouts", sfSymbol: "heart.circle.fill", category: .special, requirement: .specificStyle("Stout", 10)),
        Badge(id: "lager_legend", name: "Lager Legend", description: "Try 10 Lagers", sfSymbol: "cup.and.saucer.fill", category: .special, requirement: .specificStyle("Lager", 10)),
        Badge(id: "wheat_wonder", name: "Wheat Wonder", description: "Try 5 Wheat beers", sfSymbol: "wind", category: .special, requirement: .specificStyle("Wheat", 5)),
        Badge(id: "sour_power", name: "Sour Power", description: "Try 5 Sour beers", sfSymbol: "bolt.circle.fill", category: .special, requirement: .specificStyle("Sour", 5)),
        Badge(id: "porter_pro", name: "Porter Pro", description: "Try 5 Porters", sfSymbol: "circle.fill", category: .special, requirement: .specificStyle("Porter", 5)),
        
        // MARK: - Game Badges (5)
        Badge(id: "memory_rookie", name: "Memory Rookie", description: "Win Memory Game once", sfSymbol: "brain", category: .games, requirement: .gameWins("memory", 1)),
        Badge(id: "memory_champ", name: "Memory Champ", description: "Win Memory Game 5 times", sfSymbol: "brain.head.profile", category: .games, requirement: .gameWins("memory", 5)),
        Badge(id: "quick_thinker", name: "Quick Thinker", description: "Win Memory Game under 20 seconds", sfSymbol: "hare.fill", category: .games, requirement: .memoryGameTime(20)),
        Badge(id: "lucky_spinner", name: "Lucky Spinner", description: "Land on Safe 5 times in a row", sfSymbol: "dice.fill", category: .games, requirement: .rouletteSafe(5)),
        Badge(id: "king_slayer", name: "King Slayer", description: "Complete Kings game 5 times", sfSymbol: "crown", category: .games, requirement: .kingsComplete(5)),
        
        // MARK: - Post Badges (7)
        Badge(id: "first_post", name: "First Post", description: "Share your first post", sfSymbol: "bubble.left.fill", category: .posts, requirement: .postCount(1)),
        Badge(id: "social_sipper", name: "Social Sipper", description: "Share 5 posts", sfSymbol: "person.2.fill", category: .posts, requirement: .postCount(5)),
        Badge(id: "regular_poster", name: "Regular Poster", description: "Share 10 posts", sfSymbol: "text.bubble.fill", category: .posts, requirement: .postCount(10)),
        Badge(id: "beer_blogger", name: "Beer Blogger", description: "Share 20 posts", sfSymbol: "doc.richtext.fill", category: .posts, requirement: .postCount(20)),
        Badge(id: "community_voice", name: "Community Voice", description: "Share 50 posts", sfSymbol: "megaphone.fill", category: .posts, requirement: .postCount(50)),
        Badge(id: "content_creator", name: "Content Creator", description: "Share 100 posts", sfSymbol: "star.bubble.fill", category: .posts, requirement: .postCount(100)),
        Badge(id: "beer_influencer", name: "Beer Influencer", description: "Share 1000 posts", sfSymbol: "sparkles.rectangle.stack.fill", category: .posts, requirement: .postCount(1000)),
        Badge(id: "legendary_poster", name: "Legendary Poster", description: "Share 5000 posts", sfSymbol: "crown.fill", category: .posts, requirement: .postCount(5000)),
    ]
}

// MARK: - Badge Service

class BadgeService: ObservableObject {
    @Published var badges: [Badge] = BadgeLibrary.allBadges
    @Published var unlockedBadges: [Badge] = []
    @Published var recentlyUnlocked: Badge? = nil
    @Published var showUnlockAnimation: Bool = false
    
    // Friends with badges
    @Published var friendsWithBadge: [String: [FriendBadgeInfo]] = [:] // badgeId -> friends
    @Published var isLoadingFriends: Bool = false
    
    private let db = Firestore.firestore()
    private let userId: String
    
    // Cache for following IDs
    private var followingIds: Set<String> = []
    
    // Cache for friend profiles
    private var friendProfiles: [String: (displayName: String, avatarURL: String?)] = [:]
    
    // Game stats (stored locally or in Firebase)
    @Published var memoryGameWins: Int = 0
    @Published var bestMemoryTime: Int = 999
    @Published var rouletteSafeStreak: Int = 0
    @Published var kingsGamesCompleted: Int = 0
    
    // Post count
    @Published var postCount: Int = 0
    
    init(userId: String) {
        self.userId = userId
        loadUnlockedBadges()
        loadGameStats()
        fetchPostCount()
        loadFollowingIds()
    }
    
    // MARK: - Load Following IDs
    
    private func loadFollowingIds() {
        db.collection("users")
            .document(userId)
            .collection("following")
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error = error {
                    print("❌ Error loading following IDs for badges:", error)
                    return
                }
                
                let ids = snapshot?.documents.map { $0.documentID } ?? []
                self.followingIds = Set(ids)
                print("👥 Loaded \(ids.count) following IDs for badge checking")
                
                // Pre-load friend profiles
                self.loadFriendProfiles(friendIds: ids)
            }
    }
    
    // MARK: - Load Friend Profiles
    
    private func loadFriendProfiles(friendIds: [String]) {
        for friendId in friendIds {
            db.collection("users").document(friendId).getDocument { [weak self] snapshot, _ in
                guard let self, let data = snapshot?.data() else { return }
                
                let displayName = data["displayName"] as? String
                    ?? data["display_name"] as? String
                    ?? data["name"] as? String
                    ?? data["username"] as? String
                    ?? "Unknown"
                let avatarURL = data["avatarURL"] as? String
                    ?? data["avatar_url"] as? String
                    ?? data["photoURL"] as? String
                    ?? data["profileImageURL"] as? String
                
                self.friendProfiles[friendId] = (displayName: displayName, avatarURL: avatarURL)
            }
        }
    }
    
    // MARK: - Fetch Friends With Badge (Direct Check)
    
    func fetchFriendsWithBadge(badgeId: String, completion: (() -> Void)? = nil) {
        // Check if already loaded
        if friendsWithBadge[badgeId] != nil {
            completion?()
            return
        }
        
        guard !followingIds.isEmpty else {
            DispatchQueue.main.async {
                self.friendsWithBadge[badgeId] = []
            }
            completion?()
            return
        }
        
        // Find the badge requirement
        guard let badge = BadgeLibrary.allBadges.first(where: { $0.id == badgeId }) else {
            completion?()
            return
        }
        
        isLoadingFriends = true
        
        let group = DispatchGroup()
        var friendsWithThisBadge: [FriendBadgeInfo] = []
        let lock = NSLock()
        
        for friendId in followingIds {
            group.enter()
            
            // Check if friend meets badge criteria directly
            checkFriendHasBadge(friendId: friendId, badge: badge) { [weak self] hasBadge, earnedDate in
                guard let self else {
                    group.leave()
                    return
                }
                
                if hasBadge {
                    let profile = self.friendProfiles[friendId]
                    let friendInfo = FriendBadgeInfo(
                        id: friendId,
                        displayName: profile?.displayName ?? "Unknown",
                        avatarURL: profile?.avatarURL,
                        unlockedAt: earnedDate
                    )
                    
                    lock.lock()
                    friendsWithThisBadge.append(friendInfo)
                    lock.unlock()
                }
                
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            // Sort by unlock date (most recent first)
            self.friendsWithBadge[badgeId] = friendsWithThisBadge.sorted {
                ($0.unlockedAt ?? Date.distantPast) > ($1.unlockedAt ?? Date.distantPast)
            }
            self.isLoadingFriends = false
            print("👥 Found \(friendsWithThisBadge.count) friends with badge '\(badgeId)'")
            completion?()
        }
    }
    
    // MARK: - Check Friend Has Badge (Direct Criteria Check)
    
    private func checkFriendHasBadge(friendId: String, badge: Badge, completion: @escaping (Bool, Date?) -> Void) {
        switch badge.requirement {
        case .beerCount(let required):
            checkFriendBeerCount(friendId: friendId, required: required, completion: completion)
            
        case .countryCount(let required):
            checkFriendCountryCount(friendId: friendId, required: required, completion: completion)
            
        case .styleCount(let required):
            checkFriendStyleCount(friendId: friendId, required: required, completion: completion)
            
        case .ratingCount(let required):
            checkFriendRatingCount(friendId: friendId, required: required, completion: completion)
            
        case .fiveStarCount(let required):
            checkFriendFiveStarCount(friendId: friendId, required: required, completion: completion)
            
        case .postCount(let required):
            checkFriendPostCount(friendId: friendId, required: required, completion: completion)
            
        case .specificCountry(let country, let required):
            checkFriendSpecificCountry(friendId: friendId, country: country, required: required, completion: completion)
            
        case .specificStyle(let style, let required):
            checkFriendSpecificStyle(friendId: friendId, style: style, required: required, completion: completion)
            
        case .continentCount(let required):
            checkFriendContinentCount(friendId: friendId, required: required, completion: completion)
            
        case .averageRating(let threshold, let comparison):
            checkFriendAverageRating(friendId: friendId, threshold: threshold, comparison: comparison, completion: completion)
            
        case .streak, .gameWins, .memoryGameTime, .rouletteSafe, .kingsComplete:
            // For complex badges (streaks, games), fall back to checking badges subcollection
            checkFriendBadgeSubcollection(friendId: friendId, badgeId: badge.id, completion: completion)
        }
    }
    
    // MARK: - Individual Badge Checks
    
    private func checkFriendBeerCount(friendId: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("mybeers")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                let hasBadge = docs.count >= required
                
                // Get the date when they reached the required count
                var earnedDate: Date? = nil
                if hasBadge {
                    let sortedDocs = docs.compactMap { doc -> (doc: QueryDocumentSnapshot, date: Date)? in
                        let data = doc.data()
                        if let timestamp = data["addedAt"] as? Timestamp {
                            return (doc: doc, date: timestamp.dateValue())
                        }
                        return nil
                    }.sorted { $0.date < $1.date }
                    
                    if sortedDocs.count >= required {
                        earnedDate = sortedDocs[required - 1].date
                    }
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendCountryCount(friendId: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("mybeers")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                let countries = Set(docs.compactMap { $0.data()["country"] as? String }.filter { !$0.isEmpty })
                let hasBadge = countries.count >= required
                
                // For simplicity, use the most recent beer date as earned date
                var earnedDate: Date? = nil
                if hasBadge {
                    let dates = docs.compactMap { ($0.data()["addedAt"] as? Timestamp)?.dateValue() }
                    earnedDate = dates.max()
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendStyleCount(friendId: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("mybeers")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { [weak self] snapshot, error in
                guard let self else {
                    completion(false, nil)
                    return
                }
                
                let docs = snapshot?.documents ?? []
                let beerIds = docs.compactMap { $0.data()["beerId"] as? String }
                
                guard !beerIds.isEmpty else {
                    completion(false, nil)
                    return
                }
                
                // Fetch styles from beers collection
                self.fetchStylesForBeers(beerIds: beerIds) { styles in
                    let uniqueStyles = Set(styles.filter { !$0.isEmpty })
                    let hasBadge = uniqueStyles.count >= required
                    
                    var earnedDate: Date? = nil
                    if hasBadge {
                        let dates = docs.compactMap { ($0.data()["addedAt"] as? Timestamp)?.dateValue() }
                        earnedDate = dates.max()
                    }
                    
                    completion(hasBadge, earnedDate)
                }
            }
    }
    
    private func fetchStylesForBeers(beerIds: [String], completion: @escaping ([String]) -> Void) {
        let batches = stride(from: 0, to: beerIds.count, by: 30).map {
            Array(beerIds[$0..<min($0 + 30, beerIds.count)])
        }
        
        let group = DispatchGroup()
        var allStyles: [String] = []
        let lock = NSLock()
        
        for batch in batches {
            group.enter()
            db.collection("beers")
                .whereField(FieldPath.documentID(), in: batch)
                .getDocuments { snapshot, _ in
                    let styles = snapshot?.documents.compactMap { $0.data()["beer_style"] as? String } ?? []
                    lock.lock()
                    allStyles.append(contentsOf: styles)
                    lock.unlock()
                    group.leave()
                }
        }
        
        group.notify(queue: .main) {
            completion(allStyles)
        }
    }
    
    private func checkFriendRatingCount(friendId: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("reviews")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                let hasBadge = docs.count >= required
                
                var earnedDate: Date? = nil
                if hasBadge {
                    let sortedDocs = docs.compactMap { doc -> Date? in
                        (doc.data()["createdAt"] as? Timestamp)?.dateValue()
                    }.sorted()
                    
                    if sortedDocs.count >= required {
                        earnedDate = sortedDocs[required - 1]
                    }
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendFiveStarCount(friendId: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("reviews")
            .whereField("userId", isEqualTo: friendId)
            .whereField("rating", isEqualTo: 5)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                let hasBadge = docs.count >= required
                
                var earnedDate: Date? = nil
                if hasBadge {
                    let dates = docs.compactMap { ($0.data()["createdAt"] as? Timestamp)?.dateValue() }
                    earnedDate = dates.max()
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendPostCount(friendId: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("posts")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                let hasBadge = docs.count >= required
                
                var earnedDate: Date? = nil
                if hasBadge {
                    let sortedDocs = docs.compactMap { doc -> Date? in
                        (doc.data()["createdAt"] as? Timestamp)?.dateValue()
                    }.sorted()
                    
                    if sortedDocs.count >= required {
                        earnedDate = sortedDocs[required - 1]
                    }
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendSpecificCountry(friendId: String, country: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        // Check if it's a continent
        let continents = ["Asia", "Europe", "Africa", "Oceania", "North America", "South America"]
        
        db.collection("mybeers")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                
                var count: Int
                if continents.contains(country) {
                    // Count unique countries in this continent
                    let countriesInContinent = docs.compactMap { $0.data()["country"] as? String }
                        .filter { CountryISOMapper.continent(from: $0) == country }
                    count = Set(countriesInContinent).count
                } else {
                    // Count beers from specific country
                    count = docs.filter { ($0.data()["country"] as? String) == country }.count
                }
                
                let hasBadge = count >= required
                
                var earnedDate: Date? = nil
                if hasBadge {
                    let dates = docs.compactMap { ($0.data()["addedAt"] as? Timestamp)?.dateValue() }
                    earnedDate = dates.max()
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendSpecificStyle(friendId: String, style: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("mybeers")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { [weak self] snapshot, error in
                guard let self else {
                    completion(false, nil)
                    return
                }
                
                let docs = snapshot?.documents ?? []
                let beerIds = docs.compactMap { $0.data()["beerId"] as? String }
                
                guard !beerIds.isEmpty else {
                    completion(false, nil)
                    return
                }
                
                self.fetchStylesForBeers(beerIds: beerIds) { styles in
                    let matchingCount = styles.filter { $0.localizedCaseInsensitiveContains(style) }.count
                    let hasBadge = matchingCount >= required
                    
                    var earnedDate: Date? = nil
                    if hasBadge {
                        let dates = docs.compactMap { ($0.data()["addedAt"] as? Timestamp)?.dateValue() }
                        earnedDate = dates.max()
                    }
                    
                    completion(hasBadge, earnedDate)
                }
            }
    }
    
    private func checkFriendContinentCount(friendId: String, required: Int, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("mybeers")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                let countries = docs.compactMap { $0.data()["country"] as? String }
                let continents = Set(countries.compactMap { CountryISOMapper.continent(from: $0) })
                let hasBadge = continents.count >= required
                
                var earnedDate: Date? = nil
                if hasBadge {
                    let dates = docs.compactMap { ($0.data()["addedAt"] as? Timestamp)?.dateValue() }
                    earnedDate = dates.max()
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendAverageRating(friendId: String, threshold: Double, comparison: BadgeRequirement.ComparisonType, completion: @escaping (Bool, Date?) -> Void) {
        db.collection("reviews")
            .whereField("userId", isEqualTo: friendId)
            .getDocuments { snapshot, error in
                let docs = snapshot?.documents ?? []
                
                guard docs.count >= 10 else {
                    completion(false, nil)
                    return
                }
                
                let ratings = docs.compactMap { doc -> Double? in
                    let data = doc.data()
                    if let rating = data["rating"] as? Double { return rating }
                    if let rating = data["rating"] as? Int { return Double(rating) }
                    return nil
                }
                
                guard !ratings.isEmpty else {
                    completion(false, nil)
                    return
                }
                
                let average = ratings.reduce(0, +) / Double(ratings.count)
                
                var hasBadge = false
                switch comparison {
                case .greaterThan:
                    hasBadge = average > threshold
                case .lessThan:
                    hasBadge = average < threshold && average > 0
                }
                
                var earnedDate: Date? = nil
                if hasBadge {
                    let dates = docs.compactMap { ($0.data()["createdAt"] as? Timestamp)?.dateValue() }
                    earnedDate = dates.max()
                }
                
                completion(hasBadge, earnedDate)
            }
    }
    
    private func checkFriendBadgeSubcollection(friendId: String, badgeId: String, completion: @escaping (Bool, Date?) -> Void) {
        // Fallback: check if badge exists in their badges subcollection
        db.collection("users")
            .document(friendId)
            .collection("badges")
            .document(badgeId)
            .getDocument { snapshot, error in
                if let data = snapshot?.data(), snapshot?.exists == true {
                    let unlockedAt = (data["unlockedAt"] as? Timestamp)?.dateValue()
                    completion(true, unlockedAt)
                } else {
                    completion(false, nil)
                }
            }
    }
    
    // MARK: - Fetch Post Count
    
    func fetchPostCount(completion: (() -> Void)? = nil) {
        db.collection("posts")
            .whereField("userId", isEqualTo: userId)
            .getDocuments { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("❌ Error fetching post count: \(error)")
                    completion?()
                    return
                }
                
                if let documents = snapshot?.documents {
                    DispatchQueue.main.async {
                        self.postCount = documents.count
                        print("📝 Post count: \(self.postCount)")
                        completion?()
                    }
                } else {
                    completion?()
                }
            }
    }
    
    // MARK: - Check All Badges
    
    func checkBadges(
        beerCount: Int,
        countryCount: Int,
        continentsExplored: Set<String>,
        styleCount: Int,
        ratedBeersCount: Int,
        fiveStarCount: Int,
        averageRating: Double,
        longestStreak: Int,
        beersByCountry: [String: Int],
        beersByStyle: [String: Int],
        postCount: Int = 0
    ) {
        var newlyUnlocked: [Badge] = []
        
        for i in 0..<badges.count {
            var badge = badges[i]
            
            if badge.isUnlocked { continue }
            
            var shouldUnlock = false
            var progress: Double = 0
            
            switch badge.requirement {
            case .beerCount(let required):
                progress = Double(beerCount) / Double(required)
                shouldUnlock = beerCount >= required
                
            case .countryCount(let required):
                progress = Double(countryCount) / Double(required)
                shouldUnlock = countryCount >= required
                
            case .continentCount(let required):
                progress = Double(continentsExplored.count) / Double(required)
                shouldUnlock = continentsExplored.count >= required
                
            case .styleCount(let required):
                progress = Double(styleCount) / Double(required)
                shouldUnlock = styleCount >= required
                
            case .ratingCount(let required):
                progress = Double(ratedBeersCount) / Double(required)
                shouldUnlock = ratedBeersCount >= required
                
            case .fiveStarCount(let required):
                progress = Double(fiveStarCount) / Double(required)
                shouldUnlock = fiveStarCount >= required
                
            case .averageRating(let threshold, let comparison):
                if ratedBeersCount >= 10 {
                    switch comparison {
                    case .greaterThan:
                        progress = averageRating / 5.0
                        shouldUnlock = averageRating > threshold
                    case .lessThan:
                        progress = (5.0 - averageRating) / 5.0
                        shouldUnlock = averageRating < threshold && averageRating > 0
                    }
                }
                
            case .streak(let required):
                progress = Double(longestStreak) / Double(required)
                shouldUnlock = longestStreak >= required
                
            case .specificCountry(let country, let required):
                // Check if it's a continent name
                let continents = ["Asia", "Europe", "Africa", "Oceania", "North America", "South America"]
                if continents.contains(country) {
                    // Count unique countries in this continent that user has tried
                    let countriesInContinent = beersByCountry.keys.filter {
                        CountryISOMapper.continent(from: $0) == country
                    }
                    let count = countriesInContinent.count
                    progress = Double(count) / Double(required)
                    shouldUnlock = count >= required
                } else {
                    let count = beersByCountry[country] ?? 0
                    progress = Double(count) / Double(required)
                    shouldUnlock = count >= required
                }
                
            case .specificStyle(let style, let required):
                let count = beersByStyle.filter { $0.key.localizedCaseInsensitiveContains(style) }.values.reduce(0, +)
                progress = Double(count) / Double(required)
                shouldUnlock = count >= required
                
            case .gameWins(let game, let required):
                if game == "memory" {
                    progress = Double(memoryGameWins) / Double(required)
                    shouldUnlock = memoryGameWins >= required
                }
                
            case .memoryGameTime(let seconds):
                if bestMemoryTime < 999 {
                    progress = bestMemoryTime <= seconds ? 1.0 : Double(seconds) / Double(bestMemoryTime)
                    shouldUnlock = bestMemoryTime <= seconds
                }
                
            case .rouletteSafe(let required):
                progress = Double(rouletteSafeStreak) / Double(required)
                shouldUnlock = rouletteSafeStreak >= required
                
            case .kingsComplete(let required):
                progress = Double(kingsGamesCompleted) / Double(required)
                shouldUnlock = kingsGamesCompleted >= required
                
            case .postCount(let required):
                progress = Double(postCount) / Double(required)
                shouldUnlock = postCount >= required
            }
            
            badge.progress = min(progress, 1.0)
            
            if shouldUnlock && !badge.isUnlocked {
                badge.isUnlocked = true
                badge.unlockedAt = Date()
                newlyUnlocked.append(badge)
                saveBadgeUnlock(badge)
            }
            
            badges[i] = badge
        }
        
        unlockedBadges = badges.filter { $0.isUnlocked }
        
        if let firstNew = newlyUnlocked.first {
            DispatchQueue.main.async {
                self.recentlyUnlocked = firstNew
                self.showUnlockAnimation = true
            }
        }
        
        // Sync badges to widget
        syncBadgesToWidget()
    }
    
    // MARK: - Widget Sync
    
    func syncBadgesToWidget() {
        let sharedManager = SharedDataManager.shared
        let unlockedCount = badges.filter { $0.isUnlocked }.count
        let totalCount = badges.count
        
        // Find next badge to unlock (closest to completion)
        let lockedBadges = badges.filter { !$0.isUnlocked && $0.progress > 0 }
        let nextBadge = lockedBadges.max(by: { $0.progress < $1.progress })
        
        var sharedNextBadge: SharedBadge? = nil
        if let next = nextBadge {
            sharedNextBadge = SharedBadge(
                id: next.id,
                name: next.name,
                sfSymbol: next.sfSymbol,
                categoryColor: next.categoryColor.toHex(),
                unlockedAt: next.unlockedAt,
                progress: next.progress,
                isUnlocked: next.isUnlocked
            )
        }
        
        // Save badge progress
        sharedManager.saveBadgeProgress(unlocked: unlockedCount, total: totalCount)
        sharedManager.saveNextBadge(sharedNextBadge)
        
        // Force widget refresh on main thread
        DispatchQueue.main.async {
            sharedManager.refreshBadgeWidgets()
        }
        
        print("🏆 Badge data synced - \(unlockedCount)/\(totalCount) unlocked")
        
        // Debug: Print all shared data
        #if DEBUG
        sharedManager.debugPrintAllData()
        #endif
    }
    
    // MARK: - Game Stats Updates
    
    func recordMemoryGameWin(timeInSeconds: Int) {
        memoryGameWins += 1
        if timeInSeconds < bestMemoryTime {
            bestMemoryTime = timeInSeconds
        }
        saveGameStats()
    }
    
    func recordRouletteSafe() {
        rouletteSafeStreak += 1
        saveGameStats()
    }
    
    func resetRouletteStreak() {
        rouletteSafeStreak = 0
        saveGameStats()
    }
    
    func recordKingsComplete() {
        kingsGamesCompleted += 1
        saveGameStats()
    }
    
    // MARK: - Firebase Operations
    
    private func saveBadgeUnlock(_ badge: Badge) {
        let data: [String: Any] = [
            "badgeId": badge.id,
            "unlockedAt": Timestamp(date: badge.unlockedAt ?? Date())
        ]
        
        db.collection("users").document(userId).collection("badges").document(badge.id).setData(data) { error in
            if let error = error {
                print("❌ Error saving badge: \(error)")
            } else {
                print("✅ Badge unlocked: \(badge.name)")
            }
        }
    }
    
    private func loadUnlockedBadges() {
        db.collection("users").document(userId).collection("badges").getDocuments { [weak self] snapshot, error in
            guard let self = self, let documents = snapshot?.documents else { return }
            
            for doc in documents {
                let badgeId = doc.documentID
                let unlockedAt = (doc.data()["unlockedAt"] as? Timestamp)?.dateValue()
                
                if let index = self.badges.firstIndex(where: { $0.id == badgeId }) {
                    self.badges[index].isUnlocked = true
                    self.badges[index].unlockedAt = unlockedAt
                    self.badges[index].progress = 1.0
                }
            }
            
            self.unlockedBadges = self.badges.filter { $0.isUnlocked }
            print("✅ Loaded \(self.unlockedBadges.count) unlocked badges")
            
            // Sync to widget after loading
            self.syncBadgesToWidget()
        }
    }
    
    private func saveGameStats() {
        let data: [String: Any] = [
            "memoryGameWins": memoryGameWins,
            "bestMemoryTime": bestMemoryTime,
            "rouletteSafeStreak": rouletteSafeStreak,
            "kingsGamesCompleted": kingsGamesCompleted
        ]
        
        db.collection("users").document(userId).collection("stats").document("games").setData(data, merge: true)
    }
    
    private func loadGameStats() {
        db.collection("users").document(userId).collection("stats").document("games").getDocument { [weak self] snapshot, error in
            guard let self = self, let data = snapshot?.data() else { return }
            
            self.memoryGameWins = data["memoryGameWins"] as? Int ?? 0
            self.bestMemoryTime = data["bestMemoryTime"] as? Int ?? 999
            self.rouletteSafeStreak = data["rouletteSafeStreak"] as? Int ?? 0
            self.kingsGamesCompleted = data["kingsGamesCompleted"] as? Int ?? 0
        }
    }
}
