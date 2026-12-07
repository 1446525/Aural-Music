import SwiftUI

struct SearchView: View {
    let store: MusicStore
    @State private var query = ""

    private var results: [Track] {
        store.search(query)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Find it fast.")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .tracking(-0.6)
                        .foregroundStyle(.white)
                    Text("Search your own collection.")
                        .font(.system(size: 15))
                        .foregroundStyle(AuralPalette.muted)
                }

                if store.isConnected {
                    searchField
                    resultsContent
                } else {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Connect once, then search every track in your library.")
                            .font(.system(size: 15))
                            .foregroundStyle(AuralPalette.muted)
                            .lineSpacing(4)
                        ConnectLibraryButton(store: store)
                    }
                    .padding(20)
                    .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 22)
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
                .foregroundStyle(AuralPalette.muted)
            TextField("Songs, artists", text: $query)
                .font(.system(size: 16))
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
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    @ViewBuilder
    private var resultsContent: some View {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("YOUR COLLECTION")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(AuralPalette.muted)
                if store.tracks.isEmpty {
                    EmptyCollectionCard(
                        icon: "music.note",
                        title: "No tracks yet",
                        subtitle: "Upload audio files to the music folder of the Aural-Music repo on GitHub."
                    )
                } else {
                    ForEach(store.tracks) { track in
                        TrackRow(
                            store: store,
                            track: track,
                            isFavorite: store.isFavorite(track),
                            onPlay: { store.play(track, from: store.tracks) },
                            onFavorite: { store.toggleFavorite(track) }
                        )
                    }
                }
            }
        } else if results.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "music.note.magnifyingglass")
                    .font(.system(size: 30))
                    .foregroundStyle(AuralPalette.coral)
                Text("No tracks found")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Try another artist or song title.")
                    .font(.system(size: 14))
                    .foregroundStyle(AuralPalette.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 42)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("RESULTS")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(AuralPalette.muted)
                ForEach(results) { track in
                    TrackRow(
                        store: store,
                        track: track,
                        isFavorite: store.isFavorite(track),
                        onPlay: { store.play(track, from: results) },
                        onFavorite: { store.toggleFavorite(track) }
                    )
                }
            }
        }
    }
}
