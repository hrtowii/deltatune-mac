//
//  MusicController.swift
//  deltatune-mac
//
//  Created by LL on 6/28/26.
//
// literally stolen from https://github.com/ejbills/mediaremote-adapter
import MediaRemoteAdapter
import SwiftUI
import Combine
extension TrackInfo: Equatable {
    public static func == (lhs: TrackInfo, rhs: TrackInfo) -> Bool {
        lhs.payload.title == rhs.payload.title &&
        lhs.payload.artist == rhs.payload.artist
    }
}

class MusicController: ObservableObject {
    let mediaController = MediaController()
    @Published var currentTrack: TrackInfo? = nil
    @Published var isPlaying: Bool = false
    init() {
        print("ok starting")
        mediaController.onTrackInfoReceived = { [weak self] trackInfo in
            DispatchQueue.main.async {
                self?.currentTrack = trackInfo
            }
        }
        mediaController.onListenerTerminated = {
            print("Listener terminated")
        }
        mediaController.startListening()
    }
}
