//
//  WorldMapScreen.swift
//  HoppyCenter
//

import SwiftUI
import Combine

struct WorldMapScreen: View {

    // MARK: - Firestore user

    /// Test user – change this when you want to debug another account
    private let testUserId = "mztdOm0GfLf5Z5GzKRz2vLlfvM83"

    // Create the StateObject inline (no custom init needed)
    @StateObject private var beerService = BeerService(
        userId: "mztdOm0GfLf5Z5GzKRz2vLlfvM83"
    )

    // MARK: - Map highlight (driven by Firestore)

    @State private var highlightedCountries: Set<String> = []
    @State private var showStatisticsSheet = false

    // MARK: - Sheet for selected country

    @State private var selectedCountryISO: String?
    @State private var showCountrySheet = false
    
    // MARK: - Portfolio sheet
    
    @State private var showPortfolioSheet = false
    
    // MARK: - Share sheet
    
    @State private var showShareSheet = false
    @State private var shareImage: UIImage?

    // MARK: - Completion header

    private let totalCountries = 195.0

    private var visitedCount: Int {
        beerService.visitedCountryISO.count
    }

    private var completionFractionText: String {
        "\(visitedCount) out of \(Int(totalCountries)) UN Countries"
    }

    private var completionPercentText: String {
        let pct = (Double(visitedCount) / totalCountries) * 100
        return String(format: "%.1f%% Completion", pct)
    }
    
    // MARK: - Share data
    
    private var topCountryData: (name: String, flag: String) {
        var countryCounts: [String: Int] = [:]
        for (_, beers) in beerService.beersByCountry {
            for beer in beers {
                countryCounts[beer.countryName, default: 0] += 1
            }
        }
        
        if let topCountry = countryCounts.max(by: { $0.value < $1.value }) {
            let iso = CountryISOMapper.isoCode(from: topCountry.key)
            return (name: topCountry.key, flag: iso.flagEmoji)
        }
        return (name: "None", flag: "🌍")
    }
    
    private var totalBeersCount: Int {
        beerService.beersByCountry.values.reduce(0) { $0 + $1.count }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 12) {

                // Header with buttons
                VStack(spacing: 4) {
                    // Top row: Back arrow, spacer, action buttons
                    HStack(alignment: .center) {
                        // Back arrow
                        Button(action: {
                            NotificationCenter.default.post(name: NSNotification.Name("DismissWorldMap"), object: nil)
                        }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                        }
                        
                        Spacer()
                        
                        // Share button
                        Button(action: {
                            showShareSheet = true
                        }) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(
                                    Circle()
                                        .fill(Color.white.opacity(0.15))
                                )
                        }
                        
                        // Statistics button
                        Button(action: {
                            showStatisticsSheet = true
                        }) {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(
                                    Circle()
                                        .fill(Color.white.opacity(0.15))
                                )
                        }
                        
                        // Add beer button
                        Button(action: {
                            showPortfolioSheet = true
                        }) {
                            Image(systemName: "plus")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(width: 44, height: 44)
                                .background(
                                    Circle()
                                        .fill(Color.systemYellow)
                                )
                        }
                    }
                    
                    // Title and stats below
                    VStack(spacing: 2) {
                        Text("My Beers")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)

                        Text(completionFractionText)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))

                        Text(completionPercentText)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.65))
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)

                // Map
                BeerWorldMapRepresentable(
                    highlightedCountries: $highlightedCountries,
                    onCountryTap: { iso in
                        handleCountryTap(iso: iso)
                    }
                )
                .ignoresSafeArea(edges: .bottom)
            }
        }
        .onAppear {
            print("🌍 WorldMapScreen appeared; current visitedCountryISO = \(beerService.visitedCountryISO)")
            highlightedCountries = beerService.visitedCountryISO
            print("🌍 Initial highlightedCountries set to: \(highlightedCountries)")
        }
        .onChange(of: beerService.visitedCountryISO) { oldValue, newSet in
            print("🌎 visitedCountryISO changed: \(oldValue) → \(newSet)")
            highlightedCountries = newSet
            print("🌎 highlightedCountries updated to: \(highlightedCountries)")
        }
        .sheet(isPresented: $showCountrySheet) {
            if let iso = selectedCountryISO {
                let countryName = CountryISOMapper.countryName(from: iso)
                BeerDisplaySheet(countryName: countryName,
                                 iso: iso,
                                 beerService: beerService)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(.black)
            }
        }
        .fullScreenCover(isPresented: $showPortfolioSheet) {
            BeerPortfolioView(beerService: beerService)
        }
        .fullScreenCover(isPresented: $showStatisticsSheet) {
            StatisticsScreen(beerService: beerService)
        }
        .fullScreenCover(isPresented: $showShareSheet) {
            MapSnapshotView(
                visitedCountries: visitedCount,
                totalBeers: totalBeersCount,
                topCountry: topCountryData.name,
                topCountryFlag: topCountryData.flag,
                highlightedCountries: highlightedCountries,
                onShare: { image in
                    shareImage = image
                },
                onDismiss: {
                    showShareSheet = false
                }
            )
            .sheet(item: Binding(
                get: { shareImage.map { ShareableImage(image: $0) } },
                set: { if $0 == nil { shareImage = nil } }
            )) { shareable in
                ShareSheet(items: [shareable.image])
            }
        }
    }
    // MARK: - Tap handling

    private func handleCountryTap(iso: String?) {
        guard let iso = iso else { return }

        print("🗺️ Handling tap for country: \(iso)")
        print("🗺️ Beers for \(iso): \(beerService.beersByCountry[iso]?.count ?? 0) entries")
        print("📋 displayBeersByCountry keys: \(beerService.displayBeersByCountry.keys)")
        print("📋 Beers already loaded for \(iso): \(beerService.displayBeersByCountry[iso]?.count ?? 0)")
        
        selectedCountryISO = iso
        
        beerService.loadDisplayBeers(for: iso)
        showCountrySheet = true
    }
}

