import AVKit
import SwiftUI

struct NowPlayingView: View {
    let store: MusicStore
    let track: Track

    @Environment(\.dismiss) private var dismiss
    @State private var scrubValue: Double?
    @State private var showLyrics = false
    @State private var isShowingQueue = false
    @State private var isKaraokePresented = false
    @State private var artistSheet: ArtistName?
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
            topBar

            ScrollView {
                VStack(spacing: 0) {
                    if showLyrics {
                        lyricsPanel
                            .padding(.horizontal, 16)
                            .padding(.top, 8)
                    } else if store.isVideoMode, store.currentTrackHasVideo {
                        videoStage
                            .padding(.horizontal, 16)
                            .padding(.top, 8)
                    } else {
                        TrackArtworkImage(track: track, store: store, size: 260, cornerRadius: 10)
                            .shadow(color: .black.opacity(0.4), radius: 30, y: 16)
                            .padding(.horizontal, 56)
                            .padding(.top, 12)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(track.title)
                            .font(.system(size: 22, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Button {
                            artistSheet = ArtistName(name: track.artist)
                        } label: {
                            Text(track.artist)
                                .font(.system(size: 15))
                                .foregroundStyle(AuralPalette.muted)
                                .lineLimit(1)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Open \(track.artist)")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 26)

                    scrubber
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                    timeLabels
                        .padding(.horizontal, 20)

                    if let resumePosition = store.longTrackResumePosition {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Resumed at \(timeString(resumePosition))")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AuralPalette.muted)
                            Button {
                                store.restartLongTrackFromBeginning()
                            } label: {
                                Label("Restart from beginning", systemImage: "backward.end.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(AuralPalette.coral)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Starts this track again from the beginning.")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                    }

                    transportControls
                        .padding(.top, 10)

                    secondaryControls
                        .padding(.horizontal, 24)
                        .padding(.top, 6)

                    if store.isRadioOn {
                        radioBadge
                            .padding(.top, 6)
                    }
                }
                .padding(.bottom, 18)
            }
            .scrollIndicators(.hidden)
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
        .sheet(isPresented: $isShowingQueue) {
            QueueView(store: store)
        }
        .fullScreenCover(isPresented: $isKaraokePresented) {
            KaraokeView(store: store, track: track)
        }
        .sheet(item: $artistSheet) { artist in
            NavigationStack {
                ArtistView(store: store, artistName: artist.name)
            }
            .preferredColorScheme(.dark)
        }
    }

    private var topBar: some View {
        HStack(spacing: 6) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close player")

            Spacer()

            Text("NOW PLAYING")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(AuralPalette.muted)

            Spacer()

            HStack(spacing: 0) {
                if store.currentTrackHasVideo {
                    Button {
                        store.toggleVideoMode()
                    } label: {
                        Image(systemName: store.isVideoMode ? "music.note" : "play.rectangle")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(store.isVideoMode ? AuralPalette.coral : .white)
                            .frame(width: 40, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(store.isVideoMode ? "Listen to audio only" : "Watch the video")
                }

                if showLyricsToggle {
                    Button {
                        withAnimation(.snappy) { showLyrics.toggle() }
                    } label: {
                        Image(systemName: showLyrics ? "music.note" : "text.bubble")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(showLyrics ? AuralPalette.coral : .white)
                            .frame(width: 40, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(showLyrics ? "Show artwork" : "Show lyrics")
                }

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
                    Button {
                        store.toggleFavorite(track)
                    } label: {
                        Label(
                            store.isFavorite(track) ? "Remove from favorites" : "Add to favorites",
                            systemImage: store.isFavorite(track) ? "heart.fill" : "heart"
                        )
                    }
                    Divider()
                    Button {
                        isShowingQueue = true
                    } label: {
                        Label("Queue", systemImage: "list.bullet")
                    }
                    Menu {
                        Button("15 minutes") { store.startSleepTimer(minutes: 15) }
                        Button("30 minutes") { store.startSleepTimer(minutes: 30) }
                        Button("45 minutes") { store.startSleepTimer(minutes: 45) }
                        Button("60 minutes") { store.startSleepTimer(minutes: 60) }
                        if store.sleepTimerEnd != nil {
                            Divider()
                            Button("Cancel sleep timer", role: .destructive) {
                                store.cancelSleepTimer()
                            }
                        }
                    } label: {
                        Label("Sleep timer", systemImage: "moon.zzz")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Track options")
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
    }

    private var transportControls: some View {
        HStack(spacing: 26) {
            Button {
                store.skipToPrevious()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Previous track")

            Button {
                store.togglePlayback()
            } label: {
                Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(AuralPalette.background)
                    .frame(width: 72, height: 72)
                    .background(.white, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(store.isPlaying ? "Pause" : "Play")

            Button {
                store.skipToNext()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Next track")
        }
    }

    private var speedBinding: Binding<Double> {
        Binding(
            get: { store.playbackSpeed },
            set: { store.setPlaybackSpeed($0) }
        )
    }

    private var crossfadeBinding: Binding<Int> {
        Binding(
            get: { store.crossfadeDuration },
            set: { store.setCrossfadeDuration($0) }
        )
    }

    private var speedOptions: [Double] {
        [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
    }

    private func speedLabel(_ speed: Double) -> String {
        speed == 1 ? "1×" : "\(String(format: "%g", speed))×"
    }

    private var secondaryControls: some View {
        HStack(spacing: 0) {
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

            Spacer()

            Button {
                store.toggleFavorite(track)
            } label: {
                Image(systemName: store.isFavorite(track) ? "heart.fill" : "heart")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(store.isFavorite(track) ? AuralPalette.coral : AuralPalette.muted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(store.isFavorite(track) ? "Remove from favorites" : "Add to favorites")

            Spacer()

            Menu {
                Picker("Playback speed", selection: speedBinding) {
                    ForEach(speedOptions, id: \.self) { speed in
                        Text(speedLabel(speed)).tag(speed)
                    }
                }
            } label: {
                Text(speedLabel(store.playbackSpeed))
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(store.playbackSpeed == 1 ? AuralPalette.muted : AuralPalette.coral)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Playback speed")

            Spacer()

            Menu {
                Picker("Crossfade", selection: crossfadeBinding) {
                    Text("Off").tag(0)
                    ForEach(1...12, id: \.self) { seconds in
                        Text("\(seconds) seconds").tag(seconds)
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                    Text(store.crossfadeDuration == 0 ? "Off" : "\(store.crossfadeDuration)s")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                }
                .foregroundStyle(store.crossfadeDuration == 0 ? AuralPalette.muted : AuralPalette.coral)
                .frame(minWidth: 48)
                .frame(height: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Crossfade")
            .accessibilityValue(store.crossfadeDuration == 0 ? "Off" : "\(store.crossfadeDuration) seconds")

            Spacer()

            Button {
                isShowingQueue = true
            } label: {
                Image(systemName: "list.bullet")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AuralPalette.muted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show queue")

            Spacer()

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
    }

    @ViewBuilder
    private var ambientBackdrop: some View {
        if let image = store.artwork(for: track) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .blur(radius: 60, opaque: true)
                .opacity(showLyrics ? 0.5 : 0.28)
                .overlay(
                    LinearGradient(
                        colors: [AuralPalette.background.opacity(0.55), AuralPalette.background],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .transition(.opacity)
        }
    }

    private var radioBadge: some View {
        Button {
            store.stopRadio()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AuralPalette.coral)
                Text("Radio")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("Stop")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AuralPalette.coral)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.white.opacity(0.08), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Radio is on. Stop the radio.")
    }

    private var videoStage: some View {
        VideoPlayer(player: store.player)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .overlay {
                if store.isVideoLoading {
                    Rectangle()
                        .fill(.black)
                        .overlay(ProgressView().tint(.white))
                        .allowsHitTesting(false)
                }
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
        HStack(spacing: 8) {
            Text(timeString((scrubValue ?? store.progress) * store.trackDuration))
            Spacer()
            if let end = store.sleepTimerEnd {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let remaining = max(end.timeIntervalSince(context.date), 0)
                    Label(timeString(remaining), systemImage: "moon.zzz.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(AuralPalette.coral)
                }
                Spacer()
            }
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
        .overlay(alignment: .topTrailing) {
            if store.lyrics != nil {
                Button {
                    isKaraokePresented = true
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 32, height: 32)
                        .background(.white.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open karaoke")
                .padding(10)
            }
        }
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
