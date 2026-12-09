import SwiftUI

struct ImportPlaylistView: View {
    let store: MusicStore

    @Environment(\.dismiss) private var dismiss
    @State private var link = ""

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.11, blue: 0.19),
                    AuralPalette.background
                ],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(.white.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back to Library")

                    Text("Import playlist")
                        .font(.system(size: 38, weight: .bold))
                        .tracking(-0.8)
                        .foregroundStyle(.white)
                        .padding(.top, 6)

                    linkField

                    Text("Paste a playlist link and Aural will add its songs to a playlist here.")
                        .font(.system(size: 15))
                        .foregroundStyle(AuralPalette.muted)
                        .lineSpacing(4)

                    importButton

                    if store.isImportingPlaylist {
                        VStack(alignment: .leading, spacing: 8) {
                            ProgressView(value: store.importProgress)
                                .tint(AuralPalette.coral)
                            Text("Reading songs… \(Int(store.importProgress * 100))%")
                                .font(.system(size: 12, weight: .medium).monospacedDigit())
                                .foregroundStyle(AuralPalette.muted)
                        }
                    } else if let playlist = store.lastImportedPlaylist {
                        importedCard(playlist)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 10)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var linkField: some View {
        HStack(spacing: 12) {
            Image(systemName: "link")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 30, height: 30)
                .background(.white.opacity(0.08), in: Circle())
            TextField("https://www.youtube.com/playlist?list…", text: $link)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { Task { await importLink() } }
        }
        .padding(.horizontal, 14)
        .frame(height: 58)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var importButton: some View {
        Button {
            Task { await importLink() }
        } label: {
            HStack(spacing: 10) {
                if store.isImportingPlaylist {
                    ProgressView().tint(.white)
                }
                Text(store.isImportingPlaylist ? "Importing…" : "Import")
                    .font(.system(size: 17, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(AuralPalette.coral, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(store.isImportingPlaylist || link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .opacity(store.isImportingPlaylist || link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.6 : 1)
        .accessibilityLabel("Import the playlist")
    }

    private func importedCard(_ playlist: Playlist) -> some View {
        let songs = store.songs(in: playlist)
        return HStack(spacing: 14) {
            Group {
                if let first = songs.first {
                    TrackArtworkImage(track: first, store: store, size: 92, cornerRadius: 14)
                } else {
                    ZStack {
                        AuralPalette.elevated
                        Image(systemName: "music.note.list")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundStyle(AuralPalette.coral)
                    }
                    .frame(width: 92, height: 92)
                    .clipShape(.rect(cornerRadius: 14, style: .continuous))
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(playlist.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text("\(store.lastImportedCount) songs imported")
                    .font(.system(size: 13))
                    .foregroundStyle(AuralPalette.muted)
            }

            Spacer(minLength: 8)

            Image(systemName: "checkmark")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(AuralPalette.coral, in: Circle())
        }
        .padding(14)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func importLink() async {
        await store.importPlaylist(fromLink: link)
    }
}
