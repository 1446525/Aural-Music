import SwiftUI

struct ListenView: View {
    let store: MusicStore
    @State private var filter = HomeFilter.all

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                topBar
                chips

                if store.isConnected {
                    if store.tracks.isEmpty {
                        EmptyCollectionCard(
                            icon: "music.note",
                            title: "Your library is empty",
                            subtitle: "Upload MP3s to the music folder of the Aural-Music repo on GitHub and they'll appear here."
                        )
                    } else {
                        content
                    }
                } else {
                    connectCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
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

    private var topBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "waveform")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(AuralPalette.coral)
            Text("Aural Music")
                .font(.system(size: 21, weight: .bold))
                .tracking(-0.3)
                .foregroundStyle(.white)
            Spacer()
            if store.isConnected {
                Button {
                    Task { await store.refreshLibrary() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Refresh library")
            }
        }
        .padding(.top, 6)
    }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(HomeFilter.allCases) { option in
                    FilterChip(title: option.title, isSelected: filter == option) {
                        withAnimation(.snappy) { filter = option }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -16)
    }

    @ViewBuilder
    private var content: some View {
        switch filter {
        case .all:
            recommendationsShelf
            if !store.recentTracks.isEmpty {
                recentShelf
            }
            if !store.playlists.isEmpty {
                playlistsShelf
            }
            quickPicksShelf
            allSongsList
        case .songs:
            allSongsList
        case .playlists:
            playlistsShelf
            if store.playlists.isEmpty {
                EmptyCollectionCard(
                    icon: "music.note.list",
                    title: "No playlists yet",
                    subtitle: "Create a playlist in Library to group songs for any mood."
                )
            }
        case .favorites:
            favoritesList
        }
    }

    private var recommendationsShelf: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Made for you")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    Task { await store.refreshRecommendations() }
                } label: {
                    if store.isLoadingRecommendations {
                        ProgressView()
                            .controlSize(.small)
                            .tint(AuralPalette.muted)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AuralPalette.muted)
                    }
                }
                .buttonStyle(.plain)
                .disabled(store.isLoadingRecommendations)
                .accessibilityLabel("Refresh recommendations")
            }

            if let reason = store.recommendationReason, !store.recommendations.isEmpty {
                Text(reason)
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
                    .lineLimit(2)
            }

            if store.recommendations.isEmpty {
                Text(
                    store.isLoadingRecommendations
                        ? "Learning what you like…"
                        : "Play a few songs and Aural will suggest music for you."
                )
                .font(.system(size: 13))
                .foregroundStyle(AuralPalette.muted)
                .padding(.vertical, 8)
            } else {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(store.recommendations) { result in
                            TrackCard(store: store, track: Track(
                                id: "piped:\(result.videoID)",
                                title: result.title,
                                artist: result.artist
                            )) {
                                store.play(result, from: store.recommendations)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollIndicators(.hidden)
                .padding(.horizontal, -16)
            }
        }
        .task {
            await store.loadRecommendationsIfNeeded()
        }
    }

    private var recentShelf: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recently played")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    withAnimation(.snappy) { store.clearRecents() }
                } label: {
                    Text("Clear")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AuralPalette.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear recently played")
            }
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(store.recentTracks) { track in
                        TrackCard(store: store, track: track) {
                            store.play(track, from: store.recentTracks)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -16)
        }
    }

    private var quickPicksShelf: some View {
        Shelf(title: "Quick picks") {
            ForEach(Array(store.tracks.prefix(10))) { track in
                TrackCard(store: store, track: track) {
                    store.play(track, from: store.tracks)
                }
            }
        }
    }

    private var playlistsShelf: some View {
        Shelf(title: "Your playlists") {
            ForEach(store.playlists) { playlist in
                PlaylistCard(store: store, playlist: playlist)
            }
        }
    }

    private var allSongsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("All songs")
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(.white)
            ForEach(store.tracks) { track in
                SongRow(store: store, track: track) {
                    store.play(track, from: store.tracks)
                }
            }
        }
    }

    @ViewBuilder
    private var favoritesList: some View {
        if store.favorites.isEmpty {
            EmptyCollectionCard(
                icon: "heart",
                title: "No favorites yet",
                subtitle: "Tap the ⋯ menu beside any song and choose Add to favorites."
            )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("Favorites")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
                ForEach(store.favorites) { track in
                    SongRow(store: store, track: track) {
                        store.play(track, from: store.favorites)
                    }
                }
            }
        }
    }

    private var connectCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "waveform.path")
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(AuralPalette.coral)
            Text("One library.\nZero ads.")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(.white)
            Text("Stream your own MP3 collection from your private GitHub library. No ads, no subscription.")
                .font(.system(size: 14))
                .foregroundStyle(AuralPalette.muted)
                .lineSpacing(4)
            ConnectLibraryButton(store: store)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private enum HomeFilter: String, CaseIterable, Identifiable {
    case all
    case songs
    case playlists
    case favorites

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .songs: "Songs"
        case .playlists: "Playlists"
        case .favorites: "Favorites"
        }
    }
}