// MARK: - Shareable Image Wrapper

struct ShareableImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

// MARK: - Sort Option Enum

enum SortOption: String, CaseIterable {
    case aToZ = "A-Z"
    case zToA = "Z-A"
    
    var displayName: String {
        switch self {
        case .aToZ: return "A-Z (Default)"
        case .zToA: return "Z-A"
        }
    }
}

// MARK: - Filter State

class FilterState: ObservableObject {
    @Published var selectedStyles: Set<String> = []
    @Published var selectedCountries: Set<String> = []
    @Published var minimumRating: Double = 0.0
    
    var hasActiveFilters: Bool {
        !selectedStyles.isEmpty || !selectedCountries.isEmpty || minimumRating > 0
    }
    
    var activeFilterCount: Int {
        var count = 0
        if !selectedStyles.isEmpty { count += 1 }
        if !selectedCountries.isEmpty { count += 1 }
        if minimumRating > 0 { count += 1 }
        return count
    }
    
    func clear() {
        selectedStyles.removeAll()
        selectedCountries.removeAll()
        minimumRating = 0.0
    }
}

// MARK: - Beer Portfolio View

struct BeerPortfolioView: View {
    @ObservedObject var beerService: BeerService
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var sortOption: SortOption = .aToZ
    @State private var showSortSheet = false
    @State private var showFilterSheet = false
    @StateObject private var filterState = FilterState()
    
    private var filteredAndSortedBeers: [BeerPortfolioItem] {
        var beers = beerService.allBeers
        
        if !searchText.isEmpty {
            beers = beers.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.country.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        if !filterState.selectedStyles.isEmpty {
            beers = beers.filter { beer in
                filterState.selectedStyles.contains(beer.beerStyle)
            }
        }
        
        if !filterState.selectedCountries.isEmpty {
            beers = beers.filter { beer in
                filterState.selectedCountries.contains(beer.country)
            }
        }
        
        if filterState.minimumRating > 0 {
            beers = beers.filter { $0.rating >= filterState.minimumRating }
        }
        
        switch sortOption {
        case .aToZ:
            beers.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .zToA:
            beers.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedDescending }
        }
        
        return beers
    }
    
