import SwiftUI

struct LibraryView: View {
    let store: MusicStore
    @State private var selection = LibrarySection.playlists
    @State private var isCreatingPlaylist = false
    @State private var renamingPlaylistID: Playlist.ID?
    @State private var deletingPlaylistID: Playlist.ID?
    @State private var draftName = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    Text("Library")
                        .font(.system(size: 28, weight: .bold))
                        .tracking(-0.4)
                        .foregroundStyle(.white)
                    Spacer()
                    if store.isConnected {
                        Button {
                            draftName = ""
                            isCreatingPlaylist = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Create a playlist")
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
        if store.playlists.isEmpty {
            EmptyCollectionCard(
                icon: "music.note.list",
                title: "Make your first playlist",
                subtitle: "Tap + above to group songs from your library into a playlist for any mood."
            )
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(store.playlists) { playlist in
                    playlistRow(playlist)
                }
            }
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
            VStack(alignment: .leading, spacing: 4) {
                ForEach(store.tracks) { track in
                    SongRow(store: store, track: track) {
                        store.play(track, from: store.tracks)
                    }
                }
            }
        }
    }
}

private enum LibrarySection: String, CaseIterable, Identifiable {
    case playlists
    case songs
    case favorites

    var id: String { rawValue }
    var title: String {
        switch self {
        case .playlists: "Playlists"
        case .songs: "Songs"
        case .favorites: "Favorites"
        }
    }
}
