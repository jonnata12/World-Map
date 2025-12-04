//
//  BeerWorldMapScene.swift
//  HoppyCenter
//

import SwiftUI
import MapboxMaps
import CoreLocation

/// Mapbox globe with dynamic country highlighting based on visited countries
struct BeerWorldMapRepresentable: UIViewRepresentable {

    /// Set of ISO codes for countries to highlight (e.g. ["BR", "US", "JP"])
    @Binding var highlightedCountries: Set<String>

    /// Called when the user taps a country on the map
    var onCountryTap: (String?) -> Void = { _ in }

    // MARK: - Coordinator

    final class Coordinator: NSObject {
        var parent: BeerWorldMapRepresentable
        weak var mapViewRef: MapboxMaps.MapView?

        private var cancelables = Set<AnyCancelable>()
        
        // Track which countries are currently highlighted
        private var currentlyHighlighted: Set<String> = []
        
        // Track if source has been added
        private var sourceAdded = false
        
        // Track if we're currently focused on a country (prevent camera reset)
        private var isFocusedOnCountry = false
        
        // Track if initial animation has played
        private var hasPlayedIntroAnimation = false
        
        // Track if initial load is complete (for sparkle timing)
        private var initialLoadComplete = false
        
        // Sparkle overlay view
        private var sparkleOverlay: SparkleOverlayView?
        
        // UserDefaults key for seen countries
        private let seenCountriesKey = "SeenHighlightedCountries"
        
        // Auto-rotation properties
        private var idleTimer: Timer?
        private var rotationTimer: Timer?
        private var isAutoRotating = false
        private var currentRotationLongitude: Double = 0
        private let idleTimeout: TimeInterval = 5.0
        private let rotationSpeed: Double = 0.2 // degrees per frame

        init(parent: BeerWorldMapRepresentable) {
            self.parent = parent
        }
        
        deinit {
            stopIdleTimer()
            stopAutoRotation()
        }

        func setupMapCallbacks() {
            guard let mapView = mapViewRef else { return }

            // Style loaded → add source and play intro animation
            mapView.mapboxMap.onMapLoaded
                .observeNext { [weak self] _ in
                    self?.addCountrySource()
                    self?.playIntroAnimation()
                }
                .store(in: &cancelables)

            // Add tap gesture using UITapGestureRecognizer (more compatible)
            let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapGesture(_:)))
            mapView.addGestureRecognizer(tapGesture)
            