    private var styleCountsData: [(style: String, count: Int)] {
        var counts: [String: Int] = [:]
        for beer in beerService.allBeers {
            let style = beer.beerStyle
            if !style.isEmpty {
                counts[style, default: 0] += 1
            }
        }
        return counts.map { (style: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }
    
    private var countryCountsData: [(country: String, count: Int)] {
        var counts: [String: Int] = [:]
        for beer in beerService.allBeers {
            let country = beer.country
            if !country.isEmpty {
                counts[country, default: 0] += 1
            }
        }
        return counts.map { (country: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }
    
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    HStack {
                        Button(action: { dismiss() }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.white)
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        
                        TextField("Search any beer here", text: $searchText)
                            .foregroundColor(.white)
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.08))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal)
                    .padding(.top, 16)
                    .padding(.bottom, 16)
                }
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.15, green: 0.25, blue: 0.15), Color.black],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                
                HStack(spacing: 12) {
                    Button(action: { showSortSheet = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.arrow.down")
                                .font(.system(size: 14, weight: .medium))
                            Text("Sort")
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color.white.opacity(0.1))
                        )
                    }
                    
                    Button(action: { showFilterSheet = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "line.3.horizontal.decrease")
                                .font(.system(size: 14, weight: .medium))
                            Text("Filter")
                                .font(.system(size: 14, weight: .medium))
                            
                            if filterState.activeFilterCount > 0 {
                                Text("\(filterState.activeFilterCount)")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.black)
                                    .frame(width: 18, height: 18)
                                    .background(
                                        Circle()
                                            .fill(Color.systemYellow)
                                    )
                            }
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(filterState.hasActiveFilters ? Color.systemYellow.opacity(0.2) : Color.white.opacity(0.1))
                        )
                    }
                    
                    Spacer()
                    
                    Text("\(filteredAndSortedBeers.count) beers")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.horizontal)
                .padding(.top, 12)
                
                if beerService.isLoadingPortfolio {
                    Spacer()
                    ProgressView()
                        .tint(.white)
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(filteredAndSortedBeers) { beer in
                                BeerPortfolioCard(
                                    beer: beer,
                                    onTap: {
                                        toggleBeer(beer)
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .onAppear {
            beerService.loadAllBeers()
        }
        .sheet(isPresented: $showSortSheet) {
            SortOptionsSheet(selectedOption: $sortOption)
                .presentationDetents([.height(200)])
                .presentationDragIndicator(.visible)
                .presentationBackground(.black)
        }
        .sheet(isPresented: $showFilterSheet) {
            FilterSheet(
                filterState: filterState,
                styleCounts: styleCountsData,
                countryCounts: countryCountsData,
                totalResults: filteredAndSortedBeers.count
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(.black)
        }
    }
    
    private func toggleBeer(_ beer: BeerPortfolioItem) {
        if beer.isInMyBeers {
            beerService.removeBeerFromMyBeers(beerId: beer.id) { _ in }
        } else {
            beerService.addBeerToMyBeers(beerId: beer.id, country: beer.country) { _ in }
        }
    }
}

// MARK: - Sort Options Sheet

struct SortOptionsSheet: View {
    @Binding var selectedOption: SortOption
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Sort by")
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
                ForEach(SortOption.allCases, id: \.self) { option in
                    Button(action: {
                        selectedOption = option
                        dismiss()
                    }) {
                        HStack {
                            Text(option.displayName)
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            if selectedOption == option {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.systemYellow)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                    }
                    
                    if option != SortOption.allCases.last {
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

// MARK: - Filter Sheet

struct FilterSheet: View {
    @ObservedObject var filterState: FilterState
    let styleCounts: [(style: String, count: Int)]
    let countryCounts: [(country: String, count: Int)]
    let totalResults: Int
    
    @Environment(\.dismiss) private var dismiss
    @State private var showAllStyles = false
    @State private var showAllCountries = false
    @State private var styleSearchText = ""
    @State private var countrySearchText = ""
    
    private var displayedStyles: [(style: String, count: Int)] {
        var styles = styleCounts
        
        if showAllStyles {
            if !styleSearchText.isEmpty {
                styles = styles.filter { $0.style.localizedCaseInsensitiveContains(styleSearchText) }
            }
            return styles
        }
        return Array(styles.prefix(6))
    }
    
    private var displayedCountries: [(country: String, count: Int)] {
        var countries = countryCounts
        
        if showAllCountries {
            if !countrySearchText.isEmpty {
                countries = countries.filter { $0.country.localizedCaseInsensitiveContains(countrySearchText) }
            }
            return countries
        }
        return Array(countries.prefix(6))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.gray.opacity(0.5))
                .frame(width: 40, height: 4)
                .padding(.top, 12)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Beer Style")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        if showAllStyles {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.gray)
                                    .font(.system(size: 14))
                                
                                TextField("Search Beer Style", text: $styleSearchText)
                                    .foregroundColor(.white)
                                    .font(.system(size: 14))
                                
                                if !styleSearchText.isEmpty {
                                    Button(action: { styleSearchText = "" }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.gray)
                                            .font(.system(size: 14))
                                    }
                                }
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.white.opacity(0.1))
                            )
                        }
                        
                        FlowLayout(spacing: 8) {
                            ForEach(displayedStyles, id: \.style) { item in
                                FilterChip(
                                    title: item.style,
                                    count: item.count,
                                    isSelected: filterState.selectedStyles.contains(item.style),
                                    onTap: {
                                        if filterState.selectedStyles.contains(item.style) {
                                            filterState.selectedStyles.remove(item.style)
                                        } else {
                                            filterState.selectedStyles.insert(item.style)
                                        }
                                    }
                                )
                            }
                        }
                        
                        if styleCounts.count > 6 {
                            Button(action: {
                                withAnimation {
                                    showAllStyles.toggle()
                                    if !showAllStyles {
                                        styleSearchText = ""
                                    }
                                }
                            }) {
                                Text(showAllStyles ? "Show less" : "Show all")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.systemYellow)
                                    .underline()
                            }
                        }
                    }
                    
                    Divider()
                        .background(Color.white.opacity(0.1))
                    
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Rating")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.systemYellow)
                                Text(filterState.minimumRating > 0 ? String(format: "%.1f+", filterState.minimumRating) : "Any")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                        }
                        
                        RatingSlider(value: $filterState.minimumRating)
                    }
                    
                    Divider()
                        .background(Color.white.opacity(0.1))
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Country")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        if showAllCountries {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.gray)
                                    .font(.system(size: 14))
                                
                                TextField("Search Country", text: $countrySearchText)
                                    .foregroundColor(.white)
                                    .font(.system(size: 14))
                                
                                if !countrySearchText.isEmpty {
                                    Button(action: { countrySearchText = "" }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.gray)
                                            .font(.system(size: 14))
                                    }
                                }
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.white.opacity(0.1))
                            )
                        }
                        
                        FlowLayout(spacing: 8) {
                            ForEach(displayedCountries, id: \.country) { item in
                                CountryFilterChip(
                                    country: item.country,
                                    count: item.count,
                                    isSelected: filterState.selectedCountries.contains(item.country),
                                    onTap: {
                                        if filterState.selectedCountries.contains(item.country) {
                                            filterState.selectedCountries.remove(item.country)
                                        } else {
                                            filterState.selectedCountries.insert(item.country)
                                        }
                                    }
                                )
                            }
                        }
                        
                        if countryCounts.count > 6 {
                            Button(action: {
                                withAnimation {
                                    showAllCountries.toggle()
                                    if !showAllCountries {
                                        countrySearchText = ""
                                    }
                                }
                            }) {
                                Text(showAllCountries ? "Show less" : "Show all")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.systemYellow)
                                    .underline()
                            }
                        }
                    }
                }
                .padding(20)
            }
            
            HStack(spacing: 16) {
                Button(action: {
                    filterState.clear()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Clear")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(.systemYellow)
                }
                .frame(maxWidth: .infinity)
                
                Button(action: { dismiss() }) {
                    Text("Show \(totalResults) beers")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 30)
                                .fill(Color.white)
                        )
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color.black)
        }
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                Text("(\(count))")
                    .font(.system(size: 12))
                    .foregroundColor(isSelected ? .black.opacity(0.7) : .white.opacity(0.6))
            }
            .foregroundColor(isSelected ? .black : .white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(isSelected ? Color.systemYellow : Color.white.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isSelected ? Color.clear : Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

// MARK: - Country Filter Chip

struct CountryFilterChip: View {
    let country: String
    let count: Int
    let isSelected: Bool
    let onTap: () -> Void
    
    private var flagEmoji: String {
        let iso = CountryISOMapper.isoCode(from: country)
        return iso.flagEmoji
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                Text(flagEmoji)
                    .font(.system(size: 14))
                Text(country)
                    .font(.system(size: 13, weight: .medium))
                Text("(\(count))")
                    .font(.system(size: 12))
                    .foregroundColor(isSelected ? .black.opacity(0.7) : .white.opacity(0.6))
            }
            .foregroundColor(isSelected ? .black : .white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(isSelected ? Color.systemYellow : Color.white.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isSelected ? Color.clear : Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

// MARK: - Rating Slider

struct RatingSlider: View {
    @Binding var value: Double
    
    let steps: [Double] = [0, 1, 2, 3, 4, 5]
    
    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 4)
                    
                    RoundedRectangle(cornerRadius: 2)
                        .fill(
                            LinearGradient(
                                colors: [Color.systemYellow.opacity(0.5), Color.systemYellow],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: CGFloat(value / 5) * geometry.size.width, height: 4)
                    
                    HStack(spacing: 0) {
                        ForEach(steps, id: \.self) { step in
                            Circle()
                                .fill(step <= value ? Color.systemYellow : Color.white.opacity(0.3))
                                .frame(width: 12, height: 12)
                            
                            if step < 5 {
                                Spacer()
                            }
                        }
                    }
                    
                    Circle()
                        .fill(Color.systemYellow)
                        .frame(width: 24, height: 24)
                        .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                        .offset(x: CGFloat(value / 5) * (geometry.size.width - 24))
                        .gesture(
                            DragGesture()
                                .onChanged { gesture in
                                    let newValue = gesture.location.x / geometry.size.width * 5
                                    value = min(max(0, newValue), 5)
                                    value = round(value * 2) / 2
                                }
                        )
                }
                .frame(height: 24)
            }
            .frame(height: 24)
            
            HStack {
                ForEach(steps, id: \.self) { step in
                    Text(step == 0 ? "Any" : "\(Int(step))")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                    
                    if step < 5 {
                        Spacer()
                    }
                }
            }
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.width ?? 0, subviews: subviews, spacing: spacing)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x,
                                      y: bounds.minY + result.positions[index].y),
                         proposal: .unspecified)
        }
    }
    
    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []
        
        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var rowHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                
                if x + size.width > maxWidth && x > 0 {
                    x = 0
                    y += rowHeight + spacing
                    rowHeight = 0
                }
                
                positions.append(CGPoint(x: x, y: y))
                rowHeight = max(rowHeight, size.height)
                x += size.width + spacing
                
                self.size.width = max(self.size.width, x)
            }
            
            self.size.height = y + rowHeight
        }
    }
}

