//
//  ContentView.swift
//  deltatune-mac
//
//  Created by LL on 6/27/26.
//

import SwiftUI
import MediaRemoteAdapter

struct MusicView: View {
    @EnvironmentObject var music: MusicController
    @AppStorage("notificationPosition") private var position: Position = .topRight
    @AppStorage("dismissAfterSeconds") private var dismissAfter: Double = 5.0
    
    @State private var isVisible = false
    @State private var dismissTask: Task<Void, Never>? = nil

    var body: some View {
        ZStack(alignment: alignmentForPosition(position)) {
            Color.clear
            
            if isVisible {
                notificationCard
                    .transition(.move(edge: edgeForPosition(position)).combined(with: .opacity))
                    .padding(16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .animation(.spring(duration: 1.5), value: isVisible)
        .onChange(of: music.currentTrack) { _ in
            showAndScheduleDismiss()
        }
    }
    
    var notificationCard: some View {
        VStack {
            if let font = BMFont.load("MusicTitleFont") {
                BitmapText(
                    text: "~ <music> \(music.currentTrack?.payload.title ?? "Nothing Playing") - \(music.currentTrack?.payload.artist ?? "")".replacingMusicTags(),
                    font: font,
                    scale: 2
                )
            }
        }
        .padding()
        .background(.clear)
    }
    
    func showAndScheduleDismiss() {
        dismissTask?.cancel()
        
        withAnimation {
            isVisible = true
        }
        
        dismissTask = Task {
            try? await Task.sleep(for: .seconds(dismissAfter))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation {
                    isVisible = false
                }
            }
        }
    }
    
    func edgeForPosition(_ position: Position) -> Edge {
        switch position {
        case .topRight, .bottomRight: return .trailing
        case .topLeft, .bottomLeft:   return .leading
        }
    }
    
    func alignmentForPosition(_ position: Position) -> Alignment {
        switch position {
        case .topRight:    return .topTrailing
        case .topLeft:     return .topLeading
        case .bottomRight: return .bottomTrailing
        case .bottomLeft:  return .bottomLeading
        }
    }
}
