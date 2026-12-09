import SwiftUI

enum AuralPalette {
    static let background = Color(red: 0.012, green: 0.012, blue: 0.014)
    static let surface = Color(red: 0.12, green: 0.12, blue: 0.13)
    static let elevated = Color(red: 0.17, green: 0.17, blue: 0.18)
    static let coral = Color(red: 1.0, green: 0.16, blue: 0.13)
    static let muted = Color(red: 0.66, green: 0.66, blue: 0.68)
    static let lightBlue = Color(red: 0.30, green: 0.68, blue: 1.0)
    static let paleBlue = Color(red: 0.66, green: 0.87, blue: 1.0)
}

struct ConnectivityErrorView: View {
    let store: MusicStore

    var body: some View {
        ZStack {
            AuralPalette.background.ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()

                Image("NoInternet")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 210)
                    .shadow(color: AuralPalette.coral.opacity(0.35), radius: 30, y: 14)

                VStack(spacing: 8) {
                    Text("No internet connection")
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Error code 23")
                        .font(.system(size: 14, weight: .semibold).monospacedDigit())
                        .foregroundStyle(AuralPalette.coral)
                    Text("Check your connection and try again. Downloaded songs still play offline.")
                        .font(.system(size: 14))
                        .foregroundStyle(AuralPalette.muted)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 36)
                }

                Spacer()

                Button {
                    store.dismissConnectivityIssue()
                } label: {
                    Text("Try again")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AuralPalette.coral, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 32)
                .padding(.bottom, 24)
                .accessibilityLabel("Dismiss the connection error and try again")
            }
        }
        .transition(.opacity)
    }
}

struct ConnectLibraryButton: View {
    let store: MusicStore

    var body: some View {
        Button {
            Task { await store.connect() }
        } label: {
            HStack(spacing: 10) {
                if store.isConnecting {
                    ProgressView().tint(AuralPalette.background)
                } else {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(store.isConnecting ? "Connecting…" : "Connect library")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(AuralPalette.background)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(.white, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(store.isConnecting)
        .accessibilityHint("Streams your own MP3 collection from your private GitHub library")
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isSelected ? AuralPalette.background : .white)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(isSelected ? Color.white : AuralPalette.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct Shelf<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(.white)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    content
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -16)
        }
    }
}

struct TrackArtwork: View {
    var size: CGFloat = 54

    var body: some View {
        ZStack {
            AuralPalette.elevated
            Image(systemName: "music.note")
                .font(.system(size: size * 0.32, weight: .medium))
                .foregroundStyle(AuralPalette.muted)
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size * 0.1))
        .accessibilityHidden(true)
    }
}

struct TrackArtworkImage: View {
    let track: Track
    let store: MusicStore
    var size: CGFloat
    var cornerRadius: CGFloat? = nil

    var body: some View {
        Group {
            if let image = store.artwork(for: track) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    AuralPalette.elevated
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.28, weight: .medium))
                        .foregroundStyle(AuralPalette.muted)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: cornerRadius ?? size * 0.1, style: .continuous))
        .task(id: track.id) {
            await store.loadArtwork(for: track)
        }
        .accessibilityHidden(true)
    }
}

struct PlaylistArtworkView: View {
    let store: MusicStore
    let tracks: [Track]
    var size: CGFloat
    var cornerRadius: CGFloat? = nil

    private var coverTrack: Track? {
        tracks.first { store.artwork(for: $0) != nil } ?? tracks.first
    }

    var body: some View {
        Group {
            if let coverTrack, let image = store.artwork(for: coverTrack) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    AuralPalette.elevated
                    Image(systemName: "music.note.list")
                        .font(.system(size: size * 0.28, weight: .medium))
                        .foregroundStyle(AuralPalette.muted)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: cornerRadius ?? size * 0.1, style: .continuous))
        .task(id: coverTrack?.id) {
            if let coverTrack {
                await store.loadArtwork(for: coverTrack)
            }
        }
        .accessibilityHidden(true)
    }
}

struct TrackCard: View {
    let store: MusicStore
    let track: Track
    var onPlay: () -> Void