// MARK: - Beer Portfolio Card

struct BeerPortfolioCard: View {
    let beer: BeerPortfolioItem
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: 110)
                        .overlay(
                            AsyncImage(url: URL(string: beer.imageURL ?? "")) { phase in
                                switch phase {
                                case .empty:
                                    ProgressView()
                                        .tint(.gray)
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(maxHeight: 100)
                                case .failure:
                                    Image(systemName: "mug")
                                        .font(.system(size: 30))
                                        .foregroundColor(.gray.opacity(0.5))
                                @unknown default:
                                    EmptyView()
                                }
                            }
                        )
                    
                    if beer.isInMyBeers {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.green)
                            .background(
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 18, height: 18)
                            )
                            .offset(x: -4, y: 4)
                    }
                }
                
                Text(beer.name)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(height: 36)
                    .padding(.horizontal, 4)
                    .padding(.top, 8)
                
                HStack(spacing: 2) {
                    ForEach(0..<5, id: \.self) { index in
                        Image(systemName: starType(for: index))
                            .font(.system(size: 10))
                            .foregroundColor(beer.rating > 0 ? .yellow : .gray.opacity(0.4))
                    }
                }
                .padding(.top, 4)
                .padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func starType(for index: Int) -> String {
        let rating = beer.rating
        if rating == 0 {
            return "star"
        }
        
        let fullStars = Int(rating)
        let hasHalfStar = rating - Double(fullStars) >= 0.5
        
        if index < fullStars {
            return "star.fill"
        } else if index == fullStars && hasHalfStar {
            return "star.leadinghalf.filled"
        } else {
            return "star"
        }
    }
}