            // Add pan gesture recognizer to detect user interaction
            let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handleUserInteraction(_:)))
            panGesture.delegate = self
            mapView.addGestureRecognizer(panGesture)
            
            // Add pinch gesture recognizer to detect zoom interaction
            let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handleUserInteraction(_:)))
            pinchGesture.delegate = self
            mapView.addGestureRecognizer(pinchGesture)
            
            // Setup sparkle overlay
            setupSparkleOverlay()
        }
        
        // MARK: - Auto-Rotation
        
        /// Start the idle timer - call this after any user interaction
        func startIdleTimer() {
            stopIdleTimer()
            stopAutoRotation()
            
            idleTimer = Timer.scheduledTimer(withTimeInterval: idleTimeout, repeats: false) { [weak self] _ in
                self?.startAutoRotation()
            }
        }
        
        /// Stop the idle timer
        private func stopIdleTimer() {
            idleTimer?.invalidate()
            idleTimer = nil
        }
        
        /// Start auto-rotating the globe
        private func startAutoRotation() {
            guard let mapView = mapViewRef, !isAutoRotating else { return }
            
            isAutoRotating = true
            isFocusedOnCountry = false // Reset focus state so rotation can happen
            
            print("🌍 Starting auto-rotation")
            
            // First, zoom out to intro level with animation
            let currentLon = mapView.mapboxMap.cameraState.center.longitude
            currentRotationLongitude = currentLon
            
            let zoomOutCamera = CameraOptions(
                center: CLLocationCoordinate2D(latitude: 10, longitude: currentLon),
                zoom: 1.4 // Intro zoom level
            )
            
            mapView.camera.ease(to: zoomOutCamera, duration: 1.0, curve: .easeInOut) { [weak self] _ in
                // Start rotation after zoom out completes
                self?.rotationTimer = Timer.scheduledTimer(withTimeInterval: 1.0/30.0, repeats: true) { [weak self] _ in
                    self?.rotateGlobe()
                }
            }
        }
        
        /// Stop auto-rotation
        private func stopAutoRotation() {
            guard isAutoRotating else { return }
            
            print("🌍 Stopping auto-rotation")
            isAutoRotating = false
            rotationTimer?.invalidate()
            rotationTimer = nil
        }
        
        /// Perform one frame of rotation
        private func rotateGlobe() {
            guard let mapView = mapViewRef, isAutoRotating else { return }
            
            // Increment longitude for rotation
            currentRotationLongitude += rotationSpeed
            
            // Wrap around at 180 degrees
            if currentRotationLongitude > 180 {
                currentRotationLongitude -= 360
            }
            
            let camera = CameraOptions(
                center: CLLocationCoordinate2D(latitude: 10, longitude: currentRotationLongitude),
                zoom: 1.4 // Always maintain intro zoom level during rotation
            )
            
            mapView.mapboxMap.setCamera(to: camera)
        }
        
        /// Handle user interaction - stop rotation and restart idle timer
        @objc private func handleUserInteraction(_ gesture: UIGestureRecognizer) {
            if gesture.state == .began || gesture.state == .changed {
                stopAutoRotation()
                stopIdleTimer()
            } else if gesture.state == .ended || gesture.state == .cancelled {
                startIdleTimer()
            }
        }
        
        // MARK: - Seen Countries Persistence
        
        private func getSeenCountries() -> Set<String> {
            let array = UserDefaults.standard.stringArray(forKey: seenCountriesKey) ?? []
            return Set(array)
        }
        
        private func markCountriesAsSeen(_ countries: Set<String>) {
            var seen = getSeenCountries()
            seen.formUnion(countries)
            UserDefaults.standard.set(Array(seen), forKey: seenCountriesKey)
        }
        
        // MARK: - Sparkle Overlay Setup
        
        private func setupSparkleOverlay() {
            guard let mapView = mapViewRef else { return }
            
            let overlay = SparkleOverlayView(frame: mapView.bounds)
            overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            overlay.isUserInteractionEnabled = false
            overlay.backgroundColor = .clear
            mapView.addSubview(overlay)
            sparkleOverlay = overlay
        }
        
        // MARK: - Intro Animation (Globe Rotation)
        
        private func playIntroAnimation() {
            guard let mapView = mapViewRef, !hasPlayedIntroAnimation else { return }
            hasPlayedIntroAnimation = true
            
            print("🌍 Playing intro globe rotation animation")
            
            // Start position: rotated away
            let startCamera = CameraOptions(
                center: CLLocationCoordinate2D(latitude: 10, longitude: -140),
                zoom: 1.2
            )
            mapView.mapboxMap.setCamera(to: startCamera)
            
            // Animate to final position with a slow elegant rotation
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                let endCamera = CameraOptions(
                    center: CLLocationCoordinate2D(latitude: 10, longitude: 0),
                    zoom: 1.4
                )
                
                mapView.camera.fly(to: endCamera, duration: 2.5) { [weak self] _ in
                    print("🌍 Intro animation complete")
                    
                    // Mark initial load complete and check for new countries
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        self?.initialLoadComplete = true
                        self?.checkForNewCountriesAndSparkle()
                        
                        // Start idle timer after intro animation
                        self?.startIdleTimer()
                    }
                }
            }
        }
        
        // MARK: - Check for New Countries After Intro
        
        private func checkForNewCountriesAndSparkle() {
            let seenCountries = getSeenCountries()
            let newCountries = currentlyHighlighted.subtracting(seenCountries)
            
            print("✨ Checking for new countries:")
            print("   Seen: \(seenCountries)")
            print("   Current: \(currentlyHighlighted)")
            print("   New: \(newCountries)")
            
            if !newCountries.isEmpty {
                // Play sparkle for each new country with staggered timing
                for (index, iso) in newCountries.enumerated() {
                    let delay = Double(index) * 0.4
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                        self.playSparkleEffect(for: iso)
                    }
                }
                
                // Mark all current countries as seen
                markCountriesAsSeen(currentlyHighlighted)
            }
        }
        
        @objc private func handleTapGesture(_ gesture: UITapGestureRecognizer) {
            guard let mapView = mapViewRef else { return }
            
            // Stop rotation and restart idle timer on tap
            stopAutoRotation()
            startIdleTimer()
            
            let point = gesture.location(in: mapView)
            let coordinate = mapView.mapboxMap.coordinate(for: point)
            print("🖱️ Gesture tap at point: \(point), coordinate: lat=\(coordinate.latitude), lon=\(coordinate.longitude)")
            handleMapTap(at: point, coordinate: coordinate)
        }

        // MARK: - Source

        private func addCountrySource() {
            guard
                let mapView = mapViewRef,
                !sourceAdded
            else {
                print("⚠️ Source already added or mapView not ready")
                return
            }

            var source = VectorSource(id: "countries-source")
            source.url = "mapbox://mapbox.country-boundaries-v1"

            do {
                try mapView.mapboxMap.addSource(source)
                sourceAdded = true
                print("✅ Country source added successfully")
                
                // If we already have countries to highlight, add them now
                if !parent.highlightedCountries.isEmpty {
                    print("🗺️ Source added, now updating with initial countries: \(parent.highlightedCountries)")
                    updateHighlightedCountries(parent.highlightedCountries)
                }
            } catch {
                print("⚠️ Error adding country source:", error)
            }
        }

        // MARK: - Layers (Dynamic)

        func updateHighlightedCountries(_ countries: Set<String>) {
            print("🗺️ updateHighlightedCountries called with: \(countries)")
            print("🗺️ sourceAdded: \(sourceAdded)")
            
            guard
                let mapView = mapViewRef,
                sourceAdded
            else {
                print("⚠️ Cannot update countries - mapView or source not ready")
                return
            }

            // Countries to add
            let toAdd = countries.subtracting(currentlyHighlighted)
            
            // Countries to remove
            let toRemove = currentlyHighlighted.subtracting(countries)

            print("🗺️ Countries to add: \(toAdd)")
            print("🗺️ Countries to remove: \(toRemove)")
            
            // If nothing changed, don't do anything (especially don't reset camera)
            if toAdd.isEmpty && toRemove.isEmpty {
                print("🗺️ No changes to highlighted countries, skipping update")
                return
            }

            // Add new layers
            for iso in toAdd {
                addLayersForCountry(iso: iso, mapboxMap: mapView.mapboxMap)
                
                // If initial load is complete, this is a real-time addition - sparkle it!
                if initialLoadComplete {
                    let seenCountries = getSeenCountries()
                    if !seenCountries.contains(iso) {
                        playSparkleEffect(for: iso)
                        markCountriesAsSeen([iso])
                    }
                }
            }

            // Remove old layers
            for iso in toRemove {
                removeLayersForCountry(iso: iso, mapboxMap: mapView.mapboxMap)
            }

            currentlyHighlighted = countries
            
            // Only update camera if we're not focused on a specific country
            if !isFocusedOnCountry {
                updateCamera(animated: true)
            }
        }
        
        // MARK: - Sparkle Effect
        
        private func playSparkleEffect(for iso: String) {
            guard let mapView = mapViewRef,
                  let bounds = CountryBounds.getBounds(for: iso) else { return }
            
            let (latMin, latMax, lonMin, lonMax) = bounds
            let centerLat = (latMin + latMax) / 2.0
            let centerLon = (lonMin + lonMax) / 2.0
            
            let coordinate = CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon)
            let screenPoint = mapView.mapboxMap.point(for: coordinate)
            
            // Only play if the point is visible on screen
            let mapBounds = mapView.bounds
            if mapBounds.contains(screenPoint) {
                print("✨ Playing sparkle effect for \(iso) at screen point: \(screenPoint)")
                sparkleOverlay?.playSparkle(at: screenPoint)
            } else {
                print("✨ Country \(iso) not visible on screen, skipping sparkle")
            }
        }

        private func addLayersForCountry(iso: String, mapboxMap: MapboxMap) {
            let fillLayerId = "\(iso)-fill-layer"
            let outlineLayerId = "\(iso)-outline-layer"

            // Check if layers already exist
            if mapboxMap.layerExists(withId: fillLayerId) {
                return
            }

            // Fill layer - NO SLOT for compatibility with dark style
            var fillLayer = FillLayer(id: fillLayerId, source: "countries-source")
            fillLayer.sourceLayer = "country_boundaries"
            fillLayer.filter = Exp(.eq) {
                Exp(.get) { "iso_3166_1" }
                iso
            }
            // Golden amber yellow to match app design
            let goldenYellow = UIColor(red: 229/255, green: 184/255, blue: 32/255, alpha: 1.0)
            fillLayer.fillColor = .constant(StyleColor(goldenYellow))
            fillLayer.fillOpacity = .constant(0.8)
            fillLayer.fillOutlineColor = .constant(StyleColor(.white))
            fillLayer.fillOpacityTransition = StyleTransition(duration: 0.35, delay: 0)

            // Outline layer - NO SLOT for compatibility with dark style
            var outlineLayer = LineLayer(id: outlineLayerId, source: "countries-source")
            outlineLayer.sourceLayer = "country_boundaries"
            outlineLayer.filter = Exp(.eq) {
                Exp(.get) { "iso_3166_1" }
                iso
            }
            outlineLayer.lineColor = .constant(StyleColor(.white))
            outlineLayer.lineWidth = .constant(1.2)
            outlineLayer.lineOpacity = .constant(0.6)
            outlineLayer.lineJoin = .constant(.round)
            outlineLayer.lineCap = .constant(.round)
            outlineLayer.lineOpacityTransition = StyleTransition(duration: 0.3, delay: 0)
            outlineLayer.lineWidthTransition = StyleTransition(duration: 0.3, delay: 0)

            do {
                try mapboxMap.addLayer(fillLayer)
                try mapboxMap.addLayer(outlineLayer)
                print("✅ Added layers for \(iso)")
            } catch {
                print("⚠️ Error adding layers for \(iso):", error)
            }
        }

        private func removeLayersForCountry(iso: String, mapboxMap: MapboxMap) {
            let fillLayerId = "\(iso)-fill-layer"
            let outlineLayerId = "\(iso)-outline-layer"

            do {
                if mapboxMap.layerExists(withId: fillLayerId) {
                    try mapboxMap.removeLayer(withId: fillLayerId)
                }
                if mapboxMap.layerExists(withId: outlineLayerId) {
                    try mapboxMap.removeLayer(withId: outlineLayerId)
                }
                print("✅ Removed layers for \(iso)")
            } catch {
                print("⚠️ Error removing layers for \(iso):", error)
            }
        }

        // MARK: - Tap Detection

        private func handleMapTap(at point: CGPoint, coordinate: CLLocationCoordinate2D) {
            let lat = coordinate.latitude
            let lon = coordinate.longitude
            
            print("👆 Tap detected at lat: \(lat), lon: \(lon)")
            print("👆 Currently highlighted countries: \(currentlyHighlighted)")
            
            // Sort countries by size (smallest first) to prioritize smaller countries
            let sortedCountries = currentlyHighlighted.sorted { iso1, iso2 in
                let area1 = getCountryArea(iso1)
                let area2 = getCountryArea(iso2)
                return area1 < area2
            }
            
            // Check each highlighted country's bounding box (smallest first)
            for iso in sortedCountries {
                let isInCountry = isCoordinateInCountry(lat: lat, lon: lon, iso: iso)
                print("👆 Checking \(iso): \(isInCountry)")
                
                if isInCountry {
                    print("✅ Tapped country: \(iso)")
                    
                    // Trigger subtle haptic feedback
                    let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                    impactFeedback.impactOccurred()
                    
                    // Mark that we're focusing on a country
                    isFocusedOnCountry = true
                    
                    // Center camera on the tapped country
                    let camera = cameraForCountry(iso: iso)
                    if let mapView = mapViewRef {
                        print("📹 Current camera - center: \(mapView.mapboxMap.cameraState.center.latitude), \(mapView.mapboxMap.cameraState.center.longitude), zoom: \(mapView.mapboxMap.cameraState.zoom)")
                        print("📹 Animating camera to \(iso) - center: \(camera.center?.latitude ?? 0), \(camera.center?.longitude ?? 0), zoom: \(camera.zoom ?? 0)")
                        
                        mapView.camera.fly(to: camera, duration: 1.0) { [weak self] _ in
                            // Notify parent after camera animation completes
                            DispatchQueue.main.async {
                                self?.parent.onCountryTap(iso)
                            }
                        }
                    }
                    return
                }
            }
            
            // Tapped outside any highlighted country - reset to global view
            print("❌ Tapped outside highlighted countries")
            resetToGlobalView()
        }
        
        /// Reset camera to global view
        func resetToGlobalView() {
            isFocusedOnCountry = false
            updateCamera(animated: true)
        }
        
        /// Get approximate area of country for sorting (smaller countries checked first)
        private func getCountryArea(_ iso: String) -> Double {
            guard let bounds = CountryBounds.getBounds(for: iso) else {
                return 10.0
            }
            let (latMin, latMax, lonMin, lonMax) = bounds
            let latSpan = latMax - latMin
            let lonSpan = lonMax - lonMin
            return latSpan * lonSpan
        }
        
        /// Check if a coordinate falls within a country's rough bounding box
        private func isCoordinateInCountry(lat: Double, lon: Double, iso: String) -> Bool {
            guard let (latMin, latMax, lonMin, lonMax) = CountryBounds.getBounds(for: iso) else {
                print("⚠️ No bounds found for \(iso) - ADD IT!")
                return false
            }
            
            let isInside = lat >= latMin && lat <= latMax && lon >= lonMin && lon <= lonMax
            
            print("🔍 Bounds check for \(iso):")
            print("   Tap: lat=\(lat), lon=\(lon)")
            print("   Bounds: lat[\(latMin) to \(latMax)], lon[\(lonMin) to \(lonMax)]")
            print("   Result: \(isInside)")
            
            return isInside
        }

        // MARK: - Camera

        private func updateCamera(animated: Bool) {
            guard let mapView = mapViewRef else { return }

            let camera = CameraOptions(
                center: CLLocationCoordinate2D(latitude: 10, longitude: 0),
                zoom: 1.4
            )

            if animated {
                mapView.camera.ease(to: camera, duration: 1.2, curve: .easeInOut)
            } else {
                mapView.mapboxMap.setCamera(to: camera)
            }
        }

        /// Returns a camera focused on a specific country - dynamically calculated from CountryBounds
        private func cameraForCountry(iso: String) -> CameraOptions {
            // Calculate center and zoom from bounds
            if let bounds = CountryBounds.getBounds(for: iso) {
                let (latMin, latMax, lonMin, lonMax) = bounds
                
                // Calculate center
                let centerLat = (latMin + latMax) / 2.0
                let centerLon = (lonMin + lonMax) / 2.0
                
                // Calculate zoom based on country size
                let latSpan = latMax - latMin
                let lonSpan = lonMax - lonMin
                let maxSpan = max(latSpan, lonSpan)
                
                // Zoom calculation: smaller span = higher zoom
                let zoom: Double
                if maxSpan < 1 {
                    zoom = 8.0      // Very small countries (Monaco, Vatican, etc.)
                } else if maxSpan < 3 {
                    zoom = 6.5      // Small countries (Belgium, Netherlands, etc.)
                } else if maxSpan < 8 {
                    zoom = 5.5      // Medium-small countries (Portugal, Austria, etc.)
                } else if maxSpan < 15 {
                    zoom = 4.5      // Medium countries (France, Germany, Japan, etc.)
                } else if maxSpan < 30 {
                    zoom = 3.5      // Large countries (Brazil, Argentina, etc.)
                } else if maxSpan < 50 {
                    zoom = 3.0      // Very large countries (USA, China, etc.)
                } else {
                    zoom = 2.5      // Huge countries (Russia, etc.)
                }
                
                print("📍 Camera for \(iso): center=(\(centerLat), \(centerLon)), span=\(maxSpan), zoom=\(zoom)")
                
                return CameraOptions(
                    center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
                    zoom: zoom
                )
            }
            
            // Default fallback
            print("⚠️ No bounds for \(iso), using default camera")
            return CameraOptions(
                center: CLLocationCoordinate2D(latitude: 10, longitude: 0),
                zoom: 3.0
            )
        }
    }

    // MARK: - UIViewRepresentable

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> MapboxMaps.MapView {
        let camera = CameraOptions(
            center: CLLocationCoordinate2D(latitude: 10, longitude: -140),
            zoom: 1.2
        )

        let initOptions = MapInitOptions(cameraOptions: camera, styleURI: .dark)
        let mapView = MapboxMaps.MapView(frame: .zero, mapInitOptions: initOptions)

        mapView.ornaments.options.scaleBar.visibility = .hidden
        mapView.ornaments.options.compass.visibility = .hidden
        mapView.ornaments.options.attributionButton.margins = .init(x: 8, y: 40)

        context.coordinator.mapViewRef = mapView
        context.coordinator.setupMapCallbacks()

        return mapView
    }

    func updateUIView(_ uiView: MapboxMaps.MapView, context: Context) {
        context.coordinator.updateHighlightedCountries(highlightedCountries)
    }
}

