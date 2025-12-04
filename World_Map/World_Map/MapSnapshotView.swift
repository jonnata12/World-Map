//
//  MapSnapshotView.swift
//  HoppyCenter
//

import SwiftUI

struct MapSnapshotView: View {
    let visitedCountries: Int
    let totalBeers: Int
    let topCountry: String
    let topCountryFlag: String
    let highlightedCountries: Set<String>
    let onShare: (UIImage) -> Void
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: onDismiss) {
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
                    
                    Text("Share Your Journey")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Circle()
                        .fill(Color.clear)
                        .frame(width: 36, height: 36)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                
                Spacer()
                
                // Snapshot Card
                SnapshotCardView(
                    visitedCountries: visitedCountries,
                    totalBeers: totalBeers,
                    topCountry: topCountry,
                    topCountryFlag: topCountryFlag,
                    highlightedCountries: highlightedCountries
                )
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Share Button
                Button(action: {
                    generateAndShare()
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .semibold))
                        Text("Share")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        RoundedRectangle(cornerRadius: 30)
                            .fill(Color(UIColor.systemYellow))
                    )
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }
    
    private func generateAndShare() {
        let snapshotView = SnapshotCardView(
            visitedCountries: visitedCountries,
            totalBeers: totalBeers,
            topCountry: topCountry,
            topCountryFlag: topCountryFlag,
            highlightedCountries: highlightedCountries
        )
        
        let renderer = ImageRenderer(content: snapshotView.frame(width: 350))
        renderer.scale = 3.0
        
        if let image = renderer.uiImage {
            onShare(image)
        }
    }
}

// MARK: - Snapshot Card View

struct SnapshotCardView: View {
    let visitedCountries: Int
    let totalBeers: Int
    let topCountry: String
    let topCountryFlag: String
    let highlightedCountries: Set<String>
    
    private let totalWorldCountries = 195
    
    private var completionPercentage: Double {
        (Double(visitedCountries) / Double(totalWorldCountries)) * 100
    }
    
    private var yellowColor: Color {
        Color(UIColor.systemYellow)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Top section with globe
            ZStack {
                Color.black
                
                VStack(spacing: 20) {
                    ZStack {
                        // Outer glow
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [yellowColor.opacity(0.2), Color.clear],
                                    center: .center,
                                    startRadius: 60,
                                    endRadius: 120
                                )
                            )
                            .frame(width: 240, height: 240)
                        
                        // Globe base
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(red: 0.15, green: 0.15, blue: 0.15),
                                        Color(red: 0.08, green: 0.08, blue: 0.08)
                                    ],
                                    center: .topLeading,
                                    startRadius: 0,
                                    endRadius: 200
                                )
                            )
                            .frame(width: 160, height: 160)
                            .overlay(
                                Circle()
                                    .stroke(yellowColor.opacity(0.3), lineWidth: 2)
                            )
                        
                        // Globe grid
                        GlobeWithCountriesView(highlightedCountries: highlightedCountries)
                            .frame(width: 160, height: 160)
                        
                        // Shine effect
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.1), Color.clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 160, height: 160)
                            .mask(
                                Circle()
                                    .frame(width: 80, height: 80)
                                    .offset(x: -30, y: -30)
                            )
                    }
                    
                    // Main stat
                    VStack(spacing: 8) {
                        Text("\(visitedCountries)")
                            .font(.system(size: 72, weight: .bold, design: .rounded))
                            .foregroundColor(yellowColor)
                        
                        Text("Countries Explored")
                            .font(.system(size: 18, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding(.vertical, 20)
                .padding(.bottom, 10)
            }
            .frame(height: 380)
            
            // Bottom section with stats
            VStack(spacing: 20) {
                // Progress bar
                VStack(spacing: 8) {
                    HStack {
                        Text("World Progress")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.6))
                        
                        Spacer()
                        
                        Text(String(format: "%.1f%%", completionPercentage))
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(yellowColor)
                    }
                    
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.white.opacity(0.15))
                                .frame(height: 8)
                            
                            RoundedRectangle(cornerRadius: 4)
                                .fill(
                                    LinearGradient(
                                        colors: [yellowColor, .orange],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(geometry.size.width * CGFloat(completionPercentage / 100), 10), height: 8)
                        }
                    }
                    .frame(height: 8)
                }
                
                // Stats row
                HStack(spacing: 0) {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "mug.fill")
                                .font(.system(size: 16))
                                .foregroundColor(yellowColor)
                            Text("\(totalBeers)")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        Text("Beers Tried")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                    
                    Rectangle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: 1, height: 50)
                    
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            Text(topCountryFlag)
                                .font(.system(size: 16))
                            Text(topCountry)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .lineLimit(1)
                        }
                        Text("Top Country")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                }
                
                // Branding
                HStack(spacing: 8) {
                    Text("🍺")
                        .font(.system(size: 14))
                    Text("HoppyCenter")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(yellowColor)
                }
                .padding(.top, 8)
            }
            .padding(24)
            .background(Color(red: 0.06, green: 0.06, blue: 0.06))
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color(UIColor.systemYellow).opacity(0.2), lineWidth: 1)
        )
        .shadow(color: Color(UIColor.systemYellow).opacity(0.1), radius: 20, x: 0, y: 10)
    }
}

