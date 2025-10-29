//
//  ZipDemoApp.swift
//  ZipDemo
//
//  Created by Nihar Dudhat on 28/10/25.
//

import SwiftUI

@main
struct ZipDemoApp: App {
    
    init() {
        NavBar.configureTransparent()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

enum NavBar {
    static func configureTransparent() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = .clear
        appearance.shadowColor = .clear

        let nav = UINavigationBar.appearance()
        nav.standardAppearance = appearance
        nav.scrollEdgeAppearance = appearance
        nav.compactAppearance = appearance
    }
}
