import SwiftUI

struct ArtistView: View {
    let store: MusicStore
    let artistName: String

    @Environment(\.dismiss) private var dismiss

    private var songs: [Track] {
        store.songs(by: artistName)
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
                        Text("\(songs.count) \(songs.count == 1 ? "song" : "songs") · \(listenedTimeText)")
                            .font(.system(size: 15))
                            .foregroundStyle(AuralPalette.muted)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)

                    actionButtons

                    VStack(spacing: 4) {
                        ForEach(songs) { track in
                            SongRow(store: store, track: track) {
                                store.play(track, from: songs)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 20)
                }
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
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
                    store.playArtist(artistName)
                } label: {
                    Label("Play all songs", systemImage: "play.fill")
                }
                Button {
                    store.shuffleArtist(artistName)
                } label: {
                    Label("Shuffle songs", systemImage: "shuffle")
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
            } else {
                ZStack {
                    AuralPalette.elevated
                    Image(systemName: "person.fill")
                        .font(.system(size: 64, weight: .medium))
                        .foregroundStyle(AuralPalette.muted)
                }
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

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                store.playArtist(artistName)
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
                store.shuffleArtist(artistName)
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

    private var listenedTimeText: String {
        let seconds = store.listenedTime(for: artistName)
        guard seconds >= 60 else { return "less than a minute" }
        let minutes = max(Int((seconds / 60).rounded()), 1)
        guard minutes >= 60 else { return "\(minutes) min" }
        return "\(minutes / 60) h \(minutes % 60) min"
    }
}
