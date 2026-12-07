import SwiftUI

struct NowPlayingView: View {
    let store: MusicStore
    let track: Track

    @Environment(\.dismiss) private var dismiss
    @State private var scrubValue: Double?
    @State private var showLyrics = false

    private var showLyricsToggle: Bool {
        showLyrics || store.isLoadingLyrics || store.lyrics != nil
    }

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
                HStack(spacing: 4) {
                    if showLyricsToggle {
                        Button {
                            withAnimation(.snappy) { showLyrics.toggle() }
                        } label: {
                            Image(systemName: showLyrics ? "music.note" : "text.bubble")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(showLyrics ? AuralPalette.coral : .white)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(showLyrics ? "Show artwork" : "Show lyrics")
                    }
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
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)

            Spacer(minLength: 26)

            if showLyrics {
                lyricsPanel
                    .padding(.horizontal, 34)
                    .frame(maxWidth: .infinity)
            } else {
                TrackArtworkImage(track: track, store: store, size: 300, cornerRadius: 28)
                    .shadow(color: .black.opacity(0.28), radius: 28, y: 18)
                    .padding(.horizontal, 34)
                    .frame(maxWidth: .infinity)
            }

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

            Spacer(minLength: 40)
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

    private var lyricsPanel: some View {
        Group {
            if store.isLoadingLyrics {
                VStack(spacing: 12) {
                    ProgressView().tint(AuralPalette.coral)
                    Text("Finding lyrics…")
                        .font(.system(size: 14))
                        .foregroundStyle(AuralPalette.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let lyrics = store.lyrics {
                switch lyrics {
                case .synced(let lines):
                    singleLineLyrics(lines)
                case .plain(let text):
                    ScrollView {
                        Text(text)
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white)
                            .lineSpacing(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(22)
                            .padding(.bottom, 24)
                    }
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "text.bubble")
                        .font(.system(size: 24))
                        .foregroundStyle(AuralPalette.muted)
                    Text("No lyrics found for this track")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 300, maxHeight: 360)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func singleLineLyrics(_ lines: [LyricLine]) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !store.isPlaying)) { context in
            let currentTime = liveTime(context.date)
            let activeIndex = lines.lastIndex(where: { $0.time <= currentTime + 0.05 })
            ZStack {
                if let activeIndex,
                   let line = lines.dropFirst(activeIndex).first {
                    fillLine(line, lines: lines, currentIndex: activeIndex, currentTime: currentTime)
                } else if let upcoming = lines.first(where: { $0.time > currentTime }) {
                    Text(upcoming.text)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(AuralPalette.muted.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.25), value: activeIndex)
        }
    }

    private func fillLine(_ line: LyricLine, lines: [LyricLine], currentIndex: Int, currentTime: Double) -> some View {
        let nextTime = lines.dropFirst(currentIndex + 1).first.map { $0.time } ?? store.trackDuration
        let span = max(nextTime - line.time, 0.5)
        let fill = min(max((currentTime - line.time) / span, 0), 1)
        return ZStack {
            Text(line.text)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(AuralPalette.muted.opacity(0.4))
            Text(line.text)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [AuralPalette.lightBlue, AuralPalette.paleBlue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .mask {
                    if fill >= 0.999 {
                        Rectangle().foregroundStyle(.white)
                    } else {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: max(fill - 0.05, 0)),
                                .init(color: .clear, location: fill)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
                }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 8)
    }

    private func liveTime(_ now: Date) -> Double {
        let anchor = store.progress * store.trackDuration
        guard store.isPlaying, store.trackDuration > 0 else { return anchor }
        return min(max(anchor + now.timeIntervalSince(store.playbackAnchorDate), 0), store.trackDuration)
    }

    @ViewBuilder
    private func lyricLine(_ line: LyricLine, lines: [LyricLine], currentTime: Double, activeIndex: Int?) -> some View {
        if line.id == activeIndex {
            let nextTime = lines.dropFirst(line.id + 1).first.map { $0.time } ?? store.trackDuration
            let span = max(nextTime - line.time, 0.5)
            let fill = min(max((currentTime - line.time) / span, 0), 1)
            ZStack(alignment: .leading) {
                Text(line.text)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(AuralPalette.muted.opacity(0.45))
                Text(line.text)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AuralPalette.lightBlue, AuralPalette.paleBlue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .mask {
                        if fill >= 0.999 {
                            Rectangle().foregroundStyle(.white)
                        } else {
                            LinearGradient(
                                stops: [
                                    .init(color: .white, location: max(fill - 0.05, 0)),
                                    .init(color: .clear, location: fill)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        }
                    }
            }
        } else {
            Text(line.text)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(
                    (activeIndex != nil && line.id < (activeIndex ?? -1))
                        ? AuralPalette.muted.opacity(0.35)
                        : AuralPalette.muted.opacity(0.55)
                )
                .lineSpacing(3)
        }
    }

    private func timeString(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
