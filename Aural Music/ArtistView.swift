import SwiftUI

struct ArtistView: View {
    let store: MusicStore
    let artistName: String
    var channelID: String? = nil

    @Environment(\.dismiss) private var dismiss

    private var songs: [Track] {
        store.songs(by: artistName)
    }

    private var isLibraryArtist: Bool {
        !songs.isEmpty
    }

    private var subtitle: String {
        if isLibraryArtist {
            return "\(songs.count) \(songs.count == 1 ? "song" : "songs") · \(listenedTimeText)"
        }
        let count = store.artistVideos.count
        guard count > 0 else { return "Loading songs…" }
        return "\(count) \(count == 1 ? "song" : "songs") on YouTube"
    }

    var body: some View {
        ZStack {
            AuralPalette.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    topBar
                    portrait

                    VStack(spacing: 6) {
                        Text(artistName)
                            .font(.system(size: 34, weight: .bold))
                            .tracking(-0.6)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                        Text(subtitle)
                            .font(.system(size: 15))
                            .foregroundStyle(AuralPalette.muted)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)

                    actionButtons
                    songsSection
                        .padding(.horizontal, 16)
                        .padding(.top, 20)
                }
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: artistName) {
            guard !isLibraryArtist else { return }
            await store.loadArtistProfile(name: artistName, channelID: channelID)
        }
    }

    private var topBar: some View {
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
                    play(shuffled: false)
                } label: {
                    Label("Play all songs", systemImage: "play.fill")
                }
                Button {
                    play(shuffled: true)
                } label: {
                    Label("Shuffle songs", systemImage: "shuffle")
                }
                Divider()
                if store.favoriteRadioArtist == artistName {
                    Button(role: .destructive) {
                        store.setFavoriteRadioArtist(nil)
                    } label: {
                        Label("Remove my radio station", systemImage: "dot.radiowaves.left.and.right.slash")
                    }
                } else {
                    Button {
                        store.setFavoriteRadioArtist(artistName)
                    } label: {
                        Label("Set as my radio station", systemImage: "dot.radiowaves.left.and.right")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .accessibilityLabel("Artist options")
        }
        .padding(.horizontal, 22)
        .padding(.top, 6)
    }

    @ViewBuilder
    private var portrait: some View {
        Group {
            if let track = store.artworkTrack(for: artistName),
               let image = store.artwork(for: track) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let thumbnail = store.artistVideos.first?.thumbnailURL {
                AsyncImage(url: thumbnail) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .scaledToFill()
                    } else {
                        placeholderPortrait
                    }
                }
            } else {
                placeholderPortrait
            }
        }
        .frame(width: 200, height: 200)
        .clipShape(Circle())
        .task(id: artistName) {
            if let track = store.artworkTrack(for: artistName) {
                await store.loadArtwork(for: track)
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 26, y: 14)
        .padding(.top, 10)
        .accessibilityHidden(true)
    }

    private var placeholderPortrait: some View {
        ZStack {
            AuralPalette.elevated
            Image(systemName: "person.fill")
                .font(.system(size: 64, weight: .medium))
                .foregroundStyle(AuralPalette.muted)
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                play(shuffled: false)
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
            .accessibilityLabel("Play \(artistName)")

            Button {
                play(shuffled: true)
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
                .background(AuralPalette.surface, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Shuffle \(artistName)")
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
    }

    @ViewBuilder
    private var songsSection: some View {
        if isLibraryArtist {
            VStack(spacing: 4) {
                ForEach(songs) { track in
                    SongRow(store: store, track: track) {
                        store.play(track, from: songs)
                    }
                }
            }
        } else if store.isLoadingArtistProfile {
            VStack(spacing: 10) {
                ProgressView().tint(AuralPalette.muted)
                Text("Loading \(artistName)'s songs…")
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 30)
        } else if store.artistVideos.isEmpty {
            Text(
                store.artistProfileFailed
                    ? "Couldn't load this artist's songs right now."
                    : "No songs found for this artist."
            )
            .font(.system(size: 14))
            .foregroundStyle(AuralPalette.muted)
            .frame(maxWidth: .infinity)
            .padding(.top, 30)
        } else {
            VStack(spacing: 4) {
                ForEach(store.artistVideos) { result in
                    WebResultRow(store: store, result: result)
                }
            }
        }
    }

    private func play(shuffled: Bool) {
        if isLibraryArtist {
            if shuffled {
                store.shuffleArtist(artistName)
            } else {
                store.playArtist(artistName)
            }
            return
        }
        let list = shuffled ? store.artistVideos.shuffled() : store.artistVideos
        guard let first = list.first else { return }
        store.play(first, from: list)
    }

    private var listenedTimeText: String {
        let seconds = store.listenedTime(for: artistName)
        guard seconds >= 60 else { return "less than a minute" }
        let minutes = max(Int((seconds / 60).rounded()), 1)
        guard minutes >= 60 else { return "\(minutes) min" }
        return "\(minutes / 60) h \(minutes % 60) min"
    }
}
