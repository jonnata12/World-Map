//
//  SharedDataManager.swift
//  HoppyCenterWidgetsExtension
//

import Foundation
import WidgetKit

// MARK: - Shared Data Models

struct SharedBeer: Identifiable, Codable {
    let id: String
    let name: String
    let brewery: String
    let style: String
    let country: String
    let rating: Double
    let imageURL: String?
    let addedAt: Date
}

struct SharedBadge: Identifiable, Codable {
    let id: String
    let name: String
    let sfSymbol: String
    let categoryColor: String
    let unlockedAt: Date?
    let progress: Double
    let isUnlocked: Bool
}

struct WeeklyBeerData: Codable {
    let day: String
    let count: Int
    let date: Date
}

// MARK: - Top Items Data Models (used by widgets)

struct CountryBeerCount: Identifiable {
    let id = UUID()
    let country: String
    let count: Int
    let flag: String
}

struct StyleBeerCount: Identifiable {
    let id = UUID()
    let style: String
    let count: Int
}

// MARK: - Shared Data Manager

class SharedDataManager {
    static let shared = SharedDataManager()
    
    // App Group identifier - must match Xcode configuration
    private let appGroupIdentifier = "group.com.jhowsantos.HoppyCenter"
    private var userDefaults: UserDefaults?
    
    private init() {
        userDefaults = UserDefaults(suiteName: appGroupIdentifier)
        
        // Debug: Check if App Group is working
        if userDefaults != nil {
            print("✅ SharedDataManager: App Group initialized successfully")
        } else {
            print("❌ SharedDataManager: Failed to initialize App Group! Check identifier: \(appGroupIdentifier)")
        }
    }
    
    // MARK: - Debug Method
    
    func debugPrintAllData() {
        print("📊 SharedDataManager Debug:")
        print("   - Last Updated: \(lastUpdatedDate()?.description ?? "Never")")
        print("   - Beer Count: \(getBeerCount())")
        print("   - Country Count: \(getCountryCount())")
        print("   - Style Count: \(getStyleCount())")
        print("   - Current Streak: \(getCurrentStreak())")
        print("   - Recent Beers: \(getRecentBeers().count)")
        print("   - Top Countries: \(getTopCountries().count)")
        print("   - Top Styles: \(getTopStyles().count)")
        print("   - Countries Explored: \(getCountriesExplored().count)")
        print("   - Badges: \(getUnlockedBadgesCount())/\(getTotalBadgesCount())")
        print("   - Next Badge: \(getNextBadge()?.name ?? "None")")
    }
    
    // MARK: - Last Updated Tracking
    
    func lastUpdatedDate() -> Date? {
        return userDefaults?.object(forKey: "lastUpdated") as? Date
    }
    
    private func updateLastUpdatedDate() {
        userDefaults?.set(Date(), forKey: "lastUpdated")
    }
    
    // MARK: - Widget Refresh Methods
    
