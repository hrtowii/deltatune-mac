//
//  SettingsView.swift
//  deltatune-mac
//
//  Created by LL on 6/28/26.
//
import SwiftUI
import AppKit
enum Position: String, CaseIterable, Identifiable {
    case topRight = "Top Right"
    case topLeft = "Top Left"
    case bottomRight = "Bottom Right"
    case bottomLeft = "Bottom Left"
    var id: Self { self }
}

struct SettingsView: View {
    @AppStorage("notificationPosition") private var position: Position = .topRight
    @AppStorage("launchAtLogin") private var launchatLogin = false
    
    var body: some View {
        Form {
            Picker("Position", selection: $position) {
                ForEach(Position.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
        }
        .frame(width: 200, height: 200)
        .padding(30)
    }
}
