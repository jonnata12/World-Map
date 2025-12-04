//
//  KingsGameScreen.swift
//  HoppyCenter
//

import SwiftUI

// MARK: - Playing Card

struct PlayingCard: Identifiable, Equatable {
    let id = UUID()
    let rank: CardRank
    let suit: CardSuit
    var isDrawn: Bool = false
    
    var imageName: String {
        "\(rank.rawValue)_of_\(suit.rawValue)"
    }
    
    var color: Color {
        suit == .hearts || suit == .diamonds ? .red : .black
    }
}

// MARK: - Card Rank

enum CardRank: String, CaseIterable {
    case ace = "A"
    case two = "2"
    case three = "3"
    case four = "4"
    case five = "5"
    case six = "6"
    case seven = "7"
    case eight = "8"
    case nine = "9"
    case ten = "10"
    case jack = "J"
    case queen = "Q"
    case king = "K"
    
    var displayName: String {
        switch self {
        case .ace: return "Ace"
        case .jack: return "Jack"
        case .queen: return "Queen"
        case .king: return "King"
        default: return rawValue
        }
    }
    
    var rule: (title: String, description: String, emoji: String) {
        switch self {
        case .ace:
            return ("Waterfall", "Everyone starts drinking. You can only stop when the person before you stops.", "🌊")
        case .two:
            return ("You", "Point at someone. They drink!", "👉")
        case .three:
            return ("Me", "You drink!", "🫵")
        case .four:
            return ("Floor", "Last person to touch the floor drinks!", "⬇️")
        case .five:
            return ("Guys", "All guys drink!", "🙋‍♂️")
        case .six:
            return ("Chicks", "All girls drink!", "🙋‍♀️")
        case .seven:
            return ("Heaven", "Last person to raise their hand drinks!", "🙌")
        case .eight:
            return ("Mate", "Pick a drinking buddy. They drink when you drink for the rest of the game!", "🍻")
        case .nine:
            return ("Rhyme", "Say a word. Go around rhyming. First to fail drinks!", "📝")
        case .ten:
            return ("Categories", "Pick a category. Go around naming things in it. First to fail drinks!", "📚")
        case .jack:
            return ("Make a Rule", "Create a rule everyone must follow. Breakers drink!", "📜")
        case .queen:
            return ("Question Master", "You're the Question Master until the next Queen. Anyone who answers your questions drinks!", "👑")
        case .king:
            return ("King's Cup", "Pour some of your drink into the King's Cup. The 4th King drinks it all!", "🏆")
        }
    }
}

// MARK: - Card Suit

enum CardSuit: String, CaseIterable {
    case hearts = "hearts"
    case diamonds = "diamonds"
    case clubs = "clubs"
    case spades = "spades"
    
    var symbol: String {
        switch self {
        case .hearts: return "♥️"
        case .diamonds: return "♦️"
        case .clubs: return "♣️"
        case .spades: return "♠️"
        }
    }
    
    var color: Color {
        switch self {
        case .hearts, .diamonds: return .red
        case .clubs, .spades: return .black
        }
    }
}

// MARK: - Kings Game Screen

struct KingsGameScreen: View {
    @ObservedObject var badgeService: BadgeService
    @Environment(\.dismiss) private var dismiss
    
    @State private var deck: [PlayingCard] = []
    @State private var currentCard: PlayingCard? = nil
    @State private var kingsDrawn: Int = 0
    @State private var cardsRemaining: Int = 52
    @State private var showCard: Bool = false
    @State private var isFlipping: Bool = false
    @State private var gameOver: Bool = false
    @State private var showRules: Bool = false
    @State private var hasRecordedCompletion: Bool = false
    
    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                Spacer()
                
                if gameOver {
                    gameOverView
                } else {
                    gameContentView
                }
                
