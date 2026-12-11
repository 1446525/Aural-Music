import SwiftUI

struct StatsView: View {
    let store: MusicStore

    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingReset = false

    var body: some View {
        ZStack {
            AuralPalette.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    topBar

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your listening")
                            .font(.system(size: 34, weight: .bold))
                            .tracking(-0.6)
                            .foregroundStyle(.white)
                        Text("All time · \(totalTimeText)")
                            .font(.system(size: 16))
                            .foregroundStyle(AuralPalette.muted)
                    }

                    weeklyRecapCard
                    weekCard
                    topArtistsCard
                    mostPlayedCard

                    Button {
                        isConfirmingReset = true
                    } label: {
                        Text("Reset stats")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AuralPalette.coral)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reset listening stats")
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .alert("Reset your listening stats?", isPresented: $isConfirmingReset) {
            Button("Reset", role: .destructive) { store.resetListeningStats() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears your listening time, the last seven days and play counts. Your library and downloads stay.")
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
                Button(role: .destructive) {
                    isConfirmingReset = true
                } label: {
                    Label("Reset stats", systemImage: "arrow.counterclockwise")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .accessibilityLabel("Stats options")
        }
        .padding(.top, 6)
    }

    private var weeklyRecapCard: some View {
        let recap = store.weeklyListeningRecap
        let thisWeekMinutes = Int((recap.currentWeekSeconds / 60).rounded())
        let lastWeekMinutes = Int((recap.previousWeekSeconds / 60).rounded())
        let difference = thisWeekMinutes - lastWeekMinutes

        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AuralPalette.coral)
                Text("Weekly recap")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
            }

            recapRow(
                symbol: "person.fill",
                label: "Top artist",
                value: recap.topArtist ?? "No artist data yet"
            )
            recapRow(
                symbol: "music.note",
                label: "Top song",
                value: recap.topSong?.title ?? "No song data yet",
                detail: recap.topSong?.artist
            )

            Rectangle()
                .fill(AuralPalette.elevated)
                .frame(height: 1)

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("THIS WEEK")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(AuralPalette.muted)
                    Text("\(thisWeekMinutes) min")
                        .font(.system(size: 22, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("LAST WEEK")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(AuralPalette.muted)
                    Text("\(lastWeekMinutes) min")
                        .font(.system(size: 22, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                }
            }

            Text(
                difference > 0
                    ? "\(difference) min more than last week"
                    : difference < 0
                        ? "\(-difference) min less than last week"
                        : "Same total as last week"
            )
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(AuralPalette.muted)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func recapRow(symbol: String, label: String, value: String, detail: String? = nil) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AuralPalette.coral)
                .frame(width: 36, height: 36)
                .background(AuralPalette.elevated, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(label.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(AuralPalette.muted)
                Text(value)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if let detail {
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundStyle(AuralPalette.muted)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var weekCard: some View {
        let days = store.lastSevenDays
        let peak = max(days.map(\.seconds).max() ?? 0, 1)
        return HStack(alignment: .bottom, spacing: 10) {
            ForEach(days) { day in
                let isToday = Calendar.current.isDateInToday(day.date)
                VStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: isToday
                                    ? [AuralPalette.coral, AuralPalette.coral.opacity(0.7)]
                                    : [AuralPalette.coral.opacity(0.55), AuralPalette.coral.opacity(0.42)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 26, height: max(8, 92 * day.seconds / peak))
                        .shadow(color: isToday ? AuralPalette.coral.opacity(0.5) : .clear, radius: 12)
                    Text(weekdayLetter(day.date))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isToday ? .white : AuralPalette.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.top, 24)
        .padding(.bottom, 14)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder
    private var topArtistsCard: some View {
        let artists = store.topArtistStats
        VStack(alignment: .leading, spacing: 14) {
            Text("Top artists")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            if artists.isEmpty {
                Text("Play a few songs and your top artists appear here.")
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
            } else {
                ForEach(artists) { artist in
                    HStack(spacing: 12) {
                        ArtistArtworkView(store: store, artistName: artist.name, size: 44)
                        VStack(alignment: .leading, spacing: 7) {
                            Text(artist.name)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(AuralPalette.elevated)
                                    Capsule()
                                        .fill(AuralPalette.coral)
                                        .frame(width: proxy.size.width * barFraction(artist))
                                }
                            }
                            .frame(height: 4)
                        }
                        Text(percentText(artist.share))
                            .font(.system(size: 13).monospacedDigit())
                            .foregroundStyle(AuralPalette.muted)
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder
    private var mostPlayedCard: some View {
        let songs = store.mostPlayedSongs
        VStack(alignment: .leading, spacing: 14) {
            Text("Most played")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            if songs.isEmpty {
                Text("Your most played songs appear here once you listen.")
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
            } else {
                ForEach(songs) { song in
                    HStack(spacing: 12) {
                        TrackArtworkImage(track: song.track, store: store, size: 44, cornerRadius: 6)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(song.track.title)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(song.track.artist)
                                .font(.system(size: 13))
                                .foregroundStyle(AuralPalette.muted)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Text("\(song.plays) plays")
                            .font(.system(size: 13).monospacedDigit())
                            .foregroundStyle(AuralPalette.muted)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var totalTimeText: String {
        let seconds = store.totalListenedSeconds
        guard seconds >= 60 else { return "less than a minute" }
        let minutes = max(Int((seconds / 60).rounded()), 1)
        guard minutes >= 60 else { return "\(minutes) min" }
        return "\(minutes / 60) h \(minutes % 60) min"
    }

    private func barFraction(_ artist: ArtistStat) -> CGFloat {
        let peak = store.topArtistStats.map(\.share).max() ?? 0
        guard peak > 0 else { return 0 }
        return CGFloat(max(artist.share / peak, 0.04))
    }

    private func percentText(_ share: Double) -> String {
        "\(Int((share * 100).rounded()))%"
    }

    private func weekdayLetter(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEEEE"
        return formatter.string(from: date).uppercased()
    }
}

struct ArtistArtworkView: View {
    let store: MusicStore
    let artistName: String
    var size: CGFloat

    var body: some View {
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
                        .font(.system(size: size * 0.36, weight: .medium))
                        .foregroundStyle(AuralPalette.muted)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .task(id: artistName) {
            if let track = store.artworkTrack(for: artistName) {
                await store.loadArtwork(for: track)
            }
        }
        .accessibilityHidden(true)
    }
}
