import SwiftUI

struct KaraokeView: View {
    let store: MusicStore
    let track: Track

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            backdrop
            VStack(spacing: 0) {
                topBar
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !store.isPlaying)) { context in
                    let currentTime = liveTime(context.date)
                    VStack(spacing: 0) {
                        Spacer(minLength: 12)
                        lyricStage(currentTime: currentTime)
                        Spacer(minLength: 12)
                        bottomControls(currentTime: currentTime)
                    }
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var backdrop: some View {
        Group {
            if let image = store.artwork(for: track) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                AuralPalette.background
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .blur(radius: 55, opaque: true)
        .overlay(
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.10, blue: 0.22).opacity(0.30),
                    Color.black.opacity(0.74)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .ignoresSafeArea()
        .task(id: track.id) {
            await store.loadArtwork(for: track)
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Group {
                if let image = store.artwork(for: track) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        AuralPalette.elevated
                        Image(systemName: "waveform")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(AuralPalette.coral)
                    }
                }
            }
            .frame(width: 54, height: 54)
            .clipShape(.rect(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(track.artist)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.16), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close karaoke")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    @ViewBuilder
    private func lyricStage(currentTime: Double) -> some View {
        switch store.lyrics {
        case .some(.synced(let lines)):
            karaokeLines(lines, currentTime: currentTime)
        case .some(.plain(let text)):
            ScrollView {
                Text(text)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineSpacing(10)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(24)
            }
            .scrollIndicators(.hidden)
        case .none:
            if store.isLoadingLyrics {
                VStack(spacing: 12) {
                    ProgressView().tint(AuralPalette.paleBlue)
                    Text("Finding lyrics…")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "text.bubble")
                        .font(.system(size: 24))
                        .foregroundStyle(.white.opacity(0.5))
                    Text("No lyrics found for this track")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.8))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func karaokeLines(_ lines: [LyricLine], currentTime: Double) -> some View {
        let activeIndex = lines.lastIndex(where: { $0.time <= currentTime + 0.05 })
        return VStack(spacing: 24) {
            if let activeIndex, lines.indices.contains(activeIndex) {
                karaokeFill(lines[activeIndex], lines: lines, currentIndex: activeIndex, currentTime: currentTime)

                ForEach(lines.dropFirst(activeIndex + 1).prefix(2)) { line in
                    Text(line.text)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.28))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 26)
                }
            } else if let upcoming = lines.first(where: { $0.time > currentTime }) {
                Text(upcoming.text)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.28))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 26)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.25), value: activeIndex)
    }

    private func karaokeFill(_ line: LyricLine, lines: [LyricLine], currentIndex: Int, currentTime: Double) -> some View {
        let nextTime = lines.dropFirst(currentIndex + 1).first.map { $0.time } ?? store.trackDuration
        let span = max(nextTime - line.time, 0.5)
        let fill = min(max((currentTime - line.time) / span, 0), 1)
        return ZStack(alignment: .leading) {
            Text(line.text)
                .foregroundStyle(.white)
            Text(line.text)
                .foregroundStyle(AuralPalette.coral)
                .mask {
                    if fill >= 0.999 {
                        Rectangle().foregroundStyle(.white)
                    } else {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: max(fill - 0.03, 0)),
                                .init(color: .clear, location: fill)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
                }
        }
        .font(.system(size: 30, weight: .bold, design: .rounded))
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
    }

    private func bottomControls(currentTime: Double) -> some View {
        VStack(spacing: 12) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.18))
                        .frame(height: 4)
                    Capsule()
                        .fill(AuralPalette.coral)
                        .frame(
                            width: max(geo.size.width * (store.trackDuration > 0 ? currentTime / store.trackDuration : 0), 4),
                            height: 4
                        )
                }
                .frame(height: 4)
            }
            .frame(height: 4)
            .accessibilityLabel("Playback position")

            HStack {
                Text(timeString(currentTime))
                Spacer()
                Text(timeString(max(store.trackDuration - currentTime, 0)))
            }
            .font(.system(size: 12, weight: .medium).monospacedDigit())
            .foregroundStyle(.white.opacity(0.65))

            HStack(spacing: 26) {
                Spacer()

                Button {
                    store.togglePlayback()
                } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 72)
                        .background(.white.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.isPlaying ? "Pause" : "Play")

                Button {
                    store.skipToNext()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Next track")

                Spacer()
            }
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 22)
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