// MARK: - Globe with Countries View

struct GlobeWithCountriesView: View {
    let highlightedCountries: Set<String>
    
    var body: some View {
        ZStack {
            GlobeGridLinesView()
            ContinentShapesView(highlightedCountries: highlightedCountries)
        }
        .clipShape(Circle())
    }
}

// MARK: - Globe Grid Lines

struct GlobeGridLinesView: View {
    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                Ellipse()
                    .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                    .frame(width: 160, height: CGFloat(20 + i * 30))
            }
            
            ForEach(0..<6, id: \.self) { i in
                Ellipse()
                    .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                    .frame(width: CGFloat(20 + i * 25), height: 160)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
        }
    }
}

// MARK: - Continent Shapes (Improved)

struct ContinentShapesView: View {
    let highlightedCountries: Set<String>
    
    private var yellowColor: Color {
        Color(UIColor.systemYellow)
    }
    
    // Country groupings by continent
    private let northAmericaCountries = Set(["US", "CA", "MX", "GT", "BZ", "HN", "SV", "NI", "CR", "PA", "CU", "JM", "HT", "DO", "PR", "BS", "BB", "TT", "AG", "DM", "GD", "KN", "LC", "VC"])
    private let southAmericaCountries = Set(["BR", "AR", "CL", "CO", "PE", "VE", "EC", "BO", "PY", "UY", "GY", "SR", "GF"])
    private let europeCountries = Set(["GB", "DE", "FR", "IT", "ES", "PT", "NL", "BE", "AT", "CH", "PL", "CZ", "SE", "NO", "DK", "FI", "IE", "GR", "HU", "RO", "BG", "HR", "SK", "SI", "EE", "LV", "LT", "LU", "MT", "CY", "IS", "AL", "MK", "ME", "RS", "BA", "XK", "MD", "UA", "BY", "RU"])
    private let africaCountries = Set(["ZA", "EG", "NG", "KE", "MA", "GH", "TZ", "ET", "UG", "DZ", "SD", "AO", "MZ", "MG", "CM", "CI", "NE", "BF", "ML", "MW", "ZM", "ZW", "SN", "TD", "SO", "GN", "RW", "BJ", "TN", "SS", "TG", "SL", "LY", "CF", "ER", "MR", "NA", "GM", "BW", "GA", "LS", "GW", "GQ", "MU", "SZ", "DJ", "RE", "KM", "CV", "ST", "SC"])
    private let asiaCountries = Set(["CN", "JP", "KR", "IN", "ID", "TH", "VN", "MY", "SG", "PH", "TW", "HK", "MO", "PK", "BD", "LK", "NP", "MM", "KH", "LA", "MN", "KZ", "UZ", "TM", "KG", "TJ", "AF", "IR", "IQ", "SA", "AE", "IL", "JO", "LB", "SY", "YE", "OM", "KW", "QA", "BH", "TR", "GE", "AM", "AZ"])
    private let oceaniaCountries = Set(["AU", "NZ", "FJ", "PG", "NC", "VU", "WS", "GU", "FM", "TO", "KI", "PF", "SB", "MH", "PW", "NR", "TV", "CK", "NU", "TK", "WF", "AS"])
    
