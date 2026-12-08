import SwiftUI

struct PlaylistDetailView: View {
    let store: MusicStore
    let playlistID: Playlist.ID

    @Environment(\.dismiss) private var dismiss
    @State private var editMode = EditMode.inactive
    @State private var isShowingAddSongs = false
    @State private var isRenaming = false
    @State private var isConfirmingDelete = false
    @State private var draftName = ""

    private var playlist: Playlist? {
        store.playlist(playlistID)
    }

    private var songs: [Track] {
        playlist.map { store.songs(in: $0) } ?? []
    }

    var body: some View {
        ZStack {
            AuralPalette.background.ignoresSafeArea()
            if let playlist {
                List {
                    header(for: playlist)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)

                    Section {
                        if songs.isEmpty {
                            Text("No songs yet. Add a few from your library.")
                                .font(.system(size: 14))
                                .foregroundStyle(AuralPalette.muted)
                                .padding(.vertical, 14)
                                .listRowInsets(EdgeInsets(top: 0, leading: 22, bottom: 0, trailing: 22))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        } else {
                            ForEach(songs) { track in
                                row(track, in: playlist)
                                    .listRowInsets(EdgeInsets(top: 0, leading: 22, bottom: 0, trailing: 22))
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                            }
                            .onMove { source, destination in
                                store.moveTracks(inPlaylist: playlist.id, from: source, to: destination)
                            }
                            .onDelete { offsets in
                                for index in offsets {
                                    guard songs.indices.contains(index) else { continue }
                                    store.removeTrack(songs[index], fromPlaylist: playlist.id)
                                }
                            }
                        }
                    }

                    Section {
                        addSongsButton
                            .listRowInsets(EdgeInsets(top: 8, leading: 22, bottom: 22, trailing: 22))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollIndicators(.hidden)
                .environment(\.editMode, $editMode)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isShowingAddSongs) {
            AddSongsView(store: store, playlistID: playlistID)
        }
        .alert("Rename playlist", isPresented: $isRenaming) {
            TextField("Name", text: $draftName)
            Button("Save") { store.renamePlaylist(playlistID, to: draftName) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Delete this playlist?", isPresented: $isConfirmingDelete) {
            Button("Delete", role: .destructive) {
                store.deletePlaylist(playlistID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The songs stay in your library.")
        }
    }

    private func header(for playlist: Playlist) -> some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .glassEffect(.regular.interactive(), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")

                Spacer()

                Menu {
                    Button {
                        draftName = playlist.name
                        isRenaming = true
                    } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    Button {
                        isShowingAddSongs = true
                    } label: {
                        Label("Add songs", systemImage: "plus")
                    }
                    Button {
                        withAnimation(.snappy) {
                            editMode = editMode.isEditing ? .inactive : .active
                        }
                    } label: {
                        Label(
                            editMode.isEditing ? "Done reordering" : "Reorder songs",
                            systemImage: "arrow.up.arrow.down"
                        )
                    }
                    Button(role: .destructive) {
                        isConfirmingDelete = true
                    } label: {
                        Label("Delete playlist", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .glassEffect(.regular.interactive(), in: Circle())
                }
                .accessibilityLabel("Playlist options")
            }
            .padding(.horizontal, 22)
            .padding(.top, 6)

            PlaylistArtworkView(store: store, tracks: songs, size: 180, cornerRadius: 20)
                .shadow(color: .black.opacity(0.3), radius: 24, y: 14)
                .padding(.top, 16)

            VStack(spacing: 6) {
                Text("PLAYLIST")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(AuralPalette.muted)
                Text(playlist.name)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .tracking(-0.6)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(songs.count == 1 ? "1 song" : "\(songs.count) songs")
                    .font(.system(size: 14))
                    .foregroundStyle(AuralPalette.muted)
            }
            .padding(.top, 18)
            .padding(.horizontal, 22)

            HStack(spacing: 12) {
                Button {
                    store.play(playlist)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 15, weight: .bold))
                        Text("Play")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(AuralPalette.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(AuralPalette.coral, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play playlist")

                Button {
                    store.play(playlist, shuffled: true)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "shuffle")
                            .font(.system(size: 15, weight: .bold))
                        Text("Shuffle")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .glassEffect(.regular.tint(.white.opacity(0.06)).interactive(), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Shuffle playlist")
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 8)
        }
    }

    private func row(_ track: Track, in playlist: Playlist) -> some View {
        HStack(spacing: 12) {
            Button {
                store.play(track, from: songs)
            } label: {
                HStack(spacing: 12) {
                    TrackArtworkImage(track: track, store: store, size: 48)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(track.title)
                            .font(.system(size: 16, weight: .semibold))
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

            Menu {
                Button(role: .destructive) {
                    store.removeTrack(track, fromPlaylist: playlist.id)
                } label: {
                    Label("Remove from playlist", systemImage: "minus.circle")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 34, height: 34)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .accessibilityLabel("Options for \(track.title)")
        }
        .padding(.vertical, 7)
    }

    private var addSongsButton: some View {
        Button {
            isShowingAddSongs = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .glassEffect(.regular.tint(.white.opacity(0.08)).interactive(), in: Circle())
                Text("Add songs")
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
        .accessibilityLabel("Add songs to this playlist")
    }
}

struct AddSongsView: View {
    let store: MusicStore
    let playlistID: Playlist.ID

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var playlist: Playlist? {
        store.playlist(playlistID)
    }

    private var results: [Track] {
        let base = query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? store.tracks
            : store.search(query)
        return base.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(results) { track in
                    let isAdded = playlist?.trackIDs.contains(track.id) ?? false
                    Button {
                        if isAdded {
                            store.removeTrack(track, fromPlaylist: playlistID)
                        } else {
                            store.add(track, toPlaylist: playlistID)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            TrackArtworkImage(track: track, store: store, size: 44)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(track.title)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(track.artist)
                                    .font(.system(size: 13))
                                    .foregroundStyle(AuralPalette.muted)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: isAdded ? "checkmark.circle.fill" : "plus.circle")
                                .font(.system(size: 20))
                                .foregroundStyle(isAdded ? AuralPalette.coral : AuralPalette.muted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(AuralPalette.surface)
                    .accessibilityLabel(isAdded ? "Remove \(track.title)" : "Add \(track.title)")
                }
            }
            .scrollContentBackground(.hidden)
            .background(AuralPalette.background)
            .searchable(text: $query, prompt: "Search your library")
            .navigationTitle("Add songs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(AuralPalette.coral)
                }
            }
            .overlay {
                if results.isEmpty {
                    ContentUnavailableView(
                        "No songs found",
                        systemImage: "magnifyingglass",
                        description: Text("Songs uploaded to the music folder of your GitHub library appear here.")
                    )
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
