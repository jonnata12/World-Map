//
//  BeerService.swift
//  HoppyCenter
//

import Foundation
import Combine
import FirebaseFirestore
import WidgetKit

// MARK: - Simple link from mybeers → country

/// One beer entry associated with a country (from `mybeers`)
struct CountryBeer: Identifiable {
    let id: String          // Firestore doc id (mybeers doc id)
    let beerId: String
    let countryName: String // e.g. "Brazil"
}

/// Rich beer info to show in the sheet (joined with `beers` + `reviews`)
struct BeerDisplay: Identifiable {
    let id: String          // beerId
    let name: String
    let abvText: String
    let ibuText: String
    let rating: Double      // ⭐️ 0–5 (decimals allowed)
    let imageURL: String?
}

/// Beer info for the portfolio grid
struct BeerPortfolioItem: Identifiable {
    let id: String          // beerId
    let name: String
    let imageURL: String?
    let rating: Double      // Average rating from all reviews
    let country: String
    let beerStyle: String
    var isInMyBeers: Bool
}

/// Full beer info for statistics
struct BeerStatItem: Identifiable {
    let id: String
    let odooBeerId: String
    let beerName: String
    let imageURL: String?
    let rating: Double      // Average rating from ALL users
    let userRating: Double  // THIS user's personal rating
    let country: String
    let beerStyle: String
    let brewery: String
    let addedAt: Date?
    
    // Convenience properties for backward compatibility
    var name: String { beerName }
}

/// Statistics data structure
struct BeerStatistics {
    // Overview
    var totalBeers: Int = 0
    var totalCountries: Int = 0
    var averageRating: Double = 0.0
    var favoriteStyle: String = ""
    var favoriteStyleCount: Int = 0
    var favoriteCountry: String = ""
    var favoriteCountryCount: Int = 0
    
    // Charts data
    var beersByStyle: [(style: String, count: Int)] = []
    var beersByCountry: [(country: String, count: Int)] = []
    var ratingDistribution: [Int: Int] = [:] // rating (1-5) -> count
    var beersByMonth: [(month: String, count: Int)] = []
    
    // Records
    var highestRatedBeer: BeerStatItem?
    var lowestRatedBeer: BeerStatItem?
    var firstBeerAdded: BeerStatItem?
    var mostRecentBeer: BeerStatItem?
    var countryWithHighestAvgRating: (country: String, rating: Double)?
    
    // Fun facts
    var countryPercentage: Double = 0.0
    var mostProductiveMonth: (month: String, count: Int)?
    var highestRatedStyle: (style: String, rating: Double)?
}

/// Style comparison data - user's rating vs other users
struct StyleComparisonData {
    let style: String
    let userAvg: Double
    let userCount: Int
    let othersAvg: Double
    let othersCount: Int
    var isHigher: Bool { userAvg > othersAvg }
    var difference: Double { abs(userAvg - othersAvg) }
}

// MARK: - Follower/Following Data Structures

/// Represents a user profile for follower/following lists
struct UserProfile: Identifiable {
    let id: String          // Firestore user ID
    let displayName: String
    let avatarURL: String?
    let beerCount: Int      // Number of beers in their collection
    let countryCount: Int   // Number of countries visited
}

/// Service responsible for:
/// 1. Loading all `mybeers` for the user (to know visited countries)
/// 2. Loading richer beer info per country on demand
/// 3. Loading all beers for the portfolio
/// 4. Computing statistics
/// 5. Managing followers/following relationships
final class BeerService: ObservableObject {

    // MARK: - Published state

    @Published var beersByCountry: [String: [CountryBeer]] = [:]
    @Published var visitedCountryISO: Set<String> = []
    @Published var displayBeersByCountry: [String: [BeerDisplay]] = [:]
    @Published var allBeers: [BeerPortfolioItem] = []
    @Published var isLoadingPortfolio = false
    @Published var myBeerIds: Set<String> = []
    
    // Statistics
    @Published var myBeerStats: [BeerStatItem] = []
    @Published var statistics: BeerStatistics = BeerStatistics()
    @Published var isLoadingStatistics = false
    @Published var styleComparisons: [StyleComparisonData] = []
    
    // Followers/Following
    @Published var followers: [UserProfile] = []
    @Published var following: [UserProfile] = []
    @Published var followerCount: Int = 0
    @Published var followingCount: Int = 0
    @Published var isLoadingFollowers = false
    @Published var isLoadingFollowing = false
    
    // Cache for beer average ratings
    private var beerAverageRatings: [String: Double] = [:]
    
    // Cache for quick "am I following?" checks
    private var followingIds: Set<String> = []

    // MARK: - Firestore

    private let userId: String
    private let db = Firestore.firestore()

    init(userId: String) {
        self.userId = userId
        refreshVisitedCountries()
    }

    // MARK: - 1) Load mybeers → visited countries

    func refreshVisitedCountries() {
        print("🍺 BeerService.refreshVisitedCountries() for userId = \(userId)")

        db.collection("mybeers")
            .whereField("userId", isEqualTo: userId)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }

                if let error = error {
                    print("❌ Firestore error loading mybeers:", error)
                    return
                }

                let docs = snapshot?.documents ?? []
                print("🔍 Retrieved \(docs.count) docs")

                var isoSet: Set<String> = []
                var byCountry: [String: [CountryBeer]] = [:]
                var beerIds: Set<String> = []

