import SwiftUI

struct ListenView: View {
    let store: MusicStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header

                if store.isConnected {
                    if store.tracks.isEmpty {
                        EmptyCollectionCard(
                            icon: "music.note",
                            title: "Your library is empty",
                            subtitle: "Upload MP3s to the music folder of the Aural-Music repo on GitHub and they'll appear here."
                        )
                    } else {
                        if !store.recentTracks.isEmpty {
                            recentSection
                        }

                        VStack(spacing: 10) {
                            ForEach(store.tracks) { track in
                                TrackRow(
                                    store: store,
                                    track: track,
                                    isFavorite: store.isFavorite(track),
                                    onPlay: { store.play(track, from: store.tracks) },
                                    onFavorite: { store.toggleFavorite(track) }
                                )
                            }
                        }
                    }
                } else {
                    connectCard
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 32)
        }
        .background(AuralPalette.background.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if !store.isConnected && store.tracks.isEmpty {
                await store.connect()
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recently played")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .tracking(-0.3)
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    withAnimation(.snappy) { store.clearRecents() }
                } label: {
                    Text("Clear")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AuralPalette.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear recently played")
            }

            VStack(spacing: 10) {
                ForEach(store.recentTracks) { track in
                    TrackRow(
                        store: store,
                        track: track,
                        isFavorite: store.isFavorite(track),
                        onPlay: { store.play(track, from: store.recentTracks) },
                        onFavorite: { store.toggleFavorite(track) }
                    )
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AURAL")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(3.2)
                .foregroundStyle(AuralPalette.coral)
            Text("Your music,\nat home.")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .tracking(-0.8)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            if store.isConnected && !store.tracks.isEmpty {
                Text("\(store.tracks.count) tracks · no ads")
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var connectCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: "waveform.path")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(AuralPalette.coral)
            Text("One library.\nZero ads.")
                .font(.system(size: 27, weight: .bold, design: .rounded))
                .tracking(-0.5)
                .foregroundStyle(.white)
            Text("Stream your own MP3 collection from your private GitHub library. No ads, no subscription.")
                .font(.system(size: 15))
                .foregroundStyle(AuralPalette.muted)
                .lineSpacing(4)
            ConnectLibraryButton(store: store)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
