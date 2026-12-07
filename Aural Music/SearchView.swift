import MusicKit
import SwiftUI

struct SearchView: View {
    let store: MusicStore
    @State private var query = ""

    private let suggestions = ["Chappell Roan", "SZA", "Daft Punk", "The Weeknd"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Find your next favorite.")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .tracking(-0.6)
                        .foregroundStyle(.white)
                    Text("Search Apple Music's catalog.")
                        .font(.system(size: 15))
                        .foregroundStyle(AuralPalette.muted)
                }

                if store.isAuthorized {
                    searchField
                    resultsContent
                } else {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Connect once, then search millions of songs and artists from your Apple Music catalog.")
                            .font(.system(size: 15))
                            .foregroundStyle(AuralPalette.muted)
                            .lineSpacing(4)
                        ConnectAppleMusicButton(store: store)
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
        .task(id: query) {
            guard store.isAuthorized, query.trimmingCharacters(in: .whitespacesAndNewlines).count > 1 else {
                store.searchResults = []
                return
            }
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            await store.searchCatalog(query)
        }
    }

    private var searchField: some View {
        HStack(spacing: 11) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AuralPalette.muted)
            TextField("Songs, artists, albums", text: $query)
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
        if query.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("A few places to start")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                FlowChips(items: suggestions) { query = $0 }
            }
            .padding(.top, 4)
        } else if store.isSearching {
            ProgressView()
                .tint(AuralPalette.coral)
                .frame(maxWidth: .infinity)
                .padding(.top, 32)
        } else if store.searchResults.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "music.note.magnifyingglass")
                    .font(.system(size: 30))
                    .foregroundStyle(AuralPalette.coral)
                Text("No tracks found yet")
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
                Text("SONGS")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(AuralPalette.muted)
                ForEach(store.searchResults) { song in
                    SongRow(
                        song: song,
                        isFavorite: store.isFavorite(song),
                        onPlay: { Task { await store.play(song, from: store.searchResults) } },
                        onFavorite: { store.toggleFavorite(song) }
                    )
                }
            }
        }
    }
}

private struct FlowChips: View {
    let items: [String]
    let onSelect: (String) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 10) {
            ForEach(items, id: \.self) { item in
                Button {
                    onSelect(item)
                } label: {
                    Text(item)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 13)
                        .background(AuralPalette.surface, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
