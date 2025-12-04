//
//  MemoryGameScreen.swift
//  HoppyCenter
//

import SwiftUI

// MARK: - Beer Memory Card Model

struct BeerMemoryCard: Identifiable, Equatable {
    let id = UUID()
    let beerId: String
    let beerName: String
    let imageURL: String?
    var isFaceUp: Bool = false
    var isMatched: Bool = false
    
    static func == (lhs: BeerMemoryCard, rhs: BeerMemoryCard) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Memory Game State

enum MemoryGameState {
    case selectTime
    case memorizing
    case playing
    case won
    case lost
}

// MARK: - Memory Time Option

enum MemoryTimeOption: Int, CaseIterable {
    case thirtySeconds = 30
    case oneMinute = 60
    
    var displayText: String {
        switch self {
        case .thirtySeconds: return "30 seconds"
        case .oneMinute: return "1 minute"
        }
    }
    
    var shortText: String {
        switch self {
        case .thirtySeconds: return "30s"
        case .oneMinute: return "1m"
        }
    }
}

// MARK: - Memory Game Screen

struct MemoryGameScreen: View {
    @ObservedObject var beerService: BeerService
    @ObservedObject var badgeService: BadgeService
    @Environment(\.dismiss) private var dismiss
    
    @State private var gameState: MemoryGameState = .selectTime
    @State private var selectedTime: MemoryTimeOption = .thirtySeconds
    @State private var cards: [BeerMemoryCard] = []
    @State private var firstSelectedIndex: Int? = nil
    @State private var secondSelectedIndex: Int? = nil
    @State private var matchedPairs: Int = 0
    @State private var timeRemaining: Int = 30
    @State private var memorizeTimeRemaining: Int = 3
    @State private var gameTimer: Timer? = nil
    @State private var memorizeTimer: Timer? = nil
    @State private var isProcessing: Bool = false
    @State private var moves: Int = 0
    @State private var gameStartTime: Date? = nil
    
    private let totalPairs = 8
    
    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                Spacer()
                
                // Content based on game state
                switch gameState {
                case .selectTime:
                    timeSelectionView
                case .memorizing:
                    memorizingView
                case .playing:
                    playingView
                case .won:
                    resultView(won: true)
                case .lost:
                    resultView(won: false)
                }
                
                Spacer()
            }
            
