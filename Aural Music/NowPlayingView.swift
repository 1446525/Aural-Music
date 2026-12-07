import SwiftUI

struct NowPlayingView: View {
    let store: MusicStore
    let track: Track

    @Environment(\.dismiss) private var dismiss
    @State private var scrubValue: Double?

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
                    Text("From your collection")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white)
                }
                Spacer()
                Button {
                    store.toggleFavorite(track)
                } label: {
                    Image(systemName: store.isFavorite(track) ? "heart.fill" : "heart")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(store.isFavorite(track) ? AuralPalette.coral : .white)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.isFavorite(track) ? "Remove from favorites" : "Add to favorites")
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)

            Spacer(minLength: 26)

            TrackArtwork(size: 300)
                .clipShape(.rect(cornerRadius: 28, style: .continuous))
                .shadow(color: .black.opacity(0.28), radius: 28, y: 18)
                .padding(.horizontal, 34)
                .frame(maxWidth: .infinity)

            Spacer(minLength: 30)

            VStack(alignment: .leading, spacing: 8) {
                Text(track.title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .tracking(-0.4)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(track.artist)
                    .font(.system(size: 16))
                    .foregroundStyle(AuralPalette.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)

            Spacer(minLength: 24)

            scrubber
                .padding(.horizontal, 28)
            timeLabels
                .padding(.horizontal, 28)

            Spacer(minLength: 20)

            HStack(spacing: 30) {
                Button {
                    store.skipToPrevious()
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
                    store.togglePlayback()
                } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 25, weight: .bold))
                        .foregroundStyle(AuralPalette.background)
                        .frame(width: 70, height: 70)
                        .background(.white, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.isPlaying ? "Pause" : "Play")

                Button {
                    store.skipToNext()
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

    private var scrubber: some View {
        Slider(
            value: Binding(
                get: { scrubValue ?? store.progress },
                set: { scrubValue = $0 }
            ),
            onEditingChanged: { editing in
                if !editing {
                    store.seek(to: scrubValue ?? store.progress)
                    scrubValue = nil
                }
            }
        )
        .tint(AuralPalette.coral)
        .accessibilityLabel("Playback position")
    }

    private var timeLabels: some View {
        HStack {
            Text(timeString((scrubValue ?? store.progress) * store.trackDuration))
            Spacer()
            Text(timeString(store.trackDuration))
        }
        .font(.system(size: 11, weight: .medium).monospacedDigit())
        .foregroundStyle(AuralPalette.muted)
        .padding(.top, 6)
    }

    private func timeString(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
