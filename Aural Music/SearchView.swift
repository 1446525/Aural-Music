import SwiftUI

struct SearchView: View {
    let store: MusicStore
    @State private var query = ""
    @FocusState private var isSearchFocused: Bool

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

                searchField
                resultsContent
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
        .task(id: query) {
            await store.searchWeb(query)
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
                .focused($isSearchFocused)
                .onSubmit {
                    store.saveSearch(query)
                }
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
            suggestionsRows
            onlineResults
            libraryResults
        } else if isSearchFocused && !store.recentLookups.isEmpty {
            recentSearches
        } else if !store.isConnected {
            VStack(alignment: .leading, spacing: 16) {
                Text("Connect to include your own library in search. Online results work without it.")
                    .font(.system(size: 14))
                    .foregroundStyle(AuralPalette.muted)
                    .lineSpacing(4)
                ConnectLibraryButton(store: store)
            }
            .padding(20)
            .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else if store.tracks.isEmpty {
            EmptyCollectionCard(
                icon: "music.note",
                title: "No tracks yet",
                subtitle: "Upload audio files to the music folder of the Aural-Music repo on GitHub."
            )
        } else {
            VStack(alignment: .leading, spacing: 20) {
                if !store.recentTracks.isEmpty {
                    Shelf(title: "Recent plays") {
                        ForEach(store.recentTracks.prefix(6)) { track in
                            TrackCard(store: store, track: track) {
                                store.play(track, from: store.recentTracks)
                            }
                        }
                    }
                }
                if !store.tracks.isEmpty {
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

    @ViewBuilder
    private var recentSearches: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent searches")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    withAnimation(.snappy) { store.clearSearchHistory() }
                } label: {
                    Text("Clear all")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AuralPalette.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear recent searches")
            }

            ForEach(store.recentLookups, id: \.self) { term in
                Button {
                    query = term
                    isSearchFocused = false
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AuralPalette.muted)
                            .frame(width: 24)
                        Text(term)
                            .font(.system(size: 15))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.left")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AuralPalette.muted)
                    }
                    .padding(.vertical, 9)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Search \(term) again")
            }
        }
    }

    @ViewBuilder
    private var suggestionsRows: some View {
        let suggestions = store.suggestions(for: query)
        if !suggestions.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        query = suggestion
                        isSearchFocused = false
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(AuralPalette.muted)
                                .frame(width: 24)
                            Text(suggestion)
                                .font(.system(size: 15))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 7)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Search \(suggestion)")
                }
            }
        }
    }

    @ViewBuilder
    private var onlineResults: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("Songs online")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                if store.isLoadingWebResults {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(AuralPalette.muted)
                }
            }

            if store.webResults.isEmpty {
                if store.isLoadingWebResults {
                    Text("Looking for matches…")
                        .font(.system(size: 13))
                        .foregroundStyle(AuralPalette.muted)
                } else if store.webSearchFailed {
                    Text("The song search didn't answer. Try again in a moment.")
                        .font(.system(size: 13))
                        .foregroundStyle(AuralPalette.muted)
                } else {
                    Text("No matches found.")
                        .font(.system(size: 13))
                        .foregroundStyle(AuralPalette.muted)
                }
            } else {
                ForEach(store.webResults) { result in
                    WebResultRow(store: store, result: result)
                }
            }
        }
    }

    @ViewBuilder
    private var libraryResults: some View {
        let results = store.search(query)
        if !results.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("From your library")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                ForEach(results) { track in
                    SongRow(store: store, track: track) {
                        store.saveSearch(query)
                        store.play(track, from: results)
                    }
                }
            }
        }
    }
}

struct WebResultRow: View {
    let store: MusicStore
    let result: WebResult

    private var isCurrent: Bool {
        store.currentTrack?.id == track.id
    }

    private var track: Track {
        MusicStore.track(for: result)
    }

    // Where an online result comes from, shown only for the free catalogues.
    private var sourceName: String? {
        if result.videoID.hasPrefix("audius:") { return "Audius" }
        if result.videoID.hasPrefix("archive:") { return "Archive" }
        return nil
    }

    private var isDownloaded: Bool {
        store.isDownloaded(track)
    }

    private var downloadProgress: Double? {
        store.downloadProgress[track.id]
    }

    var body: some View {
        HStack(spacing: 10) {
            Button {
                store.play(result)
            } label: {
                ZStack(alignment: .bottomTrailing) {
                    ThumbnailView(url: result.thumbnailURL, size: 56)
                    if let downloadProgress {
                        ZStack {
                            Circle()
                                .fill(AuralPalette.background.opacity(0.8))
                            Circle()
                                .trim(from: 0, to: max(downloadProgress, 0.06))
                                .stroke(AuralPalette.coral, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .padding(2)
                        }
                        .frame(width: 24, height: 24)
                        .offset(x: 6, y: 6)
                    } else if isDownloaded {
                        ZStack {
                            Circle()
                                .fill(AuralPalette.coral)
                            Image(systemName: "arrow.down")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(AuralPalette.background)
                        }
                        .frame(width: 24, height: 24)
                        .offset(x: 6, y: 6)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Play \(result.title) by \(result.artist)")

            VStack(alignment: .leading, spacing: 3) {
                Button {
                    store.play(result)
                } label: {
                    Text(result.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(isCurrent ? AuralPalette.coral : .white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play \(result.title) by \(result.artist)")

                NavigationLink {
                    ArtistView(store: store, artistName: result.artist, channelID: result.channelID)
                } label: {
                    Text(result.artist)
                        .font(.system(size: 13))
                        .foregroundStyle(AuralPalette.muted)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open \(result.artist)")
            }

            Spacer(minLength: 0)

            if let sourceName {
                Text(sourceName)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(AuralPalette.coral)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(AuralPalette.coral.opacity(0.15), in: Capsule())
            }

            if result.duration > 0 {
                Text(durationLabel)
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(AuralPalette.muted)
            }

            Menu {
                if let downloadProgress {
                    Button {} label: {
                        Label("Downloading \(Int(downloadProgress * 100))%", systemImage: "arrow.down.circle")
                    }
                    .disabled(true)
                } else if isDownloaded {
                    Button(role: .destructive) {
                        store.removeDownload(track)
                    } label: {
                        Label("Remove download", systemImage: "arrow.down.circle.fill")
                    }
                } else {
                    Button {
                        Task { await store.download(track) }
                    } label: {
                        Label("Download", systemImage: "arrow.down.circle")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AuralPalette.muted)
                    .frame(width: 36, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Options for \(result.title)")
        }
        .padding(.vertical, 4)
    }

    private var durationLabel: String {
        String(format: "%d:%02d", result.duration / 60, result.duration % 60)
    }
}

struct ThumbnailView: View {
    let url: URL?
    var size: CGFloat

    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    AuralPalette.elevated
                    Image(systemName: "play.rectangle")
                        .font(.system(size: size * 0.28, weight: .medium))
                        .foregroundStyle(AuralPalette.muted)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: 6, style: .continuous))
        .accessibilityHidden(true)
    }
}