                Spacer()
            }
            
            // Rules overlay
            if showRules {
                rulesOverlay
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
            setupDeck()
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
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
            
            Text("Kings")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Spacer()
            
            Button(action: { showRules = true }) {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }
    
    // MARK: - Game Content View

    private var gameContentView: some View {
        VStack(spacing: 24) {
            // Stats bar
            HStack(spacing: 20) {
                KingsStatBox(title: "Cards Left", value: "\(cardsRemaining)", icon: "🃏")
                KingsStatBox(title: "Kings", value: "\(kingsDrawn)/4", icon: "👑")
            }
            .padding(.horizontal, 20)
            
            // King's Cup indicator
            KingsCupView(kingsDrawn: kingsDrawn)
                .frame(height: 100)
                .padding(.top, 10)
            
            // Card area
            ZStack {
                // Card back (deck)
                if cardsRemaining > 0 {
                    CardBackView()
                        .frame(width: 200, height: 300)
                        .opacity(showCard ? 0.3 : 1)
                        .onTapGesture {
                            drawCard()
                        }
                }
                
                // Drawn card
                if showCard, let card = currentCard {
                    DrawnCardView(card: card)
                        .frame(width: 200, height: 300)
                        .scaleEffect(isFlipping ? 0.8 : 1.0)
                        .opacity(isFlipping ? 0 : 1)
                        .animation(.easeOut(duration: 0.3), value: isFlipping)
                        .onTapGesture {
                            if !isFlipping {
                                hideCard()
                            }
                        }
                }
            }
            .frame(height: 320)
            
            // Instructions
            if !showCard {
                Text("Tap the deck to draw a card")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            } else if let card = currentCard {
                // Rule display
                VStack(spacing: 8) {
                    Text("\(card.rank.rule.emoji) \(card.rank.rule.title)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(Color(UIColor.systemYellow))
                    
                    Text(card.rank.rule.description)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                }
                .transition(.opacity)
            }
        }
    }
    
    // MARK: - Game Over View
    
    private var gameOverView: some View {
        VStack(spacing: 24) {
            Text("🏆")
                .font(.system(size: 100))
            
            Text("Game Over!")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(Color(UIColor.systemYellow))
            
            Text("The King's Cup has been drunk!\nAll 52 cards have been drawn.")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            
            // Games completed counter
            Text("Games Completed: \(badgeService.kingsGamesCompleted)")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.green)
                .padding(.top, 8)
            
            Button(action: resetGame) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 18, weight: .bold))
                    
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
            .padding(.top, 20)
        }
    }
    
    // MARK: - Rules Overlay
    
    private var rulesOverlay: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
                .onTapGesture {
                    showRules = false
                }
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("📜 Card Rules")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Button(action: { showRules = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.gray)
                    }
                }
                .padding(20)
                
                // Rules list
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(CardRank.allCases, id: \.self) { rank in
                            KingsRuleRow(rank: rank)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(red: 0.1, green: 0.1, blue: 0.1))
            )
            .padding(20)
        }
    }
    
    // MARK: - Game Logic
    
    private func setupDeck() {
        deck = []
        for suit in CardSuit.allCases {
            for rank in CardRank.allCases {
                deck.append(PlayingCard(rank: rank, suit: suit))
            }
        }
        deck.shuffle()
        cardsRemaining = deck.count
        kingsDrawn = 0
        currentCard = nil
        showCard = false
        gameOver = false
        hasRecordedCompletion = false
    }
    
    private func drawCard() {
        guard !isFlipping, !showCard, cardsRemaining > 0 else { return }
        
        // Find first undrawn card
        if let index = deck.firstIndex(where: { !$0.isDrawn }) {
            deck[index].isDrawn = true
            currentCard = deck[index]
            cardsRemaining -= 1
            
            // Check for king
            if deck[index].rank == .king {
                kingsDrawn += 1
            }
            
            // Flip animation
            isFlipping = true
            withAnimation(.easeInOut(duration: 0.4)) {
                showCard = true
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                isFlipping = false
            }
            
            // Check for game over (4th king or no cards)
            if kingsDrawn >= 4 || cardsRemaining <= 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    handleGameComplete()
                }
            }
        }
    }
    
    // MARK: - Handle Game Complete (Badge Tracking)
    
    private func handleGameComplete() {
        // Only record once per game
        guard !hasRecordedCompletion else {
            gameOver = true
            return
        }
        
        hasRecordedCompletion = true
        
        // Record game completion for badges
        badgeService.recordKingsComplete()
        
        // Check badges
        refreshBadges()
        
        gameOver = true
    }
    
    // MARK: - Refresh Badges
    
    private func refreshBadges() {
        badgeService.checkBadges(
            beerCount: 0,
            countryCount: 0,
            continentsExplored: [],
            styleCount: 0,
            ratedBeersCount: 0,
            fiveStarCount: 0,
            averageRating: 0,
            longestStreak: 0,
            beersByCountry: [:],
            beersByStyle: [:]
        )
    }
    
    private func hideCard() {
        withAnimation(.easeInOut(duration: 0.3)) {
            showCard = false
        }
    }
    
    private func resetGame() {
        setupDeck()
    }
}