    private func isHighlighted(_ continentCountries: Set<String>) -> Bool {
        !highlightedCountries.isDisjoint(with: continentCountries)
    }
    
    private func highlightedCountInContinent(_ continentCountries: Set<String>) -> Int {
        highlightedCountries.intersection(continentCountries).count
    }
    
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 160
            
            // North America
            let naPath = Path { path in
                path.move(to: CGPoint(x: 20 * scale, y: 25 * scale))
                path.addCurve(
                    to: CGPoint(x: 65 * scale, y: 30 * scale),
                    control1: CGPoint(x: 35 * scale, y: 15 * scale),
                    control2: CGPoint(x: 55 * scale, y: 20 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 60 * scale, y: 65 * scale),
                    control1: CGPoint(x: 70 * scale, y: 45 * scale),
                    control2: CGPoint(x: 65 * scale, y: 55 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 45 * scale, y: 75 * scale),
                    control1: CGPoint(x: 55 * scale, y: 70 * scale),
                    control2: CGPoint(x: 50 * scale, y: 73 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 20 * scale, y: 25 * scale),
                    control1: CGPoint(x: 30 * scale, y: 60 * scale),
                    control2: CGPoint(x: 15 * scale, y: 40 * scale)
                )
                path.closeSubpath()
            }
            context.fill(naPath, with: .color(isHighlighted(northAmericaCountries) ? yellowColor : Color.white.opacity(0.15)))
            
            // South America
            let saPath = Path { path in
                path.move(to: CGPoint(x: 45 * scale, y: 78 * scale))
                path.addCurve(
                    to: CGPoint(x: 62 * scale, y: 90 * scale),
                    control1: CGPoint(x: 55 * scale, y: 80 * scale),
                    control2: CGPoint(x: 60 * scale, y: 85 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 55 * scale, y: 130 * scale),
                    control1: CGPoint(x: 65 * scale, y: 105 * scale),
                    control2: CGPoint(x: 60 * scale, y: 120 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 42 * scale, y: 140 * scale),
                    control1: CGPoint(x: 50 * scale, y: 135 * scale),
                    control2: CGPoint(x: 45 * scale, y: 140 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 40 * scale, y: 95 * scale),
                    control1: CGPoint(x: 38 * scale, y: 125 * scale),
                    control2: CGPoint(x: 38 * scale, y: 110 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 45 * scale, y: 78 * scale),
                    control1: CGPoint(x: 42 * scale, y: 85 * scale),
                    control2: CGPoint(x: 43 * scale, y: 80 * scale)
                )
                path.closeSubpath()
            }
            context.fill(saPath, with: .color(isHighlighted(southAmericaCountries) ? yellowColor : Color.white.opacity(0.15)))
            
            // Europe
            let euPath = Path { path in
                path.move(to: CGPoint(x: 72 * scale, y: 25 * scale))
                path.addCurve(
                    to: CGPoint(x: 100 * scale, y: 30 * scale),
                    control1: CGPoint(x: 82 * scale, y: 22 * scale),
                    control2: CGPoint(x: 92 * scale, y: 25 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 95 * scale, y: 55 * scale),
                    control1: CGPoint(x: 102 * scale, y: 40 * scale),
                    control2: CGPoint(x: 100 * scale, y: 48 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 72 * scale, y: 50 * scale),
                    control1: CGPoint(x: 88 * scale, y: 55 * scale),
                    control2: CGPoint(x: 78 * scale, y: 53 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 72 * scale, y: 25 * scale),
                    control1: CGPoint(x: 68 * scale, y: 42 * scale),
                    control2: CGPoint(x: 68 * scale, y: 32 * scale)
                )
                path.closeSubpath()
            }
            context.fill(euPath, with: .color(isHighlighted(europeCountries) ? yellowColor : Color.white.opacity(0.15)))
            
