//
//  HoppyCenterApp.swift
//  HoppyCenter
//

import SwiftUI
import FirebaseCore

@main
struct HoppyCenterApp: App {
    
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            MainMenuScreen()
        }
    }
}
