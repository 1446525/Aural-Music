import SwiftUI

struct ContentView: View {
    @State private var store = MusicStore()
    @State private var isNowPlayingPresented = false

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") {
                NavigationStack {
                    ListenView(store: store)
                }
            }

            Tab("Search", systemImage: "magnifyingglass", role: .search) {
                NavigationStack {
                    SearchView(store: store)
                }
            }

            Tab("Library", systemImage: "music.note.list") {
                NavigationStack {
                    LibraryView(store: store)
                }
            }
        }
        .tint(.white)
        .tabViewBottomAccessory {
            if let track = store.currentTrack {
                MiniPlayer(
                    store: store,
                    track: track,
                    isPlaying: store.isPlaying,
                    onExpand: { isNowPlayingPresented = true },
                    onPlayPause: { store.togglePlayback() },
                    onNext: { store.skipToNext() }
                )
            }
        }
        .sheet(isPresented: $isNowPlayingPresented) {
            if let track = store.currentTrack {
                NowPlayingView(store: store, track: track)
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
