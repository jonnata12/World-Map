//
//  ShotRouletteScreen.swift
//  HoppyCenter
//

import SwiftUI

// MARK: - Roulette Item

struct RouletteItem: Identifiable {
    let id = UUID()
    let title: String
    let emoji: String
    let color: Color
    let isShotPenalty: Bool
}

// MARK: - Shot Roulette Screen

struct ShotRouletteScreen: View {
    @ObservedObject var badgeService: BadgeService
    @Environment(\.dismiss) private var dismiss
    
    @State private var rotation: Double = 0
    @State private var isSpinning: Bool = false
    @State private var selectedItem: RouletteItem? = nil
    @State private var showResult: Bool = false
    @State private var consecutiveSafeSpins: Int = 0
    
    // Items ordered clockwise starting from top
    private let items: [RouletteItem] = [
        RouletteItem(title: "Safe!", emoji: "✅", color: Color.green, isShotPenalty: false),
        RouletteItem(title: "Take a Shot!", emoji: "🥃", color: Color.red, isShotPenalty: true),
        RouletteItem(title: "Safe!", emoji: "🍀", color: Color.green, isShotPenalty: false),
        RouletteItem(title: "Double Shot!", emoji: "🥃🥃", color: Color.red.opacity(0.8), isShotPenalty: true),
        RouletteItem(title: "Safe!", emoji: "⭐", color: Color.green, isShotPenalty: false),
        RouletteItem(title: "Take a Shot!", emoji: "🍺", color: Color.orange, isShotPenalty: true),
        RouletteItem(title: "Safe!", emoji: "🎉", color: Color.green, isShotPenalty: false),
        RouletteItem(title: "Waterfall!", emoji: "🌊", color: Color.blue, isShotPenalty: true),
        RouletteItem(title: "Safe!", emoji: "😎", color: Color.green, isShotPenalty: false),
        RouletteItem(title: "Take a Shot!", emoji: "🔥", color: Color.red, isShotPenalty: true),
        RouletteItem(title: "Safe!", emoji: "🏆", color: Color.green, isShotPenalty: false),
        RouletteItem(title: "Everyone Drinks!", emoji: "🍻", color: Color.purple, isShotPenalty: true),
    ]
    
    private var segmentAngle: Double {
        360.0 / Double(items.count)
    }
    
    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                Spacer()
                
                // Title
                VStack(spacing: 8) {
                    Text("🎰 Shot Roulette 🎰")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("Spin the wheel and test your luck!")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                    
                    // Safe streak indicator
                    if consecutiveSafeSpins > 0 {
                        HStack(spacing: 4) {
                            Text("🍀")
                            Text("Safe streak: \(consecutiveSafeSpins)")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.green)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.bottom, 30)
                
                // Roulette Wheel
                ZStack {
                    // Wheel
                    RouletteWheelView(items: items, rotation: rotation)
                        .frame(width: 320, height: 320)
                    
                    // Center circle
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(red: 0.2, green: 0.2, blue: 0.2), Color.black],
                                center: .center,
                                startRadius: 0,
                                endRadius: 40
                            )
                        )
                        .frame(width: 80, height: 80)
                        .overlay(
                            Circle()
                                .stroke(Color(UIColor.systemYellow), lineWidth: 3)
                        )
                        .overlay(
                            Text("🍺")
                                .font(.system(size: 36))
                        )
                    
                    // Pointer at top
                    VStack {
                        Triangle()
                            .fill(Color(UIColor.systemYellow))
                            .frame(width: 30, height: 40)
                            .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 2)
                        
                        Spacer()
                    }
                    .frame(height: 340)
                }
                .padding(.bottom, 40)
                
                // Spin Button
                Button(action: spinWheel) {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 20, weight: .bold))
                        
                        Text(isSpinning ? "Spinning..." : "SPIN!")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.black)
                    .frame(width: 200, height: 60)
                    .background(
                        RoundedRectangle(cornerRadius: 30)
                            .fill(isSpinning ? Color.gray : Color(UIColor.systemYellow))
                    )
                    .shadow(color: Color(UIColor.systemYellow).opacity(0.4), radius: 10, x: 0, y: 5)
                }
                .disabled(isSpinning)
                
                Spacer()
                
                // Instructions
                VStack(spacing: 8) {
                    Text("🟢 Green = Safe   🔴 Red = Drink!")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.bottom, 30)
            }
            
            // Result Overlay
            if showResult, let item = selectedItem {
                resultOverlay(item: item)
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
            // Load current streak from badge service
            consecutiveSafeSpins = badgeService.rouletteSafeStreak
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
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }
    
    // MARK: - Result Overlay
    
    private func resultOverlay(item: RouletteItem) -> some View {
        ZStack {
            // Dimmed background
            Color.black.opacity(0.8)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation {
                        showResult = false
                    }
                }
            
            // Result card
            VStack(spacing: 20) {
                Text(item.emoji)
                    .font(.system(size: 80))
                
                Text(item.title)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(item.isShotPenalty ? Color(UIColor.systemYellow) : .green)
                
                if item.isShotPenalty {
                    Text("Bottoms up! 🍻")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                } else {
                    VStack(spacing: 4) {
                        Text("You got lucky this time!")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.white.opacity(0.7))
                        
                        if consecutiveSafeSpins >= 2 {
                            Text("🔥 \(consecutiveSafeSpins) safe spins in a row!")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.green)
                        }
                    }
                }
                
                Button(action: {
                    withAnimation {
                        showResult = false
                    }
                }) {
                    Text("Spin Again")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.black)
                        .frame(width: 180, height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 25)
                                .fill(Color(UIColor.systemYellow))
                        )
                }
                .padding(.top, 10)
            }
            .padding(40)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color(red: 0.1, green: 0.1, blue: 0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 30)
                            .stroke(item.isShotPenalty ? Color(UIColor.systemYellow) : Color.green, lineWidth: 3)
                    )
            )
            .shadow(color: item.isShotPenalty ? Color(UIColor.systemYellow).opacity(0.3) : Color.green.opacity(0.3), radius: 20)
        }
    }
    
    // MARK: - Spin Logic
    
    private func spinWheel() {
        guard !isSpinning else { return }
        
        isSpinning = true
        showResult = false
        
        // Generate random spin amount (5-8 full rotations + random extra)
        let fullRotations = Double(Int.random(in: 5...8)) * 360
        let extraRotation = Double.random(in: 0..<360)
        let totalSpin = fullRotations + extraRotation
        
        // Calculate final rotation
        let finalRotation = rotation + totalSpin
        
        // Animate the spin
        withAnimation(.easeOut(duration: 4.0)) {
            rotation = finalRotation
        }
        
        // After spin completes, calculate which segment is at the top
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.2) {
            // Normalize the final rotation to 0-360
            let normalizedRotation = finalRotation.truncatingRemainder(dividingBy: 360)
            
            var pointerPosition = (360 - normalizedRotation).truncatingRemainder(dividingBy: 360)
            if pointerPosition < 0 {
                pointerPosition += 360
            }
            
            // Find which segment this falls into
            let selectedIndex = Int(pointerPosition / self.segmentAngle) % self.items.count
            
            self.selectedItem = self.items[selectedIndex]
            self.isSpinning = false
            
            // Track for badges
            handleSpinResult(item: self.items[selectedIndex])
            
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                self.showResult = true
            }
        }
    }
    
    // MARK: - Handle Spin Result (Badge Tracking)
    
    private func handleSpinResult(item: RouletteItem) {
        if item.isShotPenalty {
            // Reset streak
            consecutiveSafeSpins = 0
            badgeService.resetRouletteStreak()
        } else {
            // Increment streak
            consecutiveSafeSpins += 1
            badgeService.recordRouletteSafe()
        }
        
        // Check badges
        refreshBadges()
    }
    
    // MARK: - Refresh Badges
    
    private func refreshBadges() {
        // We only need to check game-related badges here
        // Pass empty/zero values for beer-related stats since we're only updating game stats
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
}