    /// Reload all widget timelines
    func refreshAllWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
        print("🔄 All widget timelines reloaded")
    }
    
    /// Reload only badge-related widgets
    func refreshBadgeWidgets() {
        WidgetCenter.shared.reloadTimelines(ofKind: "BadgeShowcaseWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "BadgeProgressWidget")
        print("🔄 Badge widget timelines reloaded")
    }
    
    /// Reload specific widget by kind
    func refreshWidget(kind: String) {
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
        print("🔄 Widget '\(kind)' timeline reloaded")
    }
    
    // MARK: - Basic Stats
    
    func getBeerCount() -> Int {
        return userDefaults?.integer(forKey: "totalBeerCount") ?? 0
    }
    
    func getCountryCount() -> Int {
        return userDefaults?.integer(forKey: "totalCountryCount") ?? 0
    }
    
    func getStyleCount() -> Int {
        return userDefaults?.integer(forKey: "totalStyleCount") ?? 0
    }
    
    func getCurrentStreak() -> Int {
        return userDefaults?.integer(forKey: "currentStreak") ?? 0
    }
    
    // MARK: - Recent Beers
    
    func getRecentBeers() -> [SharedBeer] {
        guard let data = userDefaults?.data(forKey: "recentBeers") else {
            print("🖼️ SharedDataManager.getRecentBeers: No data found")
            return []
        }
        
        guard let beers = try? JSONDecoder().decode([SharedBeer].self, from: data) else {
            print("🖼️ SharedDataManager.getRecentBeers: Failed to decode")
            return []
        }
        
        // Debug: Print imageURLs
        print("🖼️ SharedDataManager.getRecentBeers: Retrieved \(beers.count) beers")
        for beer in beers {
            print("   🖼️ Beer '\(beer.name)' imageURL: \(beer.imageURL ?? "nil")")
        }
        
        let beersWithImages = beers.filter { $0.imageURL != nil && !$0.imageURL!.isEmpty }
        print("🖼️ SharedDataManager: \(beersWithImages.count)/\(beers.count) beers have imageURLs")
        
        return beers
    }
    
    // MARK: - Top Countries
    
    func getTopCountries() -> [CountryBeerCount] {
        // Try to get from UserDefaults first
        if let data = userDefaults?.data(forKey: "topCountries"),
           let countries = try? JSONDecoder().decode([TopCountryData].self, from: data) {
            return countries.map { CountryBeerCount(country: $0.country, count: $0.count, flag: CountryISOMapper.flag(from: $0.country)) }
        }
        
        // Fallback: calculate from recent beers
        let beers = getRecentBeers()
        var countryCount: [String: Int] = [:]
        
        for beer in beers {
            countryCount[beer.country, default: 0] += 1
        }
        
        let sorted = countryCount.sorted { $0.value > $1.value }
        return sorted.prefix(3).map { CountryBeerCount(country: $0.key, count: $0.value, flag: CountryISOMapper.flag(from: $0.key)) }
    }
    
    // MARK: - Top Styles
    
    func getTopStyles() -> [StyleBeerCount] {
        // Try to get from UserDefaults first
        if let data = userDefaults?.data(forKey: "topStyles"),
           let styles = try? JSONDecoder().decode([TopStyleData].self, from: data) {
            return styles.map { StyleBeerCount(style: $0.style, count: $0.count) }
        }
        
        // Fallback: calculate from recent beers
        let beers = getRecentBeers()
        var styleCount: [String: Int] = [:]
        
        for beer in beers {
            styleCount[beer.style, default: 0] += 1
        }
        
        let sorted = styleCount.sorted { $0.value > $1.value }
        return sorted.prefix(3).map { StyleBeerCount(style: $0.key, count: $0.value) }
    }
    
    // MARK: - Weekly Data
    
    func getWeeklyBeers() -> [WeeklyBeerData] {
        guard let data = userDefaults?.data(forKey: "weeklyBeers"),
              let weekly = try? JSONDecoder().decode([WeeklyBeerData].self, from: data) else {
            // Return default empty week
            return [
                WeeklyBeerData(day: "Mon", count: 0, date: Date()),
                WeeklyBeerData(day: "Tue", count: 0, date: Date()),
                WeeklyBeerData(day: "Wed", count: 0, date: Date()),
                WeeklyBeerData(day: "Thu", count: 0, date: Date()),
                WeeklyBeerData(day: "Fri", count: 0, date: Date()),
                WeeklyBeerData(day: "Sat", count: 0, date: Date()),
                WeeklyBeerData(day: "Sun", count: 0, date: Date())
            ]
        }
        return weekly
    }
    
    // MARK: - Badges
    
    func getUnlockedBadgesCount() -> Int {
        return userDefaults?.integer(forKey: "unlockedBadgesCount") ?? 0
    }
    
    func getTotalBadgesCount() -> Int {
        let total = userDefaults?.integer(forKey: "totalBadgesCount") ?? 0
        // Return sensible default if not set (62 = your current badge count)
        return total > 0 ? total : 62
    }
    
    func getNextBadge() -> SharedBadge? {
        guard let data = userDefaults?.data(forKey: "nextBadge"),
              let badge = try? JSONDecoder().decode(SharedBadge.self, from: data) else {
            return nil
        }
        return badge
    }
    
    /// Load badge progress as a tuple (for widget providers)
    func loadBadgeProgress() -> (unlocked: Int, total: Int) {
        let unlocked = getUnlockedBadgesCount()
        let total = getTotalBadgesCount()
        return (unlocked, total)
    }
    
    /// Alias for getNextBadge (for consistency with widget providers)
    func loadNextBadge() -> SharedBadge? {
        return getNextBadge()
    }
    
    // MARK: - Countries Explored
    
    func getCountriesExplored() -> [String] {
        return userDefaults?.stringArray(forKey: "countriesExplored") ?? []
    }
    
    // MARK: - Image Caching for Widget
    
    /// Get the shared container URL for caching images
    private var imagesCacheDirectory: URL? {
        guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) else {
            print("❌ SharedDataManager: Cannot access App Group container for images")
            return nil
        }
        let imagesDir = containerURL.appendingPathComponent("WidgetImages", isDirectory: true)
        
        // Create directory if it doesn't exist
        if !FileManager.default.fileExists(atPath: imagesDir.path) {
            do {
                try FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
                print("✅ Created WidgetImages directory")
            } catch {
                print("❌ Failed to create WidgetImages directory: \(error)")
                return nil
            }
        }
        return imagesDir
    }
    
    /// Cache an image from URL for widget use (full quality)
    func cacheImage(from urlString: String, for beerId: String, completion: @escaping (Bool) -> Void) {
        guard let url = URL(string: urlString),
              let cacheDir = imagesCacheDirectory else {
            completion(false)
            return
        }
        
        // Determine file extension from URL
        let fileExtension = url.pathExtension.isEmpty ? "webp" : url.pathExtension
        let fileURL = cacheDir.appendingPathComponent("\(beerId).\(fileExtension)")
        
        // Skip if already cached
        if FileManager.default.fileExists(atPath: fileURL.path) {
            print("🖼️ Image already cached for beer: \(beerId)")
            completion(true)
            return
        }
        
        // Download image at full quality
        URLSession.shared.dataTask(with: url) { data, response, error in
            guard let data = data, error == nil else {
                print("❌ Failed to download image for \(beerId): \(error?.localizedDescription ?? "unknown")")
                completion(false)
                return
            }
            
            do {
                try data.write(to: fileURL)
                print("✅ Cached image for beer: \(beerId) (\(data.count / 1024)KB) - Full quality")
                completion(true)
            } catch {
                print("❌ Failed to save image for \(beerId): \(error)")
                completion(false)
            }
        }.resume()
    }
    
    /// Cache multiple images concurrently
    func cacheImages(for beers: [SharedBeer], completion: @escaping () -> Void) {
        let group = DispatchGroup()
        var cachedCount = 0
        
        for beer in beers {
            guard let imageURL = beer.imageURL, !imageURL.isEmpty else { continue }
            
            group.enter()
            cacheImage(from: imageURL, for: beer.id) { success in
                if success {
                    cachedCount += 1
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            print("🖼️ Finished caching images: \(cachedCount)/\(beers.count) successful")
            completion()
        }
    }
    
    /// Get cached image data for a beer
    func getCachedImageData(for beerId: String) -> Data? {
        guard let cacheDir = imagesCacheDirectory else { return nil }
        
        // Try common extensions
        let extensions = ["webp", "png", "jpg", "jpeg"]
        
        for ext in extensions {
            let fileURL = cacheDir.appendingPathComponent("\(beerId).\(ext)")
            if FileManager.default.fileExists(atPath: fileURL.path) {
                do {
                    let data = try Data(contentsOf: fileURL)
                    print("🖼️ Loaded cached image for \(beerId) (\(data.count / 1024)KB)")
                    return data
                } catch {
                    print("❌ Failed to read cached image for \(beerId): \(error)")
                }
            }
        }
        
        return nil
    }
    
    /// Get cached image path for a beer
    func getCachedImagePath(for beerId: String) -> URL? {
        guard let cacheDir = imagesCacheDirectory else { return nil }
        
        let extensions = ["webp", "png", "jpg", "jpeg"]
        
        for ext in extensions {
            let fileURL = cacheDir.appendingPathComponent("\(beerId).\(ext)")
            if FileManager.default.fileExists(atPath: fileURL.path) {
                return fileURL
            }
        }
        
        return nil
    }
    
    /// Clean up old cached images (keep only the provided beer IDs)
    func cleanupImageCache(keepingBeerIds: [String]) {
        guard let cacheDir = imagesCacheDirectory else { return }
        
        do {
            let files = try FileManager.default.contentsOfDirectory(at: cacheDir, includingPropertiesForKeys: nil)
            var removedCount = 0
            var keptCount = 0
            
            for file in files {
                let beerId = file.deletingPathExtension().lastPathComponent
                if !keepingBeerIds.contains(beerId) {
                    try FileManager.default.removeItem(at: file)
                    removedCount += 1
                } else {
                    keptCount += 1
                }
            }
            
            if removedCount > 0 {
                print("🧹 Cleaned up \(removedCount) old cached images, kept \(keptCount)")
            }
        } catch {
            print("❌ Failed to cleanup image cache: \(error)")
        }
    }
    
    /// Get total cache size in bytes
    func getImageCacheSize() -> Int {
        guard let cacheDir = imagesCacheDirectory else { return 0 }
        
        do {
            let files = try FileManager.default.contentsOfDirectory(at: cacheDir, includingPropertiesForKeys: [.fileSizeKey])
            var totalSize = 0
            
            for file in files {
                let attributes = try file.resourceValues(forKeys: [.fileSizeKey])
                totalSize += attributes.fileSize ?? 0
            }
            
            return totalSize
        } catch {
            return 0
        }
    }
    
    // MARK: - Save Methods (called from main app)
    
    func saveAllStats(
        beerCount: Int,
        countryCount: Int,
        styleCount: Int,
        currentStreak: Int,
        recentBeers: [SharedBeer],
        unlockedBadges: Int,
        totalBadges: Int,
        nextBadge: SharedBadge?,
        weeklyBeers: [WeeklyBeerData],
        countriesExplored: [String]
    ) {
        print("📲 SharedDataManager.saveAllStats called!")
        print("   - userDefaults is nil? \(userDefaults == nil)")
        print("   - beerCount: \(beerCount)")
        print("   - countryCount: \(countryCount)")
        print("   - styleCount: \(styleCount)")
        print("   - recentBeers: \(recentBeers.count)")
        print("   - badges: \(unlockedBadges)/\(totalBadges)")
        
        guard let userDefaults = userDefaults else {
            print("❌ SharedDataManager: userDefaults is nil! App Group not configured correctly.")
            return
        }
        
        userDefaults.set(beerCount, forKey: "totalBeerCount")
        userDefaults.set(countryCount, forKey: "totalCountryCount")
        userDefaults.set(styleCount, forKey: "totalStyleCount")
        userDefaults.set(currentStreak, forKey: "currentStreak")
        userDefaults.set(unlockedBadges, forKey: "unlockedBadgesCount")
        userDefaults.set(totalBadges, forKey: "totalBadgesCount")
        userDefaults.set(countriesExplored, forKey: "countriesExplored")
        
        // Update timestamp
        updateLastUpdatedDate()
        
        // Encode recent beers
        if let data = try? JSONEncoder().encode(recentBeers) {
            userDefaults.set(data, forKey: "recentBeers")
            print("   ✅ Saved recentBeers")
            
            // Debug: Verify imageURLs in saved data
            for beer in recentBeers {
                print("   🖼️ Saving beer '\(beer.name)' with imageURL: \(beer.imageURL ?? "nil")")
            }
        } else {
            print("   ❌ Failed to encode recentBeers")
        }
        
        // Encode weekly beers
        if let data = try? JSONEncoder().encode(weeklyBeers) {
            userDefaults.set(data, forKey: "weeklyBeers")
        }
        
        // Encode next badge
        if let badge = nextBadge, let data = try? JSONEncoder().encode(badge) {
            userDefaults.set(data, forKey: "nextBadge")
            print("   ✅ Saved nextBadge: \(badge.name)")
        } else {
            userDefaults.removeObject(forKey: "nextBadge")
        }
        
        // Calculate and save top countries
        saveTopCountriesFromBeers(recentBeers)
        
        // Calculate and save top styles
        saveTopStylesFromBeers(recentBeers)
        
        // Force immediate write to disk
        userDefaults.synchronize()
        
        // Verify data was saved
        let savedBeerCount = userDefaults.integer(forKey: "totalBeerCount")
        let savedBadgeCount = userDefaults.integer(forKey: "unlockedBadgesCount")
        print("   ✅ Verified saved beerCount: \(savedBeerCount), badges: \(savedBadgeCount)")
        print("📲 SharedDataManager: All stats saved successfully")
        
        // Refresh widgets after saving
        DispatchQueue.main.async {
            self.refreshAllWidgets()
        }
    }
    
    private func saveTopCountriesFromBeers(_ beers: [SharedBeer]) {
        var countryCount: [String: Int] = [:]
        for beer in beers {
            if !beer.country.isEmpty {
                countryCount[beer.country, default: 0] += 1
            }
        }
        
        let topCountries = countryCount
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map { TopCountryData(country: $0.key, count: $0.value) }
        
        if let data = try? JSONEncoder().encode(topCountries) {
            userDefaults?.set(data, forKey: "topCountries")
        }
    }
    
    private func saveTopStylesFromBeers(_ beers: [SharedBeer]) {
        var styleCount: [String: Int] = [:]
        for beer in beers {
            if !beer.style.isEmpty {
                styleCount[beer.style, default: 0] += 1
            }
        }
        
        let topStyles = styleCount
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map { TopStyleData(style: $0.key, count: $0.value) }
        
        if let data = try? JSONEncoder().encode(topStyles) {
            userDefaults?.set(data, forKey: "topStyles")
        }
    }
    
    func saveTopCountries(_ countries: [TopCountryData]) {
        print("📊 Saving top countries: \(countries.map { "\($0.country): \($0.count)" })")
        if let data = try? JSONEncoder().encode(countries) {
            userDefaults?.set(data, forKey: "topCountries")
            userDefaults?.synchronize()
            print("✅ Top countries saved successfully")
        } else {
            print("❌ Failed to encode top countries")
        }
    }
    
    func saveTopStyles(_ styles: [TopStyleData]) {
        print("📊 Saving top styles: \(styles.map { "\($0.style): \($0.count)" })")
        if let data = try? JSONEncoder().encode(styles) {
            userDefaults?.set(data, forKey: "topStyles")
            userDefaults?.synchronize()
            print("✅ Top styles saved successfully")
        } else {
            print("❌ Failed to encode top styles")
        }
    }
    
    func saveBadgeProgress(unlocked: Int, total: Int) {
        userDefaults?.set(unlocked, forKey: "unlockedBadgesCount")
        userDefaults?.set(total, forKey: "totalBadgesCount")
        updateLastUpdatedDate()
        userDefaults?.synchronize()
        print("🏆 Badge progress saved: \(unlocked)/\(total)")
    }
    
    func saveNextBadge(_ badge: SharedBadge?) {
        if let badge = badge, let data = try? JSONEncoder().encode(badge) {
            userDefaults?.set(data, forKey: "nextBadge")
            print("🏆 Next badge saved: \(badge.name)")
        } else {
            userDefaults?.removeObject(forKey: "nextBadge")
        }
        userDefaults?.synchronize()
    }
}

// MARK: - Internal Data Structures for Decoding

struct TopCountryData: Codable {
    let country: String
    let count: Int
}

struct TopStyleData: Codable {
    let style: String
    let count: Int
}

// MARK: - Color Extension

import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    /// Convert Color to hex string
    func toHex() -> String {
        #if canImport(UIKit)
        let uiColor = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        
        let r = Int(red * 255)
        let g = Int(green * 255)
        let b = Int(blue * 255)
        
        return String(format: "%02X%02X%02X", r, g, b)
        #else
        return "FF9500" // Default orange
        #endif
    }
}
