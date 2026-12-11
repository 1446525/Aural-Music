import SwiftUI

struct LibraryView: View {
    let store: MusicStore
    @State private var selection = LibrarySection.playlists
    @State private var isCreatingPlaylist = false
    @State private var renamingPlaylistID: Playlist.ID?
    @State private var deletingPlaylistID: Playlist.ID?
    @State private var draftName = ""
    @State private var isShowingAISettings = false
    @State private var isImportingPlaylist = false
    @State private var isShowingPlaylistMerge = false
    @State private var songSort: SongSort = .title

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    Text("Library")
                        .font(.system(size: 28, weight: .bold))
                        .tracking(-0.4)
                        .foregroundStyle(.white)
                    Spacer()
                    NavigationLink {
                        StatsView(store: store)
                    } label: {
                        Image(systemName: "chart.bar")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Listening stats")
                    Button {
                        isShowingAISettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("AI rename settings")
                    if store.isConnected {
                        Menu {
                            Button {
                                draftName = ""
                                isCreatingPlaylist = true
                            } label: {
                                Label("New playlist", systemImage: "plus")
                            }
                            Button {
                                isImportingPlaylist = true
                            } label: {
                                Label("Import playlist", systemImage: "square.and.arrow.down")
                            }
                            if store.playlists.count >= 2 {
                                Button {
                                    isShowingPlaylistMerge = true
                                } label: {
                                    Label("Merge playlists", systemImage: "arrow.triangle.merge")
                                }
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Playlist options")
                    }
                }
                .padding(.top, 6)

                if !store.isConnected {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Connect to your GitHub library to save songs and playlists here.")
                            .font(.system(size: 14))
                            .foregroundStyle(AuralPalette.muted)
                            .lineSpacing(4)
                        ConnectLibraryButton(store: store)
                    }
                    .padding(20)
                    .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(LibrarySection.allCases) { section in
                                FilterChip(title: section.title, isSelected: selection == section) {
                                    withAnimation(.snappy) { selection = section }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .scrollIndicators(.hidden)
                    .padding(.horizontal, -16)

                    switch selection {
                    case .playlists:
                        playlistsContent
                    case .songs:
                        allTracksContent
                    case .favorites:
                        favoritesContent
                    case .downloads:
                        downloadsContent
                    }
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
        .alert("New playlist", isPresented: $isCreatingPlaylist) {
            TextField("Name", text: $draftName)
            Button("Create") {
                _ = store.createPlaylist(named: draftName)
                draftName = ""
            }
            Button("Cancel", role: .cancel) { draftName = "" }
        }
        .sheet(isPresented: $isImportingPlaylist) {
            ImportPlaylistView(store: store)
        }
        .sheet(isPresented: $isShowingPlaylistMerge) {
            MergePlaylistsView(store: store)
        }
        .alert("Rename playlist", isPresented: Binding(
            get: { renamingPlaylistID != nil },
            set: { if !$0 { renamingPlaylistID = nil } }
        )) {
            TextField("Name", text: $draftName)
            Button("Save") {
                if let id = renamingPlaylistID {
                    store.renamePlaylist(id, to: draftName)
                }
                renamingPlaylistID = nil
                draftName = ""
            }
            Button("Cancel", role: .cancel) {
                renamingPlaylistID = nil
                draftName = ""
            }
        }
        .alert("Delete this playlist?", isPresented: Binding(
            get: { deletingPlaylistID != nil },
            set: { if !$0 { deletingPlaylistID = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let id = deletingPlaylistID {
                    store.deletePlaylist(id)
                }
                deletingPlaylistID = nil
            }
            Button("Cancel", role: .cancel) { deletingPlaylistID = nil }
        } message: {
            Text("The songs stay in your library.")
        }
        .sheet(isPresented: $isShowingAISettings) {
            AISettingsSheet(store: store)
        }
    }

    @ViewBuilder
    private var playlistsContent: some View {
        if store.playlists.isEmpty {
            EmptyCollectionCard(
                icon: "music.note.list",
                title: "Make your first playlist",
                subtitle: "Tap + above to group songs from your library into a playlist for any mood."
            )
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(sortedPlaylists) { playlist in
                    playlistRow(playlist)
                }
            }
        }
    }

    private var sortedPlaylists: [Playlist] {
        store.playlists.sorted { a, b in
            let playsA = store.playlistPlayCounts[a.id] ?? 0
            let playsB = store.playlistPlayCounts[b.id] ?? 0
            if playsA != playsB { return playsA > playsB }
            let dateA = store.playlistLastPlayedAt[a.id] ?? .distantPast
            let dateB = store.playlistLastPlayedAt[b.id] ?? .distantPast
            if dateA != dateB { return dateA > dateB }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    private func playlistRow(_ playlist: Playlist) -> some View {
        let songs = store.songs(in: playlist)
        return HStack(spacing: 10) {
            NavigationLink {
                PlaylistDetailView(store: store, playlistID: playlist.id)
            } label: {
                HStack(spacing: 12) {
                    PlaylistArtworkView(store: store, tracks: songs, size: 56, cornerRadius: 6)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(playlist.name)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(songs.count == 1 ? "1 song" : "\(songs.count) songs")
                            .font(.system(size: 13))
                            .foregroundStyle(AuralPalette.muted)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(playlist.name), \(songs.count) songs")

            Spacer(minLength: 0)

            Menu {
                Button {
                    draftName = playlist.name
                    renamingPlaylistID = playlist.id
                } label: {
                    Label("Rename", systemImage: "pencil")
                }
                Button(role: .destructive) {
                    deletingPlaylistID = playlist.id
                } label: {
                    Label("Delete playlist", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AuralPalette.muted)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Options for \(playlist.name)")
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var downloadsContent: some View {
        if store.downloads.isEmpty {
            EmptyCollectionCard(
                icon: "arrow.down.circle",
                title: "Nothing downloaded yet",
                subtitle: "Tap the ⋯ menu beside any song and choose Download to keep it on this device."
            )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("\(store.downloads.count) \(store.downloads.count == 1 ? "song" : "songs") · \(downloadSizeText) on this device")
                        .font(.system(size: 14))
                        .foregroundStyle(AuralPalette.muted)
                    Spacer()
                    sortMenu
                }
                ForEach(sortedDownloads) { download in
                    DownloadRow(store: store, download: download)
                }
                Text("Downloads play without a connection.")
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
                    .padding(.top, 6)
            }
        }
    }

    private var downloadSizeText: String {
        ByteCountFormatter.string(fromByteCount: store.totalDownloadBytes, countStyle: .file)
    }

    @ViewBuilder
    private var favoritesContent: some View {
        if store.favorites.isEmpty {
            EmptyCollectionCard(
                icon: "heart",
                title: "No favorites yet",
                subtitle: "Tap the ⋯ menu beside any song and choose Add to favorites."
            )
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(store.favorites) { track in
                    SongRow(store: store, track: track) {
                        store.play(track, from: store.favorites)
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
            VStack(alignment: .leading, spacing: 10) {
                sortMenu
                ForEach(sortedLibraryTracks) { track in
                    SongRow(store: store, track: track) {
                        store.play(track, from: store.tracks)
                    }
                }
            }
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort by", selection: $songSort) {
                ForEach(SongSort.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.arrow.down")
                Text(songSort.title)
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(AuralPalette.muted)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.white.opacity(0.06), in: Capsule())
        }
        .accessibilityLabel("Sort songs")
    }

    private var sortedLibraryTracks: [Track] {
        switch songSort {
        case .title:
            store.tracks.sorted {
                $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
            }
        case .artist:
            store.tracks.sorted {
                $0.artist.localizedCaseInsensitiveCompare($1.artist) == .orderedAscending
                    || ($0.artist.caseInsensitiveCompare($1.artist) == .orderedSame
                        && $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending)
            }
        case .newest:
            store.tracks.sorted {
                (store.trackAddedAt[$0.id] ?? .distantPast) > (store.trackAddedAt[$1.id] ?? .distantPast)
            }
        case .mostPlayed:
            store.tracks.sorted {
                (store.playCounts[$0.id] ?? 0) > (store.playCounts[$1.id] ?? 0)
            }
        }
    }

    private var sortedDownloads: [Download] {
        switch songSort {
        case .title:
            store.downloads.sorted {
                $0.track.title.localizedCaseInsensitiveCompare($1.track.title) == .orderedAscending
            }
        case .artist:
            store.downloads.sorted {
                $0.track.artist.localizedCaseInsensitiveCompare($1.track.artist) == .orderedAscending
            }
        case .newest:
            store.downloads
        case .mostPlayed:
            store.downloads.sorted {
                (store.playCounts[$0.track.id] ?? 0) > (store.playCounts[$1.track.id] ?? 0)
            }
        }
    }

    private enum SongSort: String, CaseIterable, Identifiable {
        case title
        case artist
        case newest
        case mostPlayed

        var id: String { rawValue }
        var title: String {
            switch self {
            case .title: "Title"
            case .artist: "Artist"
            case .newest: "Newest added"
            case .mostPlayed: "Most played"
            }
        }
    }
}

private enum LibrarySection: String, CaseIterable, Identifiable {
    case playlists
    case songs
    case favorites
    case downloads

    var id: String { rawValue }
    var title: String {
        switch self {
        case .playlists: "Playlists"
        case .songs: "Songs"
        case .favorites: "Favorites"
        case .downloads: "Downloads"
        }
    }
}

private struct DownloadRow: View {
    let store: MusicStore
    let download: Download

    @State private var offset: CGFloat = 0

    var body: some View {
        SongRow(store: store, track: download.track) {
            store.play(download.track, from: store.downloads.map(\.track))
        }
        .background(AuralPalette.background)
        .offset(x: offset)
        .overlay(alignment: .trailing) {
            if offset < -8 {
                Button {
                    withAnimation(.snappy) { offset = 0 }
                    store.removeDownload(download.track)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(AuralPalette.coral, in: Circle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, 2)
                .accessibilityLabel("Remove download")
            }
        }
        .gesture(
            DragGesture(minimumDistance: 14)
                .onChanged { value in
                    guard value.translation.width < 0 else { return }
                    offset = max(value.translation.width, -76)
                }
                .onEnded { value in
                    if value.translation.width < -56 {
                        withAnimation(.snappy) { offset = 0 }
                        store.removeDownload(download.track)
                    } else {
                        withAnimation(.snappy) { offset = 0 }
                    }
                }
        )
    }
}

private struct AISettingsSheet: View {
    let store: MusicStore
    @State private var model = MusicStore.groqModel
    @State private var isRerunning = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Groq model") {
                    Picker("Model", selection: $model) {
                        ForEach(MusicStore.availableGroqModels, id: \.self) { Text($0) }
                    }
                    Text("Bigger models recognize more songs but cost more tokens per request. Smaller ones are cheaper.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("AI consensus") {
                    Text("Groq and AI Horde independently identify each song's title and credited artists. Groq reconciles disagreements using both answers and any Geometry Dash or Newgrounds match.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("AI Horde uses your personal API key with its public queue of community-operated workers. Song filenames and lookup hints are sent to those workers; a response can take up to a minute. If your key is missing or Horde is unavailable, the app continues with Groq and music-database checks.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Manual names") {
                    Text("Open the ⋯ menu beside any song and choose Edit song info to override the AI's answer.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Diagnostics") {
                    NavigationLink {
                        AdminDiagnosticsAccessView(store: store)
                    } label: {
                        Label("Admin diagnostics", systemImage: "waveform.path.ecg")
                    }
                }
                Section {
                    Button {
                        guard !isRerunning else { return }
                        isRerunning = true
                        Task {
                            await store.rerunAiRename()
                            isRerunning = false
                            dismiss()
                        }
                    } label: {
                        if isRerunning {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Re-running…")
                            }
                        } else {
                            Text("Re-run AI rename on every song")
                        }
                    }
                } footer: {
                    Text("Verified names are cached. Re-running clears them and asks both AI providers again; this uses more of your Groq allowance and may wait in AI Horde's queue.")
                }
            }
            .navigationTitle("AI Rename")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done") { dismiss() }
            }
            .onChange(of: model) { _, newValue in
                MusicStore.setGroqModel(newValue)
            }
        }
    }
}
