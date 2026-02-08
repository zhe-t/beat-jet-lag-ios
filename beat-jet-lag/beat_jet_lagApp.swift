//
//  beat_jet_lagApp.swift
//  beat-jet-lag
//
//  Created by Zhe on 08/02/2026.
//

import SwiftUI
@main
struct beat_jet_lagApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
    }
}
