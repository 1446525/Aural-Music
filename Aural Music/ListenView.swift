import SwiftUI

struct ListenView: View {
    let store: MusicStore
    @State private var filter = HomeFilter.forYou

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                topBar
                chips

                if filter == .forYou {
                    forYouContent
                } else if !store.isConnected {
                    connectCard
                } else if store.tracks.isEmpty {
                    EmptyCollectionCard(
                        icon: "music.note",
                        title: "Your library is empty",
                        subtitle: "Upload MP3s to the music folder of the Aural-Music repo on GitHub and they'll appear here."
                    )
                } else {
                    libraryContent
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
        .task {
            await store.loadRecommendationsIfNeeded()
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
    private var forYouContent: some View {
        if store.recommendations.isEmpty {
            EmptyCollectionCard(
                icon: "sparkles",
                title: store.isLoadingRecommendations ? "Building your mix" : "Your mix needs a few plays",
                subtitle: store.isLoadingRecommendations
                    ? "The AI is picking songs from what you play and search for."
                    : "Play or search a few songs, then tap Refresh and Aural will build a mix for you."
            )
            if !store.isLoadingRecommendations {
                MixRefreshButton(store: store)
            }
        } else {
            mixHero
            if let progress = store.precacheProgress {
                precacheBar(progress)
            }
            mixList
            favoriteRadioShelf
            if !store.artists.isEmpty {
                artistsShelf
            }
        }
    }

    private func precacheBar(_ progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: progress)
                .tint(AuralPalette.coral)
            Text(progress >= 1
                 ? "All \(store.precacheTotalCount) songs cached — they play instantly"
                 : "Caching \(store.precacheCachedCount) of \(store.precacheTotalCount) songs…")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AuralPalette.muted)
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var mixHero: some View {
        if let first = store.recommendations.first {
            VStack(alignment: .leading, spacing: 14) {
                TrackArtworkImage(track: recommendationTrack(first), store: store, size: 300, cornerRadius: 14)
                    .frame(maxWidth: .infinity)
                    .shadow(color: .black.opacity(0.35), radius: 24, y: 14)

                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Aural mix")
                            .font(.system(size: 24, weight: .bold))
                            .tracking(-0.4)
                            .foregroundStyle(.white)
                        Text(store.recommendationReason ?? "Built from what you play and search for.")
                            .font(.system(size: 13))
                            .foregroundStyle(AuralPalette.muted)
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Button {
                        Task { await store.refreshRecommendations() }
                    } label: {
                        if store.isLoadingRecommendations {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                                .frame(width: 44, height: 44)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(store.isLoadingRecommendations)
                    .accessibilityLabel("Refresh your mix")
                }

                HStack(spacing: 10) {
                    Button {
                        store.play(first, from: store.recommendations)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("Play")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(AuralPalette.background)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play your mix")

                    Button {
                        store.play(first, from: store.recommendations.shuffled())
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "shuffle")
                                .font(.system(size: 14, weight: .bold))
                            Text("Shuffle")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(AuralPalette.surface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Shuffle your mix")
                }
            }
            .contextMenu {
                Button(role: .destructive) {
                    withAnimation(.snappy) { store.doNotRecommend(first) }
                } label: {
                    Label("Don't recommend this song", systemImage: "hand.thumbsdown")
                }
                Button(role: .destructive) {
                    withAnimation(.snappy) { store.doNotRecommendArtist(first) }
                } label: {
                    Label("Don't recommend this artist", systemImage: "person.crop.circle.badge.xmark")
                }
            }
        }
    }

    private var mixList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("In your mix")
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(.white)
            ForEach(store.recommendations) { result in
                SongRow(store: store, track: recommendationTrack(result)) {
                    store.play(result, from: store.recommendations)
                }
                .contextMenu {
                    Button(role: .destructive) {
                        withAnimation(.snappy) { store.doNotRecommend(result) }
                    } label: {
                        Label("Don't recommend this song", systemImage: "hand.thumbsdown")
                    }
                    Button(role: .destructive) {
                        withAnimation(.snappy) { store.doNotRecommendArtist(result) }
                    } label: {
                        Label("Don't recommend this artist", systemImage: "person.crop.circle.badge.xmark")
                    }
                }
            }
        }
    }

    private func recommendationTrack(_ result: WebResult) -> Track {
        Track(id: "piped:\(result.videoID)", title: result.title, artist: result.artist)
    }

    @ViewBuilder
    private var libraryContent: some View {
        switch filter {
        case .forYou:
            EmptyView()
        case .library:
            if !store.recentTracks.isEmpty {
                recentShelf
            }
            quickPicksShelf
            artistsShelf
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

    @ViewBuilder
    private var favoriteRadioShelf: some View {
        if let artist = store.favoriteRadioArtist {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("My radio · \(artist)")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    if store.isBuildingRadioMix {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                    } else {
                        Button {
                            Task { await store.refreshFavoriteRadio() }
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AuralPalette.muted)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Refresh my radio")
                    }
                }

                if store.favoriteRadioMix.isEmpty {
                    Text(store.isBuildingRadioMix ? "Building your radio…" : "Tap refresh to load the mix.")
                        .font(.system(size: 13))
                        .foregroundStyle(AuralPalette.muted)
                } else {
                    ScrollView(.horizontal) {
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(store.favoriteRadioMix) { result in
                                TrackCard(store: store, track: recommendationTrack(result)) {
                                    store.play(result, from: store.favoriteRadioMix)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .scrollIndicators(.hidden)
                    .padding(.horizontal, -16)
                }
            }
            .task(id: artist) {
                if store.favoriteRadioMix.isEmpty && !store.isBuildingRadioMix {
                    await store.refreshFavoriteRadio()
                }
            }
        }
    }

    private var artistsShelf: some View {
        Shelf(title: "Artists") {
            ForEach(store.artists) { artist in
                ArtistCard(store: store, artist: artist)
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
    case forYou
    case library
    case playlists
    case favorites

    var id: String { rawValue }

    var title: String {
        switch self {
        case .forYou: "For you"
        case .library: "Library"
        case .playlists: "Playlists"
        case .favorites: "Favorites"
        }
    }
}

private struct MixRefreshButton: View {
    let store: MusicStore

    var body: some View {
        Button {
            Task { await store.refreshRecommendations() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                Text("Build my mix")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(AuralPalette.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(store.isLoadingRecommendations)
    }
}