            // Africa
            let afPath = Path { path in
                path.move(to: CGPoint(x: 72 * scale, y: 55 * scale))
                path.addCurve(
                    to: CGPoint(x: 100 * scale, y: 60 * scale),
                    control1: CGPoint(x: 82 * scale, y: 55 * scale),
                    control2: CGPoint(x: 92 * scale, y: 57 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 95 * scale, y: 105 * scale),
                    control1: CGPoint(x: 105 * scale, y: 78 * scale),
                    control2: CGPoint(x: 102 * scale, y: 95 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 78 * scale, y: 115 * scale),
                    control1: CGPoint(x: 90 * scale, y: 112 * scale),
                    control2: CGPoint(x: 84 * scale, y: 115 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 68 * scale, y: 85 * scale),
                    control1: CGPoint(x: 70 * scale, y: 108 * scale),
                    control2: CGPoint(x: 66 * scale, y: 95 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 72 * scale, y: 55 * scale),
                    control1: CGPoint(x: 68 * scale, y: 72 * scale),
                    control2: CGPoint(x: 70 * scale, y: 62 * scale)
                )
                path.closeSubpath()
            }
            context.fill(afPath, with: .color(isHighlighted(africaCountries) ? yellowColor : Color.white.opacity(0.15)))
            
            // Asia
            let asPath = Path { path in
                path.move(to: CGPoint(x: 100 * scale, y: 25 * scale))
                path.addCurve(
                    to: CGPoint(x: 145 * scale, y: 35 * scale),
                    control1: CGPoint(x: 120 * scale, y: 20 * scale),
                    control2: CGPoint(x: 138 * scale, y: 25 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 140 * scale, y: 75 * scale),
                    control1: CGPoint(x: 150 * scale, y: 50 * scale),
                    control2: CGPoint(x: 148 * scale, y: 65 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 105 * scale, y: 80 * scale),
                    control1: CGPoint(x: 128 * scale, y: 80 * scale),
                    control2: CGPoint(x: 115 * scale, y: 82 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 100 * scale, y: 58 * scale),
                    control1: CGPoint(x: 100 * scale, y: 72 * scale),
                    control2: CGPoint(x: 98 * scale, y: 65 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 100 * scale, y: 25 * scale),
                    control1: CGPoint(x: 98 * scale, y: 45 * scale),
                    control2: CGPoint(x: 98 * scale, y: 35 * scale)
                )
                path.closeSubpath()
            }
            context.fill(asPath, with: .color(isHighlighted(asiaCountries) ? yellowColor : Color.white.opacity(0.15)))
            
            // Australia/Oceania
            let auPath = Path { path in
                path.move(to: CGPoint(x: 120 * scale, y: 95 * scale))
                path.addCurve(
                    to: CGPoint(x: 148 * scale, y: 100 * scale),
                    control1: CGPoint(x: 132 * scale, y: 92 * scale),
                    control2: CGPoint(x: 142 * scale, y: 95 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 145 * scale, y: 125 * scale),
                    control1: CGPoint(x: 152 * scale, y: 110 * scale),
                    control2: CGPoint(x: 150 * scale, y: 120 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 118 * scale, y: 120 * scale),
                    control1: CGPoint(x: 135 * scale, y: 128 * scale),
                    control2: CGPoint(x: 125 * scale, y: 125 * scale)
                )
                path.addCurve(
                    to: CGPoint(x: 120 * scale, y: 95 * scale),
                    control1: CGPoint(x: 112 * scale, y: 110 * scale),
                    control2: CGPoint(x: 115 * scale, y: 100 * scale)
                )
                path.closeSubpath()
            }
            context.fill(auPath, with: .color(isHighlighted(oceaniaCountries) ? yellowColor : Color.white.opacity(0.15)))
        }
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    MapSnapshotView(
        visitedCountries: 32,
        totalBeers: 73,
        topCountry: "Brazil",
        topCountryFlag: "🇧🇷",
        highlightedCountries: ["BR", "US", "DE", "JP", "AU", "GB", "FR", "IT", "MX", "CA"],
        onShare: { _ in },
        onDismiss: { }
    )
}