    var body: some View {
        Button(action: onPlay) {
            VStack(alignment: .leading, spacing: 8) {
                TrackArtworkImage(track: track, store: store, size: 148, cornerRadius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(track.artist)
                        .font(.system(size: 12))
                        .foregroundStyle(AuralPalette.muted)
                        .lineLimit(1)
                }
                .frame(width: 148, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play \(track.title) by \(track.artist)")
    }
}

struct PlaylistCard: View {
    let store: MusicStore
    let playlist: Playlist

    private var songs: [Track] {
        store.songs(in: playlist)
    }

    var body: some View {
        NavigationLink {
            PlaylistDetailView(store: store, playlistID: playlist.id)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                PlaylistArtworkView(store: store, tracks: songs, size: 148, cornerRadius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(playlist.name)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(songs.count == 1 ? "1 song" : "\(songs.count) songs")
                        .font(.system(size: 12))
                        .foregroundStyle(AuralPalette.muted)
                }
                .frame(width: 148, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(playlist.name), \(songs.count) songs")
    }
}

struct ArtistName: Identifiable, Hashable {
    let name: String

    var id: String { name }
}

struct ArtistCard: View {
    let store: MusicStore
    let artist: Artist

    private var songsText: String {
        let count = store.songs(by: artist.name).count
        return count == 1 ? "1 song" : "\(count) songs"
    }

    var body: some View {
        NavigationLink {
            ArtistView(store: store, artistName: artist.name)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Group {
                    if let track = store.artworkTrack(for: artist.name),
                       let image = store.artwork(for: track) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        ZStack {
                            AuralPalette.elevated
                            Image(systemName: "person.fill")
                                .font(.system(size: 44, weight: .medium))
                                .foregroundStyle(AuralPalette.muted)
                        }
                    }
                }
                .frame(width: 148, height: 148)
                .clipShape(Circle())
                .task(id: artist.name) {
                    if let track = store.artworkTrack(for: artist.name) {
                        await store.loadArtwork(for: track)
                    }
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(artist.name)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(songsText)
                        .font(.system(size: 12))
                        .foregroundStyle(AuralPalette.muted)
                        .lineLimit(1)
                }
                .frame(width: 148, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(artist.name), \(songsText)")
    }
}

struct SongRow: View {
    let store: MusicStore
    let track: Track
    var playlistID: Playlist.ID? = nil
    var onPlay: () -> Void

    @State private var isEditingInfo = false
    @State private var draftTitle = ""
    @State private var draftArtist = ""

    private var isCurrent: Bool {
        store.currentTrack?.id == track.id
    }

    private var isDownloaded: Bool {
        store.isDownloaded(track)
    }

    private var downloadProgress: Double? {
        store.downloadProgress[track.id]
    }

    private func shareItem(for track: Track) -> String {
        if let videoID = MusicStore.pipedVideoID(for: track) {
            return "https://youtu.be/\(videoID)"
        }
        return "\(track.title) — \(track.artist)"
    }

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 12) {
                Button(action: onPlay) {
                    ZStack(alignment: .bottomTrailing) {
                        TrackArtworkImage(track: track, store: store, size: 56, cornerRadius: 6)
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
                .accessibilityLabel("Play \(track.title) by \(track.artist)")

                VStack(alignment: .leading, spacing: 3) {
                    Button(action: onPlay) {
                        Text(track.title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(isCurrent ? AuralPalette.coral : .white)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play \(track.title) by \(track.artist)")

                    NavigationLink {
                        ArtistView(store: store, artistName: track.artist)
                    } label: {
                        Text(track.artist)
                            .font(.system(size: 13))
                            .foregroundStyle(AuralPalette.muted)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open \(track.artist)")
                }
            }

            Spacer(minLength: 0)

            Menu {
                Button {
                    store.playNext(track)
                } label: {
                    Label("Play next", systemImage: "text.line.first.and.arrowtriangle.forward")
                }
                Button {
                    store.addToQueue(track)
                } label: {
                    Label("Add to queue", systemImage: "text.badge.plus")
                }
                Button {
                    store.startRadio(for: track)
                } label: {
                    Label("Start radio", systemImage: "dot.radiowaves.left.and.right")
                }
                ShareLink(item: shareItem(for: track)) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                Menu {
                    if store.playlists.isEmpty {
                        Text("No playlists yet")
                    } else {
                        ForEach(store.playlists) { playlist in
                            Button(playlist.name) {
                                store.add(track, toPlaylist: playlist.id)
                            }
                        }
                    }
                } label: {
                    Label("Add to playlist", systemImage: "music.note.list")
                }
                if let downloadProgress {
                    Button {} label: {
                        Label("Downloading \(Int(downloadProgress * 100))%", systemImage: "arrow.down.circle")
                    }
                    .disabled(true)
                } else if isDownloaded {
                    Button {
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
                Button {
                    store.toggleFavorite(track)
                } label: {
                    Label(
                        store.isFavorite(track) ? "Remove from favorites" : "Add to favorites",
                        systemImage: store.isFavorite(track) ? "heart.fill" : "heart"
                    )
                }
                Button {
                    if let manual = store.manualRename(for: track) {
                        draftTitle = manual.title
                        draftArtist = manual.artist
                    } else {
                        draftTitle = track.title
                        draftArtist = track.artist
                    }
                    isEditingInfo = true
                } label: {
                    Label("Edit song info", systemImage: "pencil")
                }
                if let playlistID {
                    Divider()
                    Button(role: .destructive) {
                        store.removeTrack(track, fromPlaylist: playlistID)
                    } label: {
                        Label("Remove from playlist", systemImage: "minus.circle")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AuralPalette.muted)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Options for \(track.title)")
        }
        .padding(.vertical, 4)
        .task(id: track.id) {
            store.prepareForPlayback(track)
        }
        .sheet(isPresented: $isEditingInfo) {
            NavigationStack {
                Form {
                    TextField("Title", text: $draftTitle)
                    TextField("Artist", text: $draftArtist)
                    Section {
                        Button("Save") {
                            store.setManualTitle(draftTitle, artist: draftArtist, for: track)
                            isEditingInfo = false
                        }
                    } footer: {
                        Text("Your name always wins over the AI's answer.")
                    }
                }
                .navigationTitle("Edit Song Info")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button("Cancel") { isEditingInfo = false }
                }
            }
        }
    }
}

struct MiniPlayer: View {
    let store: MusicStore
    let track: Track
    let isPlaying: Bool
    let onExpand: () -> Void
    let onPlayPause: () -> Void
    let onNext: () -> Void
    let onArtist: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onExpand) {
                HStack(spacing: 12) {
                    TrackArtworkImage(track: track, store: store, size: 40, cornerRadius: 6)
                    Text(track.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show now playing: \(track.title)")

            Button(action: onArtist) {
                Text(track.artist)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AuralPalette.muted)
                    .lineLimit(1)
                    .padding(.horizontal, 6)
                    .frame(height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open \(track.artist)")

            Spacer(minLength: 0)

            Button(action: onPlayPause) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Pause" : "Play")

            Button(action: onNext) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Next track")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
    }
}

struct EmptyCollectionCard: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(AuralPalette.muted)
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(AuralPalette.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 30)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
