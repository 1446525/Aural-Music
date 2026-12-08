import SwiftUI

struct SearchView: View {
    let store: MusicStore
    @State private var query = ""

    private var results: [Track] {
        store.search(query)
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Search")
                    .font(.system(size: 28, weight: .bold))
                    .tracking(-0.4)
                    .foregroundStyle(.white)
                    .padding(.top, 6)

                if store.isConnected {
                    searchField
                    resultsContent
                } else {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Connect once, then search every track in your library.")
                            .font(.system(size: 14))
                            .foregroundStyle(AuralPalette.muted)
                            .lineSpacing(4)
                        ConnectLibraryButton(store: store)
                    }
                    .padding(20)
                    .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .background(AuralPalette.background.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if !store.isConnected && store.tracks.isEmpty {
                await store.connect()
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 11) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AuralPalette.muted)
            TextField("Songs, artists", text: $query)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AuralPalette.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .background(AuralPalette.surface, in: Capsule())
    }

    @ViewBuilder
    private var resultsContent: some View {
        if isSearching {
            if results.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "music.note.magnifyingglass")
                        .font(.system(size: 28))
                        .foregroundStyle(AuralPalette.muted)
                    Text("No results found")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Try a different artist or song title.")
                        .font(.system(size: 13))
                        .foregroundStyle(AuralPalette.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Songs")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    ForEach(results) { track in
                        SongRow(store: store, track: track) {
                            store.play(track, from: results)
                        }
                    }
                }
            }
        } else if store.tracks.isEmpty {
            EmptyCollectionCard(
                icon: "music.note",
                title: "No tracks yet",
                subtitle: "Upload audio files to the music folder of the Aural-Music repo on GitHub."
            )
        } else {
            VStack(alignment: .leading, spacing: 20) {
                if !store.recentTracks.isEmpty {
                    Shelf(title: "Recent searches") {
                        ForEach(store.recentTracks.prefix(6)) { track in
                            TrackCard(store: store, track: track) {
                                store.play(track, from: store.recentTracks)
                            }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Browse your library")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    ForEach(store.tracks.prefix(8)) { track in
                        SongRow(store: store, track: track) {
                            store.play(track, from: store.tracks)
                        }
                    }
                }
            }
        }
    }
}
