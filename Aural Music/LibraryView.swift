import MusicKit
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

                if !store.isAuthorized {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Connect Apple Music to see your library and save favorites here.")
                            .font(.system(size: 15))
                            .foregroundStyle(AuralPalette.muted)
                        ConnectAppleMusicButton(store: store)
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
                        appleMusicLibraryContent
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
            if store.isAuthorized && store.librarySongs.isEmpty {
                await store.loadLibrary()
            }
        }
    }

    @ViewBuilder
    private var favoritesContent: some View {
        if store.savedTracks.isEmpty {
            EmptyCollectionCard(
                icon: "heart",
                title: "Your favorites live here",
                subtitle: "Tap the heart beside any song to keep it close."
            )
        } else {
            VStack(spacing: 12) {
                ForEach(store.savedTracks) { track in
                    HStack(spacing: 12) {
                        Button {
                            Task { await store.play(track) }
                        } label: {
                            HStack(spacing: 12) {
                                SavedTrackArtwork(urlString: track.artworkURL)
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
                            store.removeFavorite(track)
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
    private var appleMusicLibraryContent: some View {
        if store.isLoadingLibrary {
            ProgressView("Loading your library…")
                .tint(AuralPalette.coral)
                .foregroundStyle(AuralPalette.muted)
                .frame(maxWidth: .infinity)
                .padding(.top, 36)
        } else if store.librarySongs.isEmpty {
            EmptyCollectionCard(
                icon: "music.note.list",
                title: "No songs found",
                subtitle: "Your Apple Music library will show up here once it has tracks."
            )
        } else {
            VStack(spacing: 10) {
                ForEach(store.librarySongs) { song in
                    SongRow(
                        song: song,
                        isFavorite: store.isFavorite(song),
                        onPlay: { Task { await store.play(song, from: store.librarySongs) } },
                        onFavorite: { store.toggleFavorite(song) }
                    )
                }
            }
        }
    }
}

private enum LibrarySection: String, CaseIterable, Identifiable {
    case favorites
    case appleMusic

    var id: String { rawValue }
    var title: String { self == .favorites ? "Favorites" : "Apple Music" }
}

private struct EmptyCollectionCard: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 25, weight: .medium))
                .foregroundStyle(AuralPalette.coral)
                .frame(width: 58, height: 58)
                .background(AuralPalette.elevated, in: Circle())
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(AuralPalette.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 26)
        .padding(.vertical, 34)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
