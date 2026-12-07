import MusicKit
import SwiftUI

struct NowPlayingView: View {
    let store: MusicStore
    let song: Song
    let isPlaying: Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(AuralPalette.surface, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close player")
                Spacer()
                VStack(spacing: 3) {
                    Text("NOW PLAYING")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.7)
                        .foregroundStyle(AuralPalette.muted)
                    Text("From your music")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white)
                }
                Spacer()
                Button {
                    store.toggleFavorite(song)
                } label: {
                    Image(systemName: store.isFavorite(song) ? "heart.fill" : "heart")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(store.isFavorite(song) ? AuralPalette.coral : .white)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.isFavorite(song) ? "Remove from favorites" : "Add to favorites")
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)

            Spacer(minLength: 26)

            AlbumArtwork(artwork: song.artwork, size: 300)
                .clipShape(.rect(cornerRadius: 28, style: .continuous))
                .shadow(color: .black.opacity(0.28), radius: 28, y: 18)
                .padding(.horizontal, 34)
                .frame(maxWidth: .infinity)

            Spacer(minLength: 30)

            VStack(alignment: .leading, spacing: 8) {
                Text(song.title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .tracking(-0.4)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(song.artistName)
                    .font(.system(size: 16))
                    .foregroundStyle(AuralPalette.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)

            Spacer(minLength: 26)

            HStack(spacing: 30) {
                Button {
                    Task { await store.skipToPrevious() }
                } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(AuralPalette.muted)
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Previous track")
                .rotationEffect(.degrees(180))

                Button {
                    Task { await store.togglePlayback() }
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 25, weight: .bold))
                        .foregroundStyle(AuralPalette.background)
                        .frame(width: 70, height: 70)
                        .background(.white, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPlaying ? "Pause" : "Play")

                Button {
                    Task { await store.skipToNext() }
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(AuralPalette.muted)
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Next track")
            }

            Spacer(minLength: 32)

            HStack(spacing: 8) {
                Image(systemName: "waveform")
                Text("AURAL · NO ADS, JUST MUSIC")
                    .tracking(1.1)
            }
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(AuralPalette.muted.opacity(0.75))
            .padding(.bottom, 28)
        }
        .background(AuralPalette.background.ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }
}
