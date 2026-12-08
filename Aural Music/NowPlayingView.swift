import SwiftUI

struct NowPlayingView: View {
    let store: MusicStore
    let track: Track

    @Environment(\.dismiss) private var dismiss
    @State private var scrubValue: Double?
    @State private var showLyrics = false
    @Namespace private var lyricsNamespace

    private var showLyricsToggle: Bool {
        showLyrics || store.isLoadingLyrics || store.lyrics != nil
    }

    private var repeatAccessibilityLabel: String {
        switch store.repeatMode {
        case .off: "Turn repeat all on"
        case .all: "Turn repeat one on"
        case .one: "Turn repeat off"
        }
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

            HStack(spacing: 60) {
                Button {
                    withAnimation(.snappy) { store.toggleShuffle() }
                } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(store.isShuffled ? AuralPalette.coral : AuralPalette.muted)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.isShuffled ? "Turn shuffle off" : "Turn shuffle on")
                .accessibilityAddTraits(store.isShuffled ? .isSelected : [])

                Button {
                    withAnimation(.snappy) { store.cycleRepeatMode() }
                } label: {
                    Image(systemName: store.repeatMode == .one ? "repeat.1" : "repeat")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(store.repeatMode == .off ? AuralPalette.muted : AuralPalette.coral)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(repeatAccessibilityLabel)
                .accessibilityAddTraits(store.repeatMode == .off ? [] : .isSelected)
            }
            .padding(.top, 14)

            Spacer(minLength: 20)
        }
        .background {
            ZStack {
                AuralPalette.background
                ambientBackdrop
            }
            .ignoresSafeArea()
        }
        .presentationDragIndicator(.visible)
        .task(id: track.id) {
            await store.loadArtwork(for: track)
        }
    }

    @ViewBuilder
    private var ambientBackdrop: some View {
        if showLyrics, let image = store.artwork(for: track) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .blur(radius: 72, opaque: true)
                .opacity(0.5)
                .overlay(AuralPalette.background.opacity(0.45))
                .transition(.opacity)
        }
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
        GlassEffectContainer(spacing: 22) {
            Group {
                if store.isLoadingLyrics {
                    VStack(spacing: 12) {
                        ProgressView().tint(AuralPalette.paleBlue)
                        Text("Finding lyrics…")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.72))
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
                                .padding(24)
                                .padding(.bottom, 24)
                        }
                        .scrollIndicators(.hidden)
                    }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "text.bubble")
                            .font(.system(size: 24))
                            .foregroundStyle(.white.opacity(0.55))
                        Text("No lyrics found for this track")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 300, maxHeight: 360)
            .glassEffect(
                .regular.tint(AuralPalette.lightBlue.opacity(0.14)),
                in: RoundedRectangle(cornerRadius: 34, style: .continuous)
            )
        }
        .shadow(color: .black.opacity(0.25), radius: 30, y: 18)
    }

    private func singleLineLyrics(_ lines: [LyricLine]) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !store.isPlaying)) { context in
            let currentTime = liveTime(context.date)
            let activeIndex = lines.lastIndex(where: { $0.time <= currentTime + 0.05 })
            VStack(spacing: 16) {
                if let activeIndex, lines.indices.contains(activeIndex) {
                    fillLine(lines[activeIndex], lines: lines, currentIndex: activeIndex, currentTime: currentTime)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 16)
                        .glassEffect(
                            .regular.tint(.white.opacity(0.10)),
                            in: Capsule()
                        )
                        .glassEffectID("activeLine", in: lyricsNamespace)
                } else if let upcoming = lines.first(where: { $0.time > currentTime }) {
                    Text(upcoming.text)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.3), value: activeIndex)
        }
    }

    private func fillLine(_ line: LyricLine, lines: [LyricLine], currentIndex: Int, currentTime: Double) -> some View {
        let nextTime = lines.dropFirst(currentIndex + 1).first.map { $0.time } ?? store.trackDuration
        let span = max(nextTime - line.time, 0.5)
        let fill = min(max((currentTime - line.time) / span, 0), 1)
        return ZStack {
            Text(line.text)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.34))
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
                .shadow(color: AuralPalette.lightBlue.opacity(0.45), radius: 14)
        }
        .multilineTextAlignment(.center)
    }

    private func liveTime(_ now: Date) -> Double {
        let anchor = store.progress * store.trackDuration
        guard store.isPlaying, store.trackDuration > 0 else { return anchor }
        return min(max(anchor + now.timeIntervalSince(store.playbackAnchorDate), 0), store.trackDuration)
    }

    private func timeString(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
