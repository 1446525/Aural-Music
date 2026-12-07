import MusicKit
import SwiftUI

struct ContentView: View {
    @State private var store = MusicStore()
    @State private var playerState = ApplicationMusicPlayer.shared.state
    @State private var isNowPlayingPresented = false

    var body: some View {
        TabView {
            Tab("Listen", systemImage: "waveform") {
                NavigationStack {
                    ListenView(store: store)
                }
            }

            Tab("Search", systemImage: "magnifyingglass", role: .search) {
                NavigationStack {
                    SearchView(store: store)
                }
            }

            Tab("Library", systemImage: "square.stack") {
                NavigationStack {
                    LibraryView(store: store)
                }
            }
        }
        .tint(AuralPalette.coral)
        .tabViewBottomAccessory {
            if let song = store.currentSong {
                MiniPlayer(
                    song: song,
                    isPlaying: playerState.playbackStatus == .playing,
                    onExpand: { isNowPlayingPresented = true },
                    onPlayPause: { Task { await store.togglePlayback() } }
                )
            }
        }
        .sheet(isPresented: $isNowPlayingPresented) {
            if let song = store.currentSong {
                NowPlayingView(
                    store: store,
                    song: song,
                    isPlaying: playerState.playbackStatus == .playing
                )
            }
        }
        .alert("Aural", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
