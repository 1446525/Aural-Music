import MusicKit
import SwiftUI

enum AuralPalette {
    static let background = Color(red: 0.035, green: 0.045, blue: 0.085)
    static let surface = Color(red: 0.085, green: 0.10, blue: 0.16)
    static let elevated = Color(red: 0.12, green: 0.14, blue: 0.21)
    static let coral = Color(red: 1.0, green: 0.38, blue: 0.31)
    static let muted = Color(red: 0.62, green: 0.66, blue: 0.75)
}

struct ConnectAppleMusicButton: View {
    let store: MusicStore

    var body: some View {
        Button {
            Task { await store.connectAppleMusic() }
        } label: {
            HStack(spacing: 10) {
                if store.isConnecting {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "apple.logo")
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(store.isConnecting ? "Connecting…" : "Connect Apple Music")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(AuralPalette.coral, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(store.isConnecting)
        .accessibilityHint("Allows Aural to search and play your Apple Music catalog")
    }
}

struct AlbumArtwork: View {
    let artwork: Artwork?
    var size: CGFloat = 56

    var body: some View {
        Group {
            if let artwork {
                ArtworkImage(artwork, width: size, height: size)
            } else {
                ZStack {
                    AuralPalette.elevated
                    Image(systemName: "waveform")
                        .font(.system(size: size * 0.34, weight: .medium))
                        .foregroundStyle(AuralPalette.coral)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size * 0.17))
        .accessibilityHidden(true)
    }
}

struct SongRow: View {
    let song: Song
    let isFavorite: Bool
    let onPlay: () -> Void
    let onFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onPlay) {
                HStack(spacing: 12) {
                    AlbumArtwork(artwork: song.artwork, size: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(song.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(song.artistName)
                            .font(.system(size: 13))
                            .foregroundStyle(AuralPalette.muted)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Play \(song.title) by \(song.artistName)")

            Spacer(minLength: 4)

            Button(action: onFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(isFavorite ? AuralPalette.coral : AuralPalette.muted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
        }
        .padding(.vertical, 5)
    }
}

struct SavedTrackArtwork: View {
    let urlString: String?

    var body: some View {
        AsyncImage(url: urlString.flatMap(URL.init(string:))) { image in
            image.resizable().scaledToFill()
        } placeholder: {
            ZStack {
                AuralPalette.elevated
                Image(systemName: "waveform")
                    .foregroundStyle(AuralPalette.coral)
            }
        }
        .frame(width: 54, height: 54)
        .clipShape(.rect(cornerRadius: 9))
        .accessibilityHidden(true)
    }
}

struct MiniPlayer: View {
    let song: Song
    let isPlaying: Bool
    let onExpand: () -> Void
    let onPlayPause: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onExpand) {
                HStack(spacing: 10) {
                    AlbumArtwork(artwork: song.artwork, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(song.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(song.artistName)
                            .font(.system(size: 11))
                            .foregroundStyle(AuralPalette.muted)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show now playing: \(song.title)")

            Spacer(minLength: 4)

            Button(action: onPlayPause) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Pause" : "Play")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 10)
        .padding(.bottom, 4)
    }
}
