import SwiftUI

enum AuralPalette {
    static let background = Color(red: 0.035, green: 0.045, blue: 0.085)
    static let surface = Color(red: 0.085, green: 0.10, blue: 0.16)
    static let elevated = Color(red: 0.12, green: 0.14, blue: 0.21)
    static let coral = Color(red: 1.0, green: 0.38, blue: 0.31)
    static let muted = Color(red: 0.62, green: 0.66, blue: 0.75)
    static let lightBlue = Color(red: 0.30, green: 0.68, blue: 1.0)
    static let paleBlue = Color(red: 0.66, green: 0.87, blue: 1.0)
}

struct ConnectLibraryButton: View {
    let store: MusicStore

    var body: some View {
        Button {
            Task { await store.connect() }
        } label: {
            HStack(spacing: 10) {
                if store.isConnecting {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(store.isConnecting ? "Connecting…" : "Connect Library")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(AuralPalette.coral, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(store.isConnecting)
        .accessibilityHint("Streams your own MP3 collection from your private GitHub library")
    }
}

struct TrackArtwork: View {
    var size: CGFloat = 54

    var body: some View {
        ZStack {
            AuralPalette.elevated
            Image(systemName: "waveform")
                .font(.system(size: size * 0.34, weight: .medium))
                .foregroundStyle(AuralPalette.coral)
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size * 0.17))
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
                    Image(systemName: "waveform")
                        .font(.system(size: size * 0.3, weight: .medium))
                        .foregroundStyle(AuralPalette.coral)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: cornerRadius ?? size * 0.17, style: .continuous))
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
                        .font(.system(size: size * 0.3, weight: .medium))
                        .foregroundStyle(AuralPalette.coral)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: cornerRadius ?? size * 0.17, style: .continuous))
        .task(id: coverTrack?.id) {
            if let coverTrack {
                await store.loadArtwork(for: coverTrack)
            }
        }
        .accessibilityHidden(true)
    }
}

struct TrackRow: View {
    let store: MusicStore
    let track: Track
    let isFavorite: Bool
    let onPlay: () -> Void
    let onFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onPlay) {
                HStack(spacing: 12) {
                    TrackArtworkImage(track: track, store: store, size: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.title)
                            .font(.system(size: 15, weight: .semibold))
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

struct MiniPlayer: View {
    let store: MusicStore
    let track: Track
    let isPlaying: Bool
    let onExpand: () -> Void
    let onPlayPause: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onExpand) {
                HStack(spacing: 10) {
                    TrackArtworkImage(track: track, store: store, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(track.artist)
                            .font(.system(size: 11))
                            .foregroundStyle(AuralPalette.muted)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show now playing: \(track.title)")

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

struct EmptyCollectionCard: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 25, weight: .medium))
                .foregroundStyle(AuralPalette.coral)
                .frame(width: 58, height: 58)
                .background(AuralPalette.elevated, in: Circle())
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(AuralPalette.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 26)
        .padding(.vertical, 34)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