// MARK: - UIGestureRecognizerDelegate

extension BeerWorldMapRepresentable.Coordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Allow our gesture recognizers to work alongside Mapbox's built-in gestures
        return true
    }
}

// MARK: - Sparkle Overlay View

class SparkleOverlayView: UIView {
    
    func playSparkle(at point: CGPoint) {
        // Create multiple sparkle particles
        let particleCount = 12
        let colors: [UIColor] = [.systemYellow, .white, .orange, .yellow]
        
        for i in 0..<particleCount {
            let delay = Double(i) * 0.05
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                self.createSparkleParticle(at: point, color: colors[i % colors.count], index: i)
            }
        }
        
        // Add a central burst
        createCentralBurst(at: point)
    }
    
    private func createSparkleParticle(at point: CGPoint, color: UIColor, index: Int) {
        let size: CGFloat = CGFloat.random(in: 4...10)
        let particle = UIView(frame: CGRect(x: point.x - size/2, y: point.y - size/2, width: size, height: size))
        particle.backgroundColor = color
        particle.layer.cornerRadius = size / 2
        particle.alpha = 1.0
        
        // Add glow effect
        particle.layer.shadowColor = color.cgColor
        particle.layer.shadowOffset = .zero
        particle.layer.shadowRadius = 4
        particle.layer.shadowOpacity = 1.0
        
        addSubview(particle)
        
        // Calculate random direction
        let angle = (CGFloat(index) / 12.0) * .pi * 2 + CGFloat.random(in: -0.3...0.3)
        let distance: CGFloat = CGFloat.random(in: 40...80)
        let endX = point.x + cos(angle) * distance
        let endY = point.y + sin(angle) * distance
        
        // Animate outward with fade
        UIView.animate(withDuration: 0.8, delay: 0, options: [.curveEaseOut]) {
            particle.center = CGPoint(x: endX, y: endY)
            particle.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
            particle.alpha = 0
        } completion: { _ in
            particle.removeFromSuperview()
        }
    }
    
    private func createCentralBurst(at point: CGPoint) {
        // Create expanding ring
        let ringSize: CGFloat = 20
        let ring = UIView(frame: CGRect(x: point.x - ringSize/2, y: point.y - ringSize/2, width: ringSize, height: ringSize))
        ring.backgroundColor = .clear
        ring.layer.borderColor = UIColor.systemYellow.cgColor
        ring.layer.borderWidth = 3
        ring.layer.cornerRadius = ringSize / 2
        
        addSubview(ring)
        
        UIView.animate(withDuration: 0.6, delay: 0, options: [.curveEaseOut]) {
            ring.transform = CGAffineTransform(scaleX: 4, y: 4)
            ring.alpha = 0
            ring.layer.borderWidth = 0.5
        } completion: { _ in
            ring.removeFromSuperview()
        }
        
        // Create central flash
        let flashSize: CGFloat = 30
        let flash = UIView(frame: CGRect(x: point.x - flashSize/2, y: point.y - flashSize/2, width: flashSize, height: flashSize))
        flash.backgroundColor = .white
        flash.layer.cornerRadius = flashSize / 2
        flash.alpha = 0.9
        
        // Add strong glow
        flash.layer.shadowColor = UIColor.systemYellow.cgColor
        flash.layer.shadowOffset = .zero
        flash.layer.shadowRadius = 15
        flash.layer.shadowOpacity = 1.0
        
        addSubview(flash)
        
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseOut]) {
            flash.transform = CGAffineTransform(scaleX: 2, y: 2)
            flash.alpha = 0
        } completion: { _ in
            flash.removeFromSuperview()
        }
    }
}