// MARK: - Kings Stat Box

struct KingsStatBox: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 6) {
            Text(icon)
                .font(.system(size: 24))
            
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(title)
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

// MARK: - Kings Cup View

struct KingsCupView: View {
    let kingsDrawn: Int
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { index in
                ZStack {
                    Circle()
                        .fill(index < kingsDrawn ? Color(UIColor.systemYellow) : Color.white.opacity(0.1))
                        .frame(width: 50, height: 50)
                    
                    Text("👑")
                        .font(.system(size: 24))
                        .opacity(index < kingsDrawn ? 1 : 0.3)
                }
            }
        }
    }
}

// MARK: - Card Back View

struct CardBackView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(
                    LinearGradient(
                        colors: [Color.red.opacity(0.9), Color.red.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white, lineWidth: 3)
            
            // Pattern
            VStack(spacing: 8) {
                ForEach(0..<5, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { col in
                            Text("🍺")
                                .font(.system(size: 20))
                        }
                    }
                }
            }
            
            // Center emblem
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 70, height: 70)
                
                Text("🍻")
                    .font(.system(size: 40))
            }
        }
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Drawn Card View

struct DrawnCardView: View {
    let card: PlayingCard
    
    var body: some View {
        ZStack {
            // Card background
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
            
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            
            // Top left corner
            VStack {
                HStack {
                    VStack(spacing: 0) {
                        Text(card.rank.rawValue)
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(card.suit.color)
                        
                        Text(card.suit.symbol)
                            .font(.system(size: 24))
                    }
                    .padding(.leading, 12)
                    .padding(.top, 12)
                    
                    Spacer()
                }
                
                Spacer()
            }
            
            // Center suit
            Text(card.suit.symbol)
                .font(.system(size: 80))
            
            // Bottom right corner (rotated 180)
            VStack {
                Spacer()
                
                HStack {
                    Spacer()
                    
                    VStack(spacing: 0) {
                        Text(card.rank.rawValue)
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(card.suit.color)
                        
                        Text(card.suit.symbol)
                            .font(.system(size: 24))
                    }
                    .rotationEffect(.degrees(180))
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }
            }
        }
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Kings Rule Row

struct KingsRuleRow: View {
    let rank: CardRank
    
    var body: some View {
        HStack(spacing: 12) {
            // Card indicator
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white)
                    .frame(width: 40, height: 50)
                
                Text(rank.rawValue)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.black)
            }
            
            // Rule info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(rank.rule.emoji)
                        .font(.system(size: 16))
                    
                    Text(rank.rule.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(UIColor.systemYellow))
                }
                
                Text(rank.rule.description)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.08))
        )
    }
}

#Preview {
    KingsGameScreen(badgeService: BadgeService(userId: "test"))
}