                for doc in docs {
                    let data = doc.data()
                    let countryName = data["country"] as? String ?? ""
                    let beerId      = data["beerId"]   as? String ?? ""
                    let id          = doc.documentID

                    // Use the comprehensive mapper
                    let iso = CountryISOMapper.isoCode(from: countryName)

                    print("📄 mybeers doc=\(id) country='\(countryName)' → iso=\(iso) beerId=\(beerId)")

                    isoSet.insert(iso)
                    beerIds.insert(beerId)

                    let entry = CountryBeer(id: id, beerId: beerId, countryName: countryName)
                    byCountry[iso, default: []].append(entry)
                }

                DispatchQueue.main.async {
                    self.visitedCountryISO = isoSet
                    self.beersByCountry = byCountry
                    self.myBeerIds = beerIds
                    print("✅ Updated visitedCountryISO =", isoSet)
                    print("✅ beersByCountry keys:", byCountry.keys)
                    print("✅ myBeerIds count:", beerIds.count)
                }
            }
    }

    // MARK: - 2) Load rich beers for one country

    func loadDisplayBeers(for iso: String) {
        print("🍻 loadDisplayBeers called for iso: \(iso)")
        print("🍻 beersByCountry keys: \(beersByCountry.keys)")
        
        guard let entries = beersByCountry[iso], !entries.isEmpty else {
            print("⚠️ No beers for ISO \(iso) in beersByCountry")
            DispatchQueue.main.async {
                self.displayBeersByCountry[iso] = []
            }
            return
        }

        print("🍻 Loading display beers for iso=\(iso), count=\(entries.count)")

        let group = DispatchGroup()
        var results: [BeerDisplay] = []

        for entry in entries {
            group.enter()
            let beerId = entry.beerId
            
            print("🍻 Loading beer: \(beerId)")

            // 1) Fetch beer core data
            db.collection("beers").document(beerId).getDocument { [weak self] beerSnap, beerError in
                guard let self else { group.leave(); return }

                var name = "(Unnamed beer)"
                var abvText = "N/A"
                var ibuText = "N/A"
                var imageURL: String?

                if let data = beerSnap?.data() {
                    if let displayName = data["display_name"] as? String, !displayName.isEmpty {
                        name = displayName
                    }
                    if let abvVal = data["abv"] {
                        abvText = self.stringFromNumber(abvVal)
                    }
                    if let ibuVal = data["ibu"] {
                        ibuText = self.stringFromNumber(ibuVal)
                    }
                    if let url = data["image_url"] as? String, !url.isEmpty {
                        imageURL = url
                    }
                }

                // 2) Fetch average rating from all reviews for this beer
                self.db.collection("reviews")
                    .whereField("beerId", isEqualTo: beerId)
                    .getDocuments { reviewSnap, reviewError in

                        var rating: Double = 0.0
                        
                        if let reviewDocs = reviewSnap?.documents, !reviewDocs.isEmpty {
                            var totalRating: Double = 0.0
                            var count: Int = 0
                            
                            for reviewDoc in reviewDocs {
                                let rData = reviewDoc.data()
                                let reviewRating = self.doubleFromNumber(rData["rating"] ?? 0)
                                if reviewRating > 0 {
                                    totalRating += reviewRating
                                    count += 1
                                }
                            }
                            
                            if count > 0 {
                                rating = totalRating / Double(count)
                            }
                        }

                        let display = BeerDisplay(
                            id: beerId,
                            name: name,
                            abvText: abvText,
                            ibuText: ibuText,
                            rating: rating,
                            imageURL: imageURL
                        )

                        results.append(display)
                        group.leave()
                    }
            }
        }

        group.notify(queue: .main) {
            self.displayBeersByCountry[iso] =
                results.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

            print("✅ Loaded \(results.count) display beers for \(iso)")
            print("✅ displayBeersByCountry[\(iso)] now has \(self.displayBeersByCountry[iso]?.count ?? 0) beers")
        }
    }

    // MARK: - 3) Load all beers for portfolio with average ratings

    func loadAllBeers() {
        guard !isLoadingPortfolio else { return }
        isLoadingPortfolio = true
        
        print("🍺 Loading all beers for portfolio")

        // First, load all reviews to calculate average ratings
        db.collection("reviews")
            .getDocuments { [weak self] reviewSnapshot, reviewError in
                guard let self else { return }

                if let error = reviewError {
                    print("❌ Firestore error loading reviews:", error)
                }

                // Calculate average ratings per beer
                var ratingsByBeer: [String: [Double]] = [:]
                
                if let reviewDocs = reviewSnapshot?.documents {
                    print("🔍 Retrieved \(reviewDocs.count) reviews")
                    
                    for reviewDoc in reviewDocs {
                        let data = reviewDoc.data()
                        let beerId = data["beerId"] as? String ?? ""
                        let rating = self.doubleFromNumber(data["rating"] ?? 0)
                        
                        if !beerId.isEmpty && rating > 0 {
                            ratingsByBeer[beerId, default: []].append(rating)
                        }
                    }
                }
                
                // Calculate averages
                var averageRatings: [String: Double] = [:]
                for (beerId, ratings) in ratingsByBeer {
                    let average = ratings.reduce(0, +) / Double(ratings.count)
                    averageRatings[beerId] = average
                }
                
                self.beerAverageRatings = averageRatings
                print("📊 Calculated average ratings for \(averageRatings.count) beers")

                // Now load all beers
                self.db.collection("beers")
                    .getDocuments { [weak self] snapshot, error in
                        guard let self else { return }

                        if let error = error {
                            print("❌ Firestore error loading all beers:", error)
                            DispatchQueue.main.async {
                                self.isLoadingPortfolio = false
                            }
                            return
                        }

                        let docs = snapshot?.documents ?? []
                        print("🔍 Retrieved \(docs.count) beers from portfolio")

                        var results: [BeerPortfolioItem] = []

                        for doc in docs {
                            let data = doc.data()
                            let beerId = doc.documentID
                            let name = data["display_name"] as? String ?? "(Unnamed)"
                            let imageURL = data["image_url"] as? String
                            let country = data["country"] as? String ?? ""
                            let beerStyle = data["beer_style"] as? String ?? ""
                            let isInMyBeers = self.myBeerIds.contains(beerId)
                            
                            // Get average rating from our calculated averages
                            let rating = self.beerAverageRatings[beerId] ?? 0.0

                            let item = BeerPortfolioItem(
                                id: beerId,
                                name: name,
                                imageURL: imageURL,
                                rating: rating,
                                country: country,
                                beerStyle: beerStyle,
                                isInMyBeers: isInMyBeers
                            )
                            results.append(item)
                        }

                        DispatchQueue.main.async {
                            self.allBeers = results.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                            self.isLoadingPortfolio = false
                            print("✅ Loaded \(results.count) beers for portfolio")
                            
                            // Debug: Print beers with ratings
                            let beersWithRatings = results.filter { $0.rating > 0 }
                            print("📊 Beers with ratings: \(beersWithRatings.count)")
                            for beer in beersWithRatings.prefix(5) {
                                print("   - \(beer.name): \(String(format: "%.1f", beer.rating))⭐")
                            }
                        }
                    }
            }
    }

    // MARK: - 4) Add beer to mybeers

    func addBeerToMyBeers(beerId: String, country: String, completion: @escaping (Bool) -> Void) {
        let data: [String: Any] = [
            "userId": userId,
            "beerId": beerId,
            "country": country,
            "addedAt": FieldValue.serverTimestamp()
        ]

        db.collection("mybeers").addDocument(data: data) { [weak self] error in
            if let error = error {
                print("❌ Error adding beer to mybeers:", error)
                completion(false)
            } else {
                print("✅ Added beer \(beerId) to mybeers")
                DispatchQueue.main.async {
                    self?.myBeerIds.insert(beerId)
                    // Update the portfolio item
                    if let index = self?.allBeers.firstIndex(where: { $0.id == beerId }) {
                        self?.allBeers[index].isInMyBeers = true
                    }
                }
                self?.refreshVisitedCountries()
                self?.loadStatistics() // Reload stats which will sync to widget
                completion(true)
            }
        }
    }

    // MARK: - 5) Remove beer from mybeers

    func removeBeerFromMyBeers(beerId: String, completion: @escaping (Bool) -> Void) {
        db.collection("mybeers")
            .whereField("userId", isEqualTo: userId)
            .whereField("beerId", isEqualTo: beerId)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }

                if let error = error {
                    print("❌ Error finding beer to remove:", error)
                    completion(false)
                    return
                }

                guard let doc = snapshot?.documents.first else {
                    print("⚠️ Beer not found in mybeers")
                    completion(false)
                    return
                }

                doc.reference.delete { error in
                    if let error = error {
                        print("❌ Error removing beer from mybeers:", error)
                        completion(false)
                    } else {
                        print("✅ Removed beer \(beerId) from mybeers")
                        DispatchQueue.main.async {
                            self.myBeerIds.remove(beerId)
                            // Update the portfolio item
                            if let index = self.allBeers.firstIndex(where: { $0.id == beerId }) {
                                self.allBeers[index].isInMyBeers = false
                            }
                        }
                        self.refreshVisitedCountries()
                        self.loadStatistics() // Reload stats which will sync to widget
                        completion(true)
                    }
                }
            }
    }

    // MARK: - 6) Load Statistics

    func loadStatistics() {
        guard !isLoadingStatistics else { return }
        isLoadingStatistics = true
        
        print("📊 Loading statistics for userId = \(userId)")

        // First, load all mybeers with their dates
        db.collection("mybeers")
            .whereField("userId", isEqualTo: userId)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }

                if let error = error {
                    print("❌ Firestore error loading mybeers for stats:", error)
                    DispatchQueue.main.async {
                        self.isLoadingStatistics = false
                    }
                    return
                }

                let docs = snapshot?.documents ?? []
                print("📊 Retrieved \(docs.count) mybeers docs for stats")

                let group = DispatchGroup()
                var statItems: [BeerStatItem] = []

                for doc in docs {
                    group.enter()
                    let data = doc.data()
                    let beerId = data["beerId"] as? String ?? ""
                    let country = data["country"] as? String ?? ""
                    
                    // Prioritize updatedAt, fall back to addedAt
                    let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
                    let addedAt = (data["addedAt"] as? Timestamp)?.dateValue()
                    let beerDate = updatedAt ?? addedAt

                    // Fetch beer details
                    self.db.collection("beers").document(beerId).getDocument { beerSnap, _ in
                        var name = "(Unnamed)"
                        var imageURL: String?
                        var beerStyle = ""
                        var brewery = ""

                        if let beerData = beerSnap?.data() {
                            name = beerData["display_name"] as? String ?? "(Unnamed)"
                            imageURL = beerData["image_url"] as? String
                            beerStyle = beerData["beer_style"] as? String ?? ""
                            brewery = beerData["brewery_name"] as? String ?? ""
                            
                            // 🖼️ DEBUG: Log imageURL from Firebase
                            print("🖼️ Firebase: Beer '\(name)' image_url = \(imageURL ?? "nil")")
                        }

                        // Fetch THIS USER's rating for this beer
                        self.db.collection("reviews")
                            .whereField("beerId", isEqualTo: beerId)
                            .whereField("userId", isEqualTo: self.userId)
                            .getDocuments { userReviewSnap, _ in
                                var userRating: Double = 0.0
                                
                                // Get user's personal rating
                                if let userReviewDoc = userReviewSnap?.documents.first {
                                    let rData = userReviewDoc.data()
                                    userRating = self.doubleFromNumber(rData["rating"] ?? 0)
                                    print("⭐ User rating for '\(name)': \(userRating)")
                                }
                                
                                // Also fetch average rating from ALL reviews
                                self.db.collection("reviews")
                                    .whereField("beerId", isEqualTo: beerId)
                                    .getDocuments { allReviewSnap, _ in
                                        var avgRating: Double = 0.0

                                        if let reviewDocs = allReviewSnap?.documents, !reviewDocs.isEmpty {
                                            var totalRating: Double = 0.0
                                            var count: Int = 0
                                            
                                            for reviewDoc in reviewDocs {
                                                let rData = reviewDoc.data()
                                                let reviewRating = self.doubleFromNumber(rData["rating"] ?? 0)
                                                if reviewRating > 0 {
                                                    totalRating += reviewRating
                                                    count += 1
                                                }
                                            }
                                            
                                            if count > 0 {
                                                avgRating = totalRating / Double(count)
                                            }
                                        }

                                        let item = BeerStatItem(
                                            id: doc.documentID,
                                            odooBeerId: beerId,
                                            beerName: name,
                                            imageURL: imageURL,
                                            rating: avgRating,       // Average from all users
                                            userRating: userRating,  // This user's personal rating
                                            country: country,
                                            beerStyle: beerStyle,
                                            brewery: brewery,
                                            addedAt: beerDate
                                        )
                                        statItems.append(item)
                                        group.leave()
                                    }
                            }
                    }
                }

                group.notify(queue: .main) {
                    self.myBeerStats = statItems
                    self.computeStatistics(from: statItems)
                    self.isLoadingStatistics = false
                    print("📊 Loaded \(statItems.count) beer stats")
                    
                    // Debug: Print user ratings
                    let withUserRatings = statItems.filter { $0.userRating > 0 }
                    print("⭐ Beers with user ratings: \(withUserRatings.count)/\(statItems.count)")
                    
                    // 🖼️ DEBUG: Summary of imageURLs in myBeerStats
                    let statsWithImages = statItems.filter { $0.imageURL != nil && !$0.imageURL!.isEmpty }
                    print("🖼️ Stats Summary: \(statsWithImages.count)/\(statItems.count) beers have imageURLs")
                    
                    // Fetch style comparisons (user vs others)
                    self.fetchStyleComparisons(from: statItems)
                    
                    // Sync data to widgets
                    self.syncDataToWidget()
                }
            }
    }
    
    // MARK: - 6b) Fetch Style Comparisons (User vs Other Users)
    
    private func fetchStyleComparisons(from items: [BeerStatItem]) {
        print("📊 fetchStyleComparisons: Starting...")
        
        // Group user's ratings by style (only styles with 3+ ratings)
        var userStyleRatings: [String: [Double]] = [:]
        for item in items where item.userRating > 0 && !item.beerStyle.isEmpty {
            userStyleRatings[item.beerStyle, default: []].append(item.userRating)
        }
        
        // Filter to styles with 3+ ratings
        let qualifyingStyles = userStyleRatings.filter { $0.value.count >= 3 }
        
        guard !qualifyingStyles.isEmpty else {
            print("📊 fetchStyleComparisons: No styles with 3+ ratings")
            DispatchQueue.main.async {
                self.styleComparisons = []
            }
            return
        }
        
        print("📊 fetchStyleComparisons: Found \(qualifyingStyles.count) styles with 3+ ratings")
        for (style, ratings) in qualifyingStyles {
            let avg = ratings.reduce(0, +) / Double(ratings.count)
            print("   - '\(style)': \(ratings.count) ratings, user avg: \(String(format: "%.2f", avg))")
        }
        
        // For each qualifying style, fetch all reviews from other users
        let styleNames = Array(qualifyingStyles.keys)
        
        // First, get all beer IDs for these styles
        db.collection("beers")
            .whereField("beer_style", in: styleNames)
            .getDocuments { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("❌ Error fetching beers by style: \(error)")
                    return
                }
                
                let docs = snapshot?.documents ?? []
                print("📊 fetchStyleComparisons: Found \(docs.count) beers matching styles")
                
                // Build map of beerId -> style
                var beerStyleMap: [String: String] = [:]
                for doc in docs {
                    let beerId = doc.documentID
                    let style = doc.data()["beer_style"] as? String ?? ""
                    if !style.isEmpty {
                        beerStyleMap[beerId] = style
                    }
                }
                
                guard !beerStyleMap.isEmpty else {
                    print("📊 fetchStyleComparisons: No beers found for styles")
                    return
                }
                
                // Now fetch all reviews for these beers
                let beerIds = Array(beerStyleMap.keys)
                
                // Firestore 'in' query limited to 30 items, so batch if needed
                let batches = stride(from: 0, to: beerIds.count, by: 30).map {
                    Array(beerIds[$0..<min($0 + 30, beerIds.count)])
                }
                
                let group = DispatchGroup()
                var allReviews: [(beerId: String, rating: Double, userId: String)] = []
                
                for batch in batches {
                    group.enter()
                    self.db.collection("reviews")
                        .whereField("beerId", in: batch)
                        .getDocuments { reviewSnap, reviewError in
                            if let reviewDocs = reviewSnap?.documents {
                                for reviewDoc in reviewDocs {
                                    let data = reviewDoc.data()
                                    let beerId = data["beerId"] as? String ?? ""
                                    let rating = self.doubleFromNumber(data["rating"] ?? 0)
                                    let reviewUserId = data["userId"] as? String ?? ""
                                    
                                    if rating > 0 && !beerId.isEmpty {
                                        allReviews.append((beerId: beerId, rating: rating, userId: reviewUserId))
                                    }
                                }
                            }
                            group.leave()
                        }
                }
                
                group.notify(queue: .main) {
                    print("📊 fetchStyleComparisons: Fetched \(allReviews.count) total reviews")
                    
                    // Group reviews by style, separating user's reviews from others
                    var otherUsersStyleRatings: [String: [Double]] = [:]
                    
                    for review in allReviews {
                        guard let style = beerStyleMap[review.beerId] else { continue }
                        
                        // Only include reviews from OTHER users
                        if review.userId != self.userId {
                            otherUsersStyleRatings[style, default: []].append(review.rating)
                        }
                    }
                    
                    print("📊 fetchStyleComparisons: Other users' reviews by style:")
                    for (style, ratings) in otherUsersStyleRatings {
                        let avg = ratings.reduce(0, +) / Double(ratings.count)
                        print("   - '\(style)': \(ratings.count) reviews, avg: \(String(format: "%.2f", avg))")
                    }
                    
                    // Build comparisons
                    var comparisons: [StyleComparisonData] = []
                    
                    for (style, userRatings) in qualifyingStyles {
                        let userAvg = userRatings.reduce(0, +) / Double(userRatings.count)
                        
                        if let otherRatings = otherUsersStyleRatings[style], !otherRatings.isEmpty {
                            let othersAvg = otherRatings.reduce(0, +) / Double(otherRatings.count)
                            
                            let comparison = StyleComparisonData(
                                style: style,
                                userAvg: userAvg,
                                userCount: userRatings.count,
                                othersAvg: othersAvg,
                                othersCount: otherRatings.count
                            )
                            comparisons.append(comparison)
                            
                            print("📊 Comparison: '\(style)' - You: \(String(format: "%.2f", userAvg)) vs Others: \(String(format: "%.2f", othersAvg))")
                        } else {
                            print("📊 No other users rated '\(style)'")
                        }
                    }
                    
                    // Sort by biggest difference (most interesting)
                    self.styleComparisons = comparisons.sorted { $0.difference > $1.difference }
                    
                    print("📊 fetchStyleComparisons: Complete with \(self.styleComparisons.count) comparisons")
                }
            }
    }

    private func computeStatistics(from items: [BeerStatItem]) {
        var stats = BeerStatistics()

        guard !items.isEmpty else {
            self.statistics = stats
            return
        }

        // Overview
        stats.totalBeers = items.count
        
        let countries = Set(items.map { $0.country }).filter { !$0.isEmpty }
        stats.totalCountries = countries.count

        // Use userRating for average calculation
        let ratingsWithValue = items.filter { $0.userRating > 0 }
        if !ratingsWithValue.isEmpty {
            stats.averageRating = ratingsWithValue.map { $0.userRating }.reduce(0, +) / Double(ratingsWithValue.count)
        }

        // Favorite style
        var styleCounts: [String: Int] = [:]
        for item in items where !item.beerStyle.isEmpty {
            styleCounts[item.beerStyle, default: 0] += 1
        }
        if let topStyle = styleCounts.max(by: { $0.value < $1.value }) {
            stats.favoriteStyle = topStyle.key
            stats.favoriteStyleCount = topStyle.value
        }

        // Favorite country
        var countryCounts: [String: Int] = [:]
        for item in items where !item.country.isEmpty {
            countryCounts[item.country, default: 0] += 1
        }
        if let topCountry = countryCounts.max(by: { $0.value < $1.value }) {
            stats.favoriteCountry = topCountry.key
            stats.favoriteCountryCount = topCountry.value
        }

        // Charts data
        stats.beersByStyle = styleCounts.map { (style: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }

        stats.beersByCountry = countryCounts.map { (country: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }

        // Rating distribution - use userRating
        var ratingDist: [Int: Int] = [1: 0, 2: 0, 3: 0, 4: 0, 5: 0]
        for item in items where item.userRating > 0 {
            let roundedRating = min(5, max(1, Int(item.userRating.rounded())))
            ratingDist[roundedRating, default: 0] += 1
        }
        stats.ratingDistribution = ratingDist

        // Beers by month
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM yyyy"
        var monthCounts: [String: Int] = [:]
        for item in items {
            if let date = item.addedAt {
                let monthKey = dateFormatter.string(from: date)
                monthCounts[monthKey, default: 0] += 1
            }
        }
        stats.beersByMonth = monthCounts.map { (month: $0.key, count: $0.value) }
            .sorted { item1, item2 in
                let df = DateFormatter()
                df.dateFormat = "MMM yyyy"
                guard let d1 = df.date(from: item1.month), let d2 = df.date(from: item2.month) else {
                    return false
                }
                return d1 < d2
            }

        // Records - use userRating
        stats.highestRatedBeer = ratingsWithValue.max(by: { $0.userRating < $1.userRating })
        stats.lowestRatedBeer = ratingsWithValue.min(by: { $0.userRating < $1.userRating })

        let itemsWithDates = items.filter { $0.addedAt != nil }
        stats.firstBeerAdded = itemsWithDates.min(by: { ($0.addedAt ?? Date()) < ($1.addedAt ?? Date()) })
        stats.mostRecentBeer = itemsWithDates.max(by: { ($0.addedAt ?? Date()) < ($1.addedAt ?? Date()) })

        // Country with highest average rating - use userRating
        var countryRatings: [String: [Double]] = [:]
        for item in items where item.userRating > 0 && !item.country.isEmpty {
            countryRatings[item.country, default: []].append(item.userRating)
        }
        let countryAvgs = countryRatings.mapValues { $0.reduce(0, +) / Double($0.count) }
        if let topCountryRating = countryAvgs.max(by: { $0.value < $1.value }) {
            stats.countryWithHighestAvgRating = (country: topCountryRating.key, rating: topCountryRating.value)
        }

        // Fun facts
        stats.countryPercentage = (Double(stats.totalCountries) / 195.0) * 100

        if let topMonth = monthCounts.max(by: { $0.value < $1.value }) {
            stats.mostProductiveMonth = (month: topMonth.key, count: topMonth.value)
        }

        // Highest rated style - use userRating
        var styleRatings: [String: [Double]] = [:]
        for item in items where item.userRating > 0 && !item.beerStyle.isEmpty {
            styleRatings[item.beerStyle, default: []].append(item.userRating)
        }
        let styleAvgs = styleRatings.mapValues { $0.reduce(0, +) / Double($0.count) }
        if let topStyleRating = styleAvgs.max(by: { $0.value < $1.value }) {
            stats.highestRatedStyle = (style: topStyleRating.key, rating: topStyleRating.value)
        }

        self.statistics = stats
        print("📊 Statistics computed successfully")
    }
    
    // MARK: - 7) Widget Data Sync
    
    func syncDataToWidget() {
        print("📲 syncDataToWidget called!")
        print("📲 Beer count: \(myBeerStats.count)")
        print("📲 Countries: \(Set(myBeerStats.map { $0.country }).count)")
        
        let sharedManager = SharedDataManager.shared
        
        // Beer count
        let beerCount = myBeerStats.count
        
        // Country count
        let countries = Set(myBeerStats.map { $0.country }).filter { !$0.isEmpty }
        let countryCount = countries.count
        
        // Style count
        let styleCount = Set(myBeerStats.map { $0.beerStyle }).filter { !$0.isEmpty }.count
        
        // Current streak
        let currentStreak = calculateCurrentStreak()
        
        // Recent beers (last 10 for widget calculations)
        let sortedBeers = myBeerStats
            .sorted { ($0.addedAt ?? Date.distantPast) > ($1.addedAt ?? Date.distantPast) }
        
        let recentBeers = sortedBeers
            .prefix(10)
            .map { beer in
                // 🖼️ DEBUG: Log imageURL for each beer being synced
                print("🖼️ BeerService.syncDataToWidget: Beer '\(beer.beerName)' imageURL = \(beer.imageURL ?? "nil")")
                
                return SharedBeer(
                    id: beer.odooBeerId,
                    name: beer.beerName,
                    brewery: beer.brewery,
                    style: beer.beerStyle,
                    country: beer.country,
                    rating: beer.userRating,  // Use user's rating for widget
                    imageURL: beer.imageURL,
                    addedAt: beer.addedAt ?? Date()
                )
            }
        
        // 🖼️ DEBUG: Summary of beers with images
        let beersWithImages = recentBeers.filter { $0.imageURL != nil && !$0.imageURL!.isEmpty }
        print("🖼️ BeerService: \(beersWithImages.count)/\(recentBeers.count) recent beers have imageURLs")
        
        // ALL beers for top countries/styles calculation
        let allBeersForWidget = myBeerStats.map { beer in
            SharedBeer(
                id: beer.odooBeerId,
                name: beer.beerName,
                brewery: beer.brewery,
                style: beer.beerStyle,
                country: beer.country,
                rating: beer.userRating,  // Use user's rating
                imageURL: beer.imageURL,
                addedAt: beer.addedAt ?? Date()
            )
        }
        
        // Weekly beers
        let weeklyBeers = calculateWeeklyBeers()
        
        // Countries explored
        let countriesExplored = Array(countries)
        
        // Save all basic stats
        sharedManager.saveAllStats(
            beerCount: beerCount,
            countryCount: countryCount,
            styleCount: styleCount,
            currentStreak: currentStreak,
            recentBeers: Array(recentBeers),
            unlockedBadges: 0,
            totalBadges: 54,
            nextBadge: nil,
            weeklyBeers: weeklyBeers,
            countriesExplored: countriesExplored
        )
        
        // Calculate and save top countries from ALL beers
        var countryBeerCounts: [String: Int] = [:]
        for beer in allBeersForWidget where !beer.country.isEmpty {
            countryBeerCounts[beer.country, default: 0] += 1
        }
        let topCountries = countryBeerCounts
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map { TopCountryData(country: $0.key, count: $0.value) }
        sharedManager.saveTopCountries(topCountries)
        
        // Calculate and save top styles from ALL beers
        var styleBeerCounts: [String: Int] = [:]
        for beer in allBeersForWidget where !beer.style.isEmpty {
            styleBeerCounts[beer.style, default: 0] += 1
        }
        let topStyles = styleBeerCounts
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map { TopStyleData(style: $0.key, count: $0.value) }
        sharedManager.saveTopStyles(topStyles)
        
        // Cache images for recent beers (for widget display)
        let recentBeerIds = recentBeers.map { $0.id }
                
                // Clean up old images first
                sharedManager.cleanupImageCache(keepingBeerIds: recentBeerIds)
                
                // Cache images for recent beers
                sharedManager.cacheImages(for: Array(recentBeers)) {
                    // Reload widgets after images are cached
                    WidgetCenter.shared.reloadAllTimelines()
                    
                    print("📲 Widget data synced successfully (with images)")
                    print("📲 Top countries: \(topCountries.map { "\($0.country): \($0.count)" })")
                    print("📲 Top styles: \(topStyles.map { "\($0.style): \($0.count)" })")
                }
            }
    
    private func calculateCurrentStreak() -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        let dates = myBeerStats.compactMap { $0.addedAt }
            .map { calendar.startOfDay(for: $0) }
        
        let uniqueDates = Set(dates).sorted(by: >)
        guard !uniqueDates.isEmpty else { return 0 }
        
        // Check if streak includes today or yesterday
        guard let mostRecent = uniqueDates.first else { return 0 }
        let daysSinceMostRecent = calendar.dateComponents([.day], from: mostRecent, to: today).day ?? 0
        
        if daysSinceMostRecent > 1 {
            return 0 // Streak broken
        }
        
        var streak = 1
        for i in 1..<uniqueDates.count {
            let daysDiff = calendar.dateComponents([.day], from: uniqueDates[i], to: uniqueDates[i-1]).day ?? 0
            if daysDiff == 1 {
                streak += 1
            } else {
                break
            }
        }
        
        return streak
    }
    
    private func calculateWeeklyBeers() -> [WeeklyBeerData] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        var weeklyData: [WeeklyBeerData] = []
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"
        
        for i in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: -6 + i, to: today) else { continue }
            
            let count = myBeerStats.filter { beer in
                guard let addedAt = beer.addedAt else { return false }
                return calendar.isDate(addedAt, inSameDayAs: date)
            }.count
            
            weeklyData.append(WeeklyBeerData(
                day: dayFormatter.string(from: date),
                count: count,
                date: date
            ))
        }
        
        return weeklyData
    }
    
    // MARK: - 8) Followers/Following
    
    /// Load all users who follow the current user
    /// Structure: users/{userId}/followers/{followerUserId}
    func loadFollowers() {
        guard !isLoadingFollowers else { return }
        isLoadingFollowers = true
        
        print("👥 Loading followers for userId = \(userId)")
        
        db.collection("users")
            .document(userId)
            .collection("followers")
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error = error {
                    print("❌ Firestore error loading followers:", error)
                    DispatchQueue.main.async {
                        self.isLoadingFollowers = false
                    }
                    return
                }
                
                let docs = snapshot?.documents ?? []
                print("👥 Found \(docs.count) followers")
                
                // Document IDs are the follower user IDs
                let followerUserIds = docs.map { $0.documentID }
                
                DispatchQueue.main.async {
                    self.followerCount = followerUserIds.count
                }
                
                guard !followerUserIds.isEmpty else {
                    DispatchQueue.main.async {
                        self.followers = []
                        self.isLoadingFollowers = false
                    }
                    return
                }
                
                self.fetchUserProfiles(userIds: followerUserIds) { profiles in
                    DispatchQueue.main.async {
                        self.followers = profiles.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
                        self.isLoadingFollowers = false
                        print("✅ Loaded \(profiles.count) follower profiles")
                    }
                }
            }
    }
    
    /// Load all users the current user follows
    /// Structure: users/{userId}/following/{followingUserId}
    func loadFollowing() {
        guard !isLoadingFollowing else { return }
        isLoadingFollowing = true
        
        print("👥 Loading following for userId = \(userId)")
        
        db.collection("users")
            .document(userId)
            .collection("following")
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error = error {
                    print("❌ Firestore error loading following:", error)
                    DispatchQueue.main.async {
                        self.isLoadingFollowing = false
                    }
                    return
                }
                
                let docs = snapshot?.documents ?? []
                print("👥 Found \(docs.count) following")
                
                // Document IDs are the user IDs being followed
                let followingUserIds = docs.map { $0.documentID }
                
                DispatchQueue.main.async {
                    self.followingCount = followingUserIds.count
                    self.followingIds = Set(followingUserIds)
                }
                
                guard !followingUserIds.isEmpty else {
                    DispatchQueue.main.async {
                        self.following = []
                        self.isLoadingFollowing = false
                    }
                    return
                }
                
                self.fetchUserProfiles(userIds: followingUserIds) { profiles in
                    DispatchQueue.main.async {
                        self.following = profiles.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
                        self.isLoadingFollowing = false
                        print("✅ Loaded \(profiles.count) following profiles")
                    }
                }
            }
    }
    
    /// Follow a user - adds to both users' subcollections
    func followUser(targetUserId: String, completion: @escaping (Bool) -> Void) {
        guard targetUserId != userId else {
            print("⚠️ Cannot follow yourself")
            completion(false)
            return
        }
        
        // Check if already following
        guard !followingIds.contains(targetUserId) else {
            print("⚠️ Already following user \(targetUserId)")
            completion(true)
            return
        }
        
        let batch = db.batch()
        
        // Add to current user's "following" subcollection
        let followingRef = db.collection("users")
            .document(userId)
            .collection("following")
            .document(targetUserId)
        
        batch.setData([
            "followedAt": FieldValue.serverTimestamp()
        ], forDocument: followingRef)
        
        // Add to target user's "followers" subcollection
        let followersRef = db.collection("users")
            .document(targetUserId)
            .collection("followers")
            .document(userId)
        
        batch.setData([
            "followedAt": FieldValue.serverTimestamp()
        ], forDocument: followersRef)
        
        batch.commit { [weak self] error in
            if let error = error {
                print("❌ Error following user:", error)
                completion(false)
            } else {
                print("✅ Now following user \(targetUserId)")
                DispatchQueue.main.async {
                    self?.followingIds.insert(targetUserId)
                    self?.followingCount += 1
                }
                // Reload following list to get the new user's profile
                self?.loadFollowing()
                completion(true)
            }
        }
    }
    
    /// Unfollow a user - removes from both users' subcollections
    func unfollowUser(targetUserId: String, completion: @escaping (Bool) -> Void) {
        let batch = db.batch()
        
        // Remove from current user's "following" subcollection
        let followingRef = db.collection("users")
            .document(userId)
            .collection("following")
            .document(targetUserId)
        
        batch.deleteDocument(followingRef)
        
        // Remove from target user's "followers" subcollection
        let followersRef = db.collection("users")
            .document(targetUserId)
            .collection("followers")
            .document(userId)
        
        batch.deleteDocument(followersRef)
        
        batch.commit { [weak self] error in
            if let error = error {
                print("❌ Error unfollowing user:", error)
                completion(false)
            } else {
                print("✅ Unfollowed user \(targetUserId)")
                DispatchQueue.main.async {
                    self?.followingIds.remove(targetUserId)
                    self?.followingCount = max(0, (self?.followingCount ?? 1) - 1)
                    self?.following.removeAll { $0.id == targetUserId }
                }
                completion(true)
            }
        }
    }
    
    /// Check if currently following a user
    func isFollowing(userId targetUserId: String) -> Bool {
        return followingIds.contains(targetUserId)
    }
    
    /// Refresh following IDs cache (useful after app launch)
    func refreshFollowingIds() {
        db.collection("users")
            .document(userId)
            .collection("following")
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error = error {
                    print("❌ Error refreshing following IDs:", error)
                    return
                }
                
                let ids = snapshot?.documents.map { $0.documentID } ?? []
                
                DispatchQueue.main.async {
                    self.followingIds = Set(ids)
                    self.followingCount = ids.count
                    print("✅ Refreshed followingIds: \(ids.count) users")
                }
            }
    }
    
    /// Load both followers and following counts (lightweight, no profiles)
    func loadFollowCounts() {
        print("👥 Loading follow counts for userId = \(userId)")
        
        // Load follower count
        db.collection("users")
            .document(userId)
            .collection("followers")
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error = error {
                    print("❌ Error loading follower count:", error)
                    return
                }
                
                let count = snapshot?.documents.count ?? 0
                DispatchQueue.main.async {
                    self.followerCount = count
                    print("✅ Follower count: \(count)")
                }
            }
        
        // Load following count and IDs
        db.collection("users")
            .document(userId)
            .collection("following")
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error = error {
                    print("❌ Error loading following count:", error)
                    return
                }
                
                let docs = snapshot?.documents ?? []
                let ids = docs.map { $0.documentID }
                
                DispatchQueue.main.async {
                    self.followingCount = ids.count
                    self.followingIds = Set(ids)
                    print("✅ Following count: \(ids.count)")
                }
            }
    }
    
    // MARK: - Helper: Fetch User Profiles
    
    private func fetchUserProfiles(userIds: [String], completion: @escaping ([UserProfile]) -> Void) {
        guard !userIds.isEmpty else {
            completion([])
            return
        }
        
        let group = DispatchGroup()
        var profiles: [UserProfile] = []
        let lock = NSLock() // Thread safety for appending
        
        for uid in userIds {
            group.enter()
            
            // Fetch user document
            db.collection("users").document(uid).getDocument { [weak self] userSnap, _ in
                guard let self else {
                    group.leave()
                    return
                }
                
                var displayName = "Unknown User"
                var avatarURL: String?
                
                if let userData = userSnap?.data() {
                    displayName = userData["displayName"] as? String
                        ?? userData["display_name"] as? String
                        ?? userData["name"] as? String
                        ?? userData["username"] as? String
                        ?? "Unknown User"
                    avatarURL = userData["avatarURL"] as? String
                        ?? userData["avatar_url"] as? String
                        ?? userData["photoURL"] as? String
                        ?? userData["profileImageURL"] as? String
                }
                
                // Fetch beer count for this user
                self.db.collection("mybeers")
                    .whereField("userId", isEqualTo: uid)
                    .getDocuments { beerSnap, _ in
                        let beerCount = beerSnap?.documents.count ?? 0
                        let countries = Set(beerSnap?.documents.compactMap { $0.data()["country"] as? String } ?? [])
                        
                        let profile = UserProfile(
                            id: uid,
                            displayName: displayName,
                            avatarURL: avatarURL,
                            beerCount: beerCount,
                            countryCount: countries.count
                        )
                        
                        lock.lock()
                        profiles.append(profile)
                        lock.unlock()
                        
                        group.leave()
                    }
            }
        }
        
        group.notify(queue: .main) {
            completion(profiles)
        }
    }

    // MARK: - Helpers

    private func stringFromNumber(_ value: Any) -> String {
        if let d = value as? Double { return String(format: "%.1f", d) }
        if let f = value as? Float  { return String(format: "%.1f", f) }
        if let i = value as? Int    { return "\(i)" }
        if let s = value as? String { return s }
        return "N/A"
    }

    /// Convert Firestore number → Double safely (supports Int/Double/String)
    private func doubleFromNumber(_ value: Any) -> Double {
        if let d = value as? Double { return d }
        if let i = value as? Int { return Double(i) }
        if let s = value as? String, let d = Double(s) { return d }
        return 0.0
    }
}
