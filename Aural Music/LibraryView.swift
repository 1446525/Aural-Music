import SwiftUI

struct LibraryView: View {
    let store: MusicStore
    @State private var selection = LibrarySection.favorites

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Your collection.")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .tracking(-0.6)
                        .foregroundStyle(.white)
                    Text("Keep the songs you want close.")
                        .font(.system(size: 15))
                        .foregroundStyle(AuralPalette.muted)
                }

                if !store.isConnected {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Connect to your GitHub library to save favorites here.")
                            .font(.system(size: 15))
                            .foregroundStyle(AuralPalette.muted)
                        ConnectLibraryButton(store: store)
                    }
                    .padding(20)
                    .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                } else {
                    Picker("Library", selection: $selection) {
                        ForEach(LibrarySection.allCases) { section in
                            Text(section.title).tag(section)
                        }
                    }
                    .pickerStyle(.segmented)

                    if selection == .favorites {
                        favoritesContent
                    } else {
                        allTracksContent
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 22)
            .padding(.bottom, 34)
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

    @ViewBuilder
    private var favoritesContent: some View {
        if store.favorites.isEmpty {
            EmptyCollectionCard(
                icon: "heart",
                title: "Your favorites live here",
                subtitle: "Tap the heart beside any song to keep it close."
            )
        } else {
            VStack(spacing: 12) {
                ForEach(store.favorites) { track in
                    HStack(spacing: 12) {
                        Button {
                            store.play(track, from: store.favorites)
                        } label: {
                            HStack(spacing: 12) {
                                TrackArtwork(size: 54)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(track.title)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text(track.artist)
                                        .font(.system(size: 13))
                                        .foregroundStyle(AuralPalette.muted)
                                        .lineLimit(1)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Play \(track.title) by \(track.artist)")

                        Spacer(minLength: 4)

                        Button {
                            store.toggleFavorite(track)
                        } label: {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(AuralPalette.coral)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(track.title) from favorites")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var allTracksContent: some View {
        if store.tracks.isEmpty {
            EmptyCollectionCard(
                icon: "music.note.list",
                title: "No songs found",
                subtitle: "Upload audio files to the music folder of the Aural-Music repo on GitHub, then connect again."
            )
        } else {
            VStack(spacing: 10) {
                ForEach(store.tracks) { track in
                    TrackRow(
                        track: track,
                        isFavorite: store.isFavorite(track),
                        onPlay: { store.play(track, from: store.tracks) },
                        onFavorite: { store.toggleFavorite(track) }
                    )
                }
            }
        }
    }
}

private enum LibrarySection: String, CaseIterable, Identifiable {
    case favorites
    case allTracks

    var id: String { rawValue }
    var title: String { self == .favorites ? "Favorites" : "All Tracks" }
}
