import SwiftUI

struct LibraryView: View {
    let store: MusicStore
    @State private var selection = LibrarySection.favorites
    @State private var isCreatingPlaylist = false
    @State private var renamingPlaylistID: Playlist.ID?
    @State private var deletingPlaylistID: Playlist.ID?
    @State private var draftName = ""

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
                    } else if selection == .playlists {
                        playlistsContent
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
        .alert("New playlist", isPresented: $isCreatingPlaylist) {
            TextField("Name", text: $draftName)
            Button("Create") {
                _ = store.createPlaylist(named: draftName)
                draftName = ""
            }
            Button("Cancel", role: .cancel) { draftName = "" }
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
    }

    @ViewBuilder
    private var playlistsContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                draftName = ""
                isCreatingPlaylist = true
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .glassEffect(.regular.tint(.white.opacity(0.08)).interactive(), in: Circle())
                    Text("New playlist")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Create a playlist")

            if store.playlists.isEmpty {
                EmptyCollectionCard(
                    icon: "music.note.list",
                    title: "Make your first playlist",
                    subtitle: "Group songs from your library into a playlist for any mood."
                )
            } else {
                ForEach(store.playlists) { playlist in
                    playlistRow(playlist)
                }
            }
        }
    }

    private func playlistRow(_ playlist: Playlist) -> some View {
        let songs = store.songs(in: playlist)
        return HStack(spacing: 12) {
            NavigationLink {
                PlaylistDetailView(store: store, playlistID: playlist.id)
            } label: {
                HStack(spacing: 12) {
                    PlaylistArtworkView(store: store, tracks: songs, size: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(playlist.name)
                            .font(.system(size: 15, weight: .semibold))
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

            Spacer(minLength: 4)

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
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(AuralPalette.muted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Options for \(playlist.name)")
        }
        .padding(.vertical, 5)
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
                    TrackRow(
                        store: store,
                        track: track,
                        isFavorite: true,
                        onPlay: { store.play(track, from: store.favorites) },
                        onFavorite: { store.toggleFavorite(track) }
                    )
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
                        store: store,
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
    case playlists
    case allTracks

    var id: String { rawValue }
    var title: String {
        switch self {
        case .favorites: "Favorites"
        case .playlists: "Playlists"
        case .allTracks: "All Tracks"
        }
    }
}