// MARK: - Beer Display Sheet

struct BeerDisplaySheet: View {
    let countryName: String
    let iso: String
    @ObservedObject var beerService: BeerService
    
    private var beers: [BeerDisplay] {
        beerService.displayBeersByCountry[iso] ?? []
    }

    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(Color.secondary.opacity(0.4))
                .frame(width: 40, height: 4)
                .padding(.top, 8)

            HStack(spacing: 8) {
                Text(iso.flagEmoji)
                    .font(.system(size: 28))

                Text(countryName)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("(\(beers.count))")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }

            if beers.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "mug")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    Text("No beers saved for this country yet.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(beers) { beer in
                            BeerCard(beer: beer)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            print("📋 BeerDisplaySheet appeared for \(iso)")
            print("📋 Beers: \(beers.count)")
        }
    }
}

// MARK: - Beer Card

struct BeerCard: View {
    let beer: BeerDisplay

    var body: some View {
        HStack(spacing: 16) {
            AsyncImage(url: URL(string: beer.imageURL ?? "")) { phase in
                switch phase {
                case .empty:
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.2))
                        .overlay(ProgressView())
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                case .failure:
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.2))
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundColor(.gray)
                        )
                @unknown default:
                    EmptyView()
                }
            }
            .frame(width: 60, height: 100)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(beer.name)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(2)
                
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.system(size: 14))
                    
                    Text(String(format: "%.1f", beer.rating))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                }
                
                Text("ABV \(beer.abvText)%")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
        )
    }
}

#Preview {
    WorldMapScreen()
}

// MARK: - Flag helper

extension String {
    var flagEmoji: String {
        self
            .uppercased()
            .unicodeScalars
            .compactMap { UnicodeScalar(127397 + $0.value) }
            .map { String($0) }
            .joined()
    }
}

// MARK: - Color extension for system yellow

extension Color {
    static let systemYellow = Color(UIColor.systemYellow)
}
