import SwiftUI

struct ListenView: View {
    let store: MusicStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                header

                if store.isConnected {
                    connectedContent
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

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                Text("AURAL")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(3.2)
                    .foregroundStyle(AuralPalette.coral)
                Text("Your music,\nat home.")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .tracking(-0.8)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Image(systemName: "waveform")
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(AuralPalette.coral)
                .frame(width: 54, height: 54)
                .background(AuralPalette.surface, in: Circle())
                .accessibilityHidden(true)
        }
    }

    private var connectCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(AuralPalette.surface)
                Circle()
                    .fill(AuralPalette.coral.opacity(0.13))
                    .frame(width: 190, height: 190)
                    .blur(radius: 1)
                    .offset(x: 210, y: 50)
                    .clipped()
                VStack(alignment: .leading, spacing: 15) {
                    Image(systemName: "waveform.path")
                        .font(.system(size: 31, weight: .medium))
                        .foregroundStyle(AuralPalette.coral)
                    Text("One library.\nZero ads.")
                        .font(.system(size: 29, weight: .bold, design: .rounded))
                        .tracking(-0.5)
                        .foregroundStyle(.white)
                    Text("Stream your own MP3 collection from your private GitHub library, with search, favorites, and a simple player. No ads, no subscription.")
                        .font(.system(size: 15))
                        .foregroundStyle(AuralPalette.muted)
                        .lineSpacing(4)
                }
                .padding(24)
            }
            .frame(minHeight: 250)
            .clipShape(.rect(cornerRadius: 26))

            ConnectLibraryButton(store: store)

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(AuralPalette.coral)
                Text("Aural has no ads. Your music streams from your own private library, on your terms.")
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)
        }
    }

    private var connectedContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                Text("LIBRARY CONNECTED")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(AuralPalette.muted)
            }

            HStack(spacing: 12) {
                Image(systemName: "cloud.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(AuralPalette.coral)
                    .frame(width: 48, height: 48)
                    .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 15))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Made for your ears")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(store.tracks.isEmpty ? "Your library is empty — add MP3s to the music folder" : "\(store.tracks.count) tracks ready to play")
                        .font(.system(size: 12))
                        .foregroundStyle(AuralPalette.muted)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            if !store.favorites.isEmpty {
                sectionHeading("Your favorites", detail: "\(store.favorites.count)")
                VStack(spacing: 10) {
                    ForEach(Array(store.favorites.prefix(4))) { track in
                        TrackRow(
                            track: track,
                            isFavorite: true,
                            onPlay: { store.play(track, from: store.favorites) },
                            onFavorite: { store.toggleFavorite(track) }
                        )
                    }
                }
            }

            sectionHeading("From your library", detail: "\(store.tracks.count) tracks")
            if store.tracks.isEmpty {
                EmptyCollectionCard(
                    icon: "music.note",
                    title: "No tracks yet",
                    subtitle: "Upload audio files to the music folder of the Aural-Music repo on GitHub, then connect again."
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(store.tracks.prefix(10))) { track in
                        TrackRow(
                            track: track,
                            isFavorite: store.isFavorite(track),
                            onPlay: { store.play(track, from: store.tracks) },
                            onFavorite: { store.toggleFavorite(track) }
                        )
                    }
                }
            }
        }
    }

    private func sectionHeading(_ title: String, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            Text(detail)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AuralPalette.muted)
        }
        .padding(.top, 4)
    }
}
