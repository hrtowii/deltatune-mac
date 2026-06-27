//
//  deltatune_macApp.swift
//  deltatune-mac
//
//  Created by LL on 6/27/26.
//

import SwiftUI
import AppKit
import SkyLightWindow
// make window transparent, floating, and span the whole screen
final class AppDelegate: NSObject, NSApplicationDelegate {
    let musicController = MusicController()
    
    var panel: NSPanel!

    func applicationDidFinishLaunching(_ notification: Notification) {

        NSApp.setActivationPolicy(.accessory) // goodby aerospace idk ab yabai or multiple monitors but skill issue

        let screen = NSScreen.main!.visibleFrame

        panel = NSPanel(
            contentRect: screen,
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false

        panel.ignoresMouseEvents = true

        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]

        panel.level = .statusBar

        panel.contentView = NSHostingView(
            rootView: MusicView().moveToSky().environmentObject(musicController)

        )

        panel.orderFrontRegardless()
    }
}

@main
struct deltatune_macApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self)
    var appDelegate

    var body: some Scene {
        MenuBarExtra("App Status", systemImage: "gearshape") {
            SettingsLink {
                Text("Open Settings")
            }
            Divider()
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
        Settings {
            SettingsView().environmentObject(appDelegate.musicController)
        }
    }
}