// MARK: - Roulette Wheel View

struct RouletteWheelView: View {
    let items: [RouletteItem]
    let rotation: Double
    
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let segmentAngle = 360.0 / Double(items.count)
            
            ZStack {
                // Wheel segments with emojis
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    WheelSegmentWithEmoji(
                        index: index,
                        item: item,
                        segmentAngle: segmentAngle,
                        totalItems: items.count
                    )
                }
                
                // Outer ring
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [Color(UIColor.systemYellow), Color.orange],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 8
                    )
                
                // Inner decorative ring
                Circle()
                    .stroke(Color.white.opacity(0.2), lineWidth: 2)
                    .padding(20)
            }
            .frame(width: size, height: size)
            .rotationEffect(.degrees(rotation))
        }
    }
}

// MARK: - Wheel Segment With Emoji

struct WheelSegmentWithEmoji: View {
    let index: Int
    let item: RouletteItem
    let segmentAngle: Double
    let totalItems: Int
    
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let radius = size / 2 - 4
            
            ZStack {
                // Segment
                Path { path in
                    let center = CGPoint(x: size / 2, y: size / 2)
                    let startAngle = Double(index) * segmentAngle - 90
                    let endAngle = Double(index + 1) * segmentAngle - 90
                    
                    path.move(to: center)
                    path.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(startAngle),
                        endAngle: .degrees(endAngle),
                        clockwise: false
                    )
                    path.closeSubpath()
                }
                .fill(segmentColor)
                .overlay(
                    Path { path in
                        let center = CGPoint(x: size / 2, y: size / 2)
                        let startAngle = Double(index) * segmentAngle - 90
                        let endAngle = Double(index + 1) * segmentAngle - 90
                        
                        path.move(to: center)
                        path.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(startAngle),
                            endAngle: .degrees(endAngle),
                            clockwise: false
                        )
                        path.closeSubpath()
                    }
                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                )
                
                // Emoji positioned on segment
                Text(item.emoji)
                    .font(.system(size: 24))
                    .offset(emojiOffset(size: size, radius: radius * 0.7))
            }
        }
    }
    
    private var segmentColor: Color {
        if item.isShotPenalty {
            return index % 2 == 0 ? Color.red.opacity(0.9) : Color.orange.opacity(0.9)
        } else {
            return index % 2 == 0 ? Color.green.opacity(0.9) : Color.green.opacity(0.7)
        }
    }
    
    private func emojiOffset(size: CGFloat, radius: CGFloat) -> CGSize {
        let midAngle = (Double(index) * segmentAngle + segmentAngle / 2 - 90) * .pi / 180
        let x = radius * cos(midAngle)
        let y = radius * sin(midAngle)
        return CGSize(width: x, height: y)
    }
}

// MARK: - Triangle Shape

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    ShotRouletteScreen(badgeService: BadgeService(userId: "test"))
}
