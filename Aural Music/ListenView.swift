import MusicKit
import SwiftUI

struct ListenView: View {
    let store: MusicStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                header

                if store.isAuthorized {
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
            if store.isAuthorized && store.featuredSongs.isEmpty {
                await store.refreshSubscription()
                await store.loadFeaturedSongs()
                await store.loadLibrary()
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
                    Text("Bring your Apple Music library into a calmer listening space, with search, favorites, and a simple player.")
                        .font(.system(size: 15))
                        .foregroundStyle(AuralPalette.muted)
                        .lineSpacing(4)
                }
                .padding(24)
            }
            .frame(minHeight: 250)
            .clipShape(.rect(cornerRadius: 26))

            ConnectAppleMusicButton(store: store)

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(AuralPalette.coral)
                Text("Aural has no ads. Apple Music subscription required for full-track playback.")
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
                Text("APPLE MUSIC CONNECTED")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(AuralPalette.muted)
            }

            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(AuralPalette.coral)
                    .frame(width: 48, height: 48)
                    .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 15))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Made for your ears")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(store.canPlayCatalogContent ? "Ready when you are" : "Explore freely · subscription needed to play")
                        .font(.system(size: 12))
                        .foregroundStyle(AuralPalette.muted)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            if !store.librarySongs.isEmpty {
                sectionHeading("From your library", detail: "\(store.librarySongs.count) tracks")
                VStack(spacing: 10) {
                    ForEach(Array(store.librarySongs.prefix(6))) { song in
                        SongRow(
                            song: song,
                            isFavorite: store.isFavorite(song),
                            onPlay: { Task { await store.play(song, from: store.librarySongs) } },
                            onFavorite: { store.toggleFavorite(song) }
                        )
                    }
                }
            }

            sectionHeading("On the charts", detail: "Apple Music")
            if store.featuredSongs.isEmpty {
                VStack(spacing: 12) {
                    ProgressView().tint(AuralPalette.coral)
                    Text("Finding something good…")
                        .font(.system(size: 14))
                        .foregroundStyle(AuralPalette.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 34)
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(store.featuredSongs.prefix(8))) { song in
                        SongRow(
                            song: song,
                            isFavorite: store.isFavorite(song),
                            onPlay: { Task { await store.play(song, from: store.featuredSongs) } },
                            onFavorite: { store.toggleFavorite(song) }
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
