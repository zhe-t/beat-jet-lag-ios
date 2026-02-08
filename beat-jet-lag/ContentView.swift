//
//  ContentView.swift
//  beat-jet-lag
//
//  Created by Zhe on 08/02/2026.
//

import SwiftUI
struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        GlobeHomeView()
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