            // Badge Unlock Animation
            if badgeService.showUnlockAnimation, let badge = badgeService.recentlyUnlocked {
                BadgeUnlockAnimation(badge: badge) {
                    badgeService.showUnlockAnimation = false
                    badgeService.recentlyUnlocked = nil
                }
            }
        }
        .onAppear {
            if beerService.allBeers.isEmpty {
                beerService.loadAllBeers()
            }
        }
        .onDisappear {
            stopAllTimers()
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            Button(action: {
                stopAllTimers()
                dismiss()
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.15))
                    )
            }
            
            Spacer()
            
            Text("Beer Memory")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Spacer()
            
            // Timer display during game
            if gameState == .playing {
                Text(formatTime(timeRemaining))
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundColor(timeRemaining <= 10 ? .red : Color(UIColor.systemYellow))
                    .frame(width: 50)
            } else if gameState == .memorizing {
                Text("\(memorizeTimeRemaining)")
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundColor(.orange)
                    .frame(width: 50)
            } else {
                Color.clear.frame(width: 36, height: 36)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
    
    // MARK: - Time Selection View

    private var timeSelectionView: some View {
        VStack(spacing: 30) {
            // Game icon
            Text("🍺")
                .font(.system(size: 80))
            
            Text("Memory Challenge")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            // Updated message with highlighted "Take a Shot"
            VStack(spacing: 4) {
                Text("Match 8 pairs of beers before time runs out...")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                
                HStack(spacing: 4) {
                    Text("or")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                    
                    Text("Take a Shot! 🥃")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(UIColor.systemYellow))
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
            
            VStack(spacing: 12) {
                Text("Choose your time limit")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                
                HStack(spacing: 16) {
                    ForEach(MemoryTimeOption.allCases, id: \.self) { option in
                        Button(action: {
                            selectedTime = option
                        }) {
                            VStack(spacing: 6) {
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 24))
                                
                                Text(option.displayText)
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                
                                // Difficulty label
                                Text(option == .thirtySeconds ? "Hard" : "Easy")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(selectedTime == option ? .black.opacity(0.6) : (option == .thirtySeconds ? .red : .green))
                            }
                            .foregroundColor(selectedTime == option ? .black : .white)
                            .frame(width: 130, height: 100)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(selectedTime == option ? Color(UIColor.systemYellow) : Color.white.opacity(0.15))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(selectedTime == option ? Color.clear : Color.white.opacity(0.2), lineWidth: 1)
                            )
                        }
                    }
                }
            }
            .padding(.top, 20)
            
            // Start button
            Button(action: startGame) {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 18))
                    
                    Text("Start Game")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                }
                .foregroundColor(.black)
                .frame(width: 200, height: 56)
                .background(
                    RoundedRectangle(cornerRadius: 28)
                        .fill(Color(UIColor.systemYellow))
                )
            }
            .padding(.top, 30)
            
            // Instructions
            VStack(spacing: 8) {
                Text("📝 How to play")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))
                
                Text("You'll have 3 seconds to memorize the cards, then match all pairs before time runs out!")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            .padding(.top, 20)
        }
    }
    
    // MARK: - Memorizing View
    
    private var memorizingView: some View {
        VStack(spacing: 20) {
            // Countdown
            VStack(spacing: 8) {
                Text("MEMORIZE!")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.orange)
                
                Text("\(memorizeTimeRemaining)")
                    .font(.system(size: 60, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.bottom, 10)
            
            // Cards grid - all face up
            cardGridView(allowInteraction: false, showAll: true)
        }
        .padding(.horizontal, 12)
    }
    
    // MARK: - Playing View
    
    private var playingView: some View {
        VStack(spacing: 16) {
            // Stats bar
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pairs")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Text("\(matchedPairs)/\(totalPairs)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                VStack(alignment: .center, spacing: 2) {
                    Text("Time")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Text(formatTime(timeRemaining))
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundColor(timeRemaining <= 10 ? .red : Color(UIColor.systemYellow))
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Moves")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Text("\(moves)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.1))
            )
            .padding(.horizontal, 12)
            
            // Cards grid
            cardGridView(allowInteraction: true, showAll: false)
        }
        .padding(.horizontal, 12)
    }
    
    // MARK: - Card Grid View
    
    private func cardGridView(allowInteraction: Bool, showAll: Bool) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
        
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                BeerGameCardView(
                    card: card,
                    isFaceUp: showAll || card.isFaceUp || card.isMatched
                )
                .aspectRatio(0.8, contentMode: .fit)
                .onTapGesture {
                    if allowInteraction {
                        cardTapped(at: index)
                    }
                }
            }
        }
    }
    
    // MARK: - Result View
    
    private func resultView(won: Bool) -> some View {
        VStack(spacing: 24) {
            // Result emoji
            Text(won ? "🍻" : "🥃")
                .font(.system(size: 100))
            
            // Result message
            if won {
                Text("You Escaped!")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(Color(UIColor.systemYellow))
                
                Text("Great memory! You matched all pairs in time!")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            } else {
                // Time's Up with Take a Shot highlighted
                VStack(spacing: 8) {
                    Text("Time's Up!")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.red)
                    
                    Text("Take a Shot! 🥃")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(Color(UIColor.systemYellow))
                }
                
                Text("Better luck next time, beer lover!")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            // Stats
            VStack(spacing: 12) {
                HStack(spacing: 30) {
                    MemoryStatBubble(title: "Time", value: won ? formatTime(selectedTime.rawValue - timeRemaining) : formatTime(selectedTime.rawValue))
                    MemoryStatBubble(title: "Moves", value: "\(moves)")
                    MemoryStatBubble(title: "Pairs", value: "\(matchedPairs)/\(totalPairs)")
                }
            }
            .padding(.top, 10)
            
            // Buttons
            VStack(spacing: 12) {
                Button(action: {
                    resetGame()
                    startGame()
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 18))
                        
                        Text("Play Again")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.black)
                    .frame(width: 200, height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: 28)
                            .fill(Color(UIColor.systemYellow))
                    )
                }
                
                Button(action: {
                    resetGame()
                    gameState = .selectTime
                }) {
                    Text("Change Time")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            .padding(.top, 20)
        }
    }
    
    // MARK: - Game Logic
    
    private func startGame() {
        setupCards()
        timeRemaining = selectedTime.rawValue
        memorizeTimeRemaining = 3
        matchedPairs = 0
        moves = 0
        firstSelectedIndex = nil
        secondSelectedIndex = nil
        isProcessing = false
        gameStartTime = nil
        
        // Start memorizing phase
        gameState = .memorizing
        startMemorizeTimer()
    }
    
    private func setupCards() {
        // Get random beers with images
        let beersWithImages = beerService.allBeers.filter { $0.imageURL != nil && !$0.imageURL!.isEmpty }
        let shuffledBeers = beersWithImages.shuffled()
        let selectedBeers = Array(shuffledBeers.prefix(totalPairs))
        
        // Create pairs
        var newCards: [BeerMemoryCard] = []
        for beer in selectedBeers {
            let card1 = BeerMemoryCard(beerId: beer.id, beerName: beer.name, imageURL: beer.imageURL)
            let card2 = BeerMemoryCard(beerId: beer.id, beerName: beer.name, imageURL: beer.imageURL)
            newCards.append(card1)
            newCards.append(card2)
        }
        
        // Shuffle cards
        cards = newCards.shuffled()
    }
    
    private func startMemorizeTimer() {
        memorizeTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            if memorizeTimeRemaining > 1 {
                memorizeTimeRemaining -= 1
            } else {
                timer.invalidate()
                memorizeTimer = nil
                startPlayingPhase()
            }
        }
    }
    
    private func startPlayingPhase() {
        // Flip all cards face down
        for i in cards.indices {
            cards[i].isFaceUp = false
        }
        
        // Record game start time for badge tracking
        gameStartTime = Date()
        
        gameState = .playing
        startGameTimer()
    }
    
    private func startGameTimer() {
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                timer.invalidate()
                gameTimer = nil
                gameState = .lost
            }
        }
    }
    
    private func cardTapped(at index: Int) {
        guard !isProcessing else { return }
        guard !cards[index].isMatched else { return }
        guard !cards[index].isFaceUp else { return }
        
        // Flip the card
        cards[index].isFaceUp = true
        
        if firstSelectedIndex == nil {
            // First card selected
            firstSelectedIndex = index
        } else if secondSelectedIndex == nil {
            // Second card selected
            secondSelectedIndex = index
            moves += 1
            isProcessing = true
            
            // Check for match
            checkForMatch()
        }
    }
    
    private func checkForMatch() {
        guard let first = firstSelectedIndex, let second = secondSelectedIndex else { return }
        
        if cards[first].beerId == cards[second].beerId {
            // Match found!
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                cards[first].isMatched = true
                cards[second].isMatched = true
                matchedPairs += 1
                
                resetSelection()
                
                // Check for win
                if matchedPairs == totalPairs {
                    gameTimer?.invalidate()
                    gameTimer = nil
                    handleGameWin()
                }
            }
        } else {
            // No match - flip back
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                cards[first].isFaceUp = false
                cards[second].isFaceUp = false
                resetSelection()
            }
        }
    }
    
    // MARK: - Handle Game Win (Badge Tracking)
    
    private func handleGameWin() {
        // Calculate time taken
        let timeInSeconds: Int
        if let startTime = gameStartTime {
            timeInSeconds = Int(Date().timeIntervalSince(startTime))
        } else {
            timeInSeconds = selectedTime.rawValue - timeRemaining
        }
        
        // Record the win for badges
        badgeService.recordMemoryGameWin(timeInSeconds: timeInSeconds)
        
        // Refresh badges to check if any were unlocked
        refreshBadges()
        
        // Set game state to won
        gameState = .won
    }
    
    // MARK: - Refresh Badges
    
    private func refreshBadges() {
        let beerCount = beerService.myBeerStats.count
        let countryCount = Set(beerService.myBeerStats.map { $0.country }).filter { !$0.isEmpty }.count
        
        // Continents
        var continentsExplored: Set<String> = []
        let continentMapping: [String: String] = [
            "United States": "North America", "Canada": "North America", "Mexico": "North America",
            "Brazil": "South America", "Argentina": "South America", "Chile": "South America",
            "Germany": "Europe", "Belgium": "Europe", "Czech Republic": "Europe", "Czechia": "Europe", "United Kingdom": "Europe", "Ireland": "Europe", "Netherlands": "Europe", "France": "Europe", "Italy": "Europe", "Spain": "Europe", "Portugal": "Europe", "Poland": "Europe", "Austria": "Europe", "Denmark": "Europe", "Sweden": "Europe", "Norway": "Europe",
            "China": "Asia", "Japan": "Asia", "South Korea": "Asia", "Thailand": "Asia", "Vietnam": "Asia", "India": "Asia",
            "Australia": "Oceania", "New Zealand": "Oceania",
            "South Africa": "Africa", "Egypt": "Africa", "Nigeria": "Africa", "Kenya": "Africa", "Morocco": "Africa"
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
            beersByCountry[beer.country, default: 0] += 1
        }
        
        // Beers by style
        var beersByStyle: [String: Int] = [:]
        for beer in beerService.myBeerStats {
            if !beer.beerStyle.isEmpty {
                beersByStyle[beer.beerStyle, default: 0] += 1
            }
        }
        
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
    
    private func resetSelection() {
        firstSelectedIndex = nil
        secondSelectedIndex = nil
        isProcessing = false
    }
    
    private func resetGame() {
        stopAllTimers()
        cards = []
        matchedPairs = 0
        moves = 0
        firstSelectedIndex = nil
        secondSelectedIndex = nil
        isProcessing = false
        gameStartTime = nil
    }
    
    private func stopAllTimers() {
        gameTimer?.invalidate()
        gameTimer = nil
        memorizeTimer?.invalidate()
        memorizeTimer = nil
    }
    
    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Beer Game Card View

struct BeerGameCardView: View {
    let card: BeerMemoryCard
    let isFaceUp: Bool
    
    var body: some View {
        ZStack {
            if isFaceUp {
                // Front of card - beer image only (no name)
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.15, green: 0.2, blue: 0.12))
                
                // Just the image, bigger and centered
                if let imageURL = card.imageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .padding(8)
                        case .failure(_):
                            beerPlaceholder
                        case .empty:
                            ProgressView()
                                .tint(.white)
                        @unknown default:
                            beerPlaceholder
                        }
                    }
                } else {
                    beerPlaceholder
                }
                
                // Matched overlay
                if card.isMatched {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.green.opacity(0.3))
                    
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.green)
                }
            } else {
                // Back of card
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: [Color(UIColor.systemYellow), Color.orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("🍺")
                    .font(.system(size: 36))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isFaceUp)
    }
    
    private var beerPlaceholder: some View {
        Text("🍺")
            .font(.system(size: 44))
    }
}

// MARK: - Memory Stat Bubble

struct MemoryStatBubble: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(width: 80, height: 60)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.1))
        )
    }
}

#Preview {
    MemoryGameScreen(
        beerService: BeerService(userId: "test"),
        badgeService: BadgeService(userId: "test")
    )
}
