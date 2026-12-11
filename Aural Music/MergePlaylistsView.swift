import SwiftUI

struct MergePlaylistsView: View {
    let store: MusicStore

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isNameFieldFocused: Bool
    @State private var playlistName = ""
    @State private var selectedPlaylistIDs: [Playlist.ID] = []

    private var canMerge: Bool {
        selectedPlaylistIDs.count >= 2
            && !playlistName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var orderedPlaylists: [Playlist] {
        store.playlists.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Tap playlists in the order you want their songs combined. Duplicates are skipped, and the original playlists stay unchanged.")
                        .font(.system(size: 14))
                        .foregroundStyle(AuralPalette.muted)
                        .lineSpacing(4)

                    nameField

                    HStack(alignment: .firstTextBaseline) {
                        Text("Choose playlists")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(selectedPlaylistIDs.count) selected")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AuralPalette.muted)
                    }

                    VStack(spacing: 8) {
                        ForEach(orderedPlaylists) { playlist in
                            playlistRow(playlist)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(AuralPalette.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                mergeButton
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 12)
                    .background(AuralPalette.background)
            }
            .navigationTitle("Merge playlists")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(AuralPalette.muted)
                }
            }
            .preferredColorScheme(.dark)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var nameField: some View {
        HStack(spacing: 12) {
            Image(systemName: "music.note.list")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AuralPalette.coral)
                .frame(width: 32, height: 32)
                .background(AuralPalette.coral.opacity(0.12), in: Circle())

            TextField("New playlist name", text: $playlistName)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isNameFieldFocused)
                .onSubmit(merge)
        }
        .padding(.horizontal, 16)
        .frame(height: 58)
        .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func playlistRow(_ playlist: Playlist) -> some View {
        let songs = store.songs(in: playlist)
        let rank = selectedPlaylistIDs.firstIndex(of: playlist.id).map { $0 + 1 }

        return Button {
            withAnimation(.snappy) {
                if let index = selectedPlaylistIDs.firstIndex(of: playlist.id) {
                    selectedPlaylistIDs.remove(at: index)
                } else {
                    selectedPlaylistIDs.append(playlist.id)
                }
            }
        } label: {
            HStack(spacing: 12) {
                PlaylistArtworkView(store: store, tracks: songs, size: 48, cornerRadius: 8)

                VStack(alignment: .leading, spacing: 4) {
                    Text(playlist.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(songs.count == 1 ? "1 song" : "\(songs.count) songs")
                        .font(.system(size: 13))
                        .foregroundStyle(AuralPalette.muted)
                }

                Spacer(minLength: 8)

                Group {
                    if let rank {
                        Text("\(rank)")
                            .font(.system(size: 13, weight: .bold).monospacedDigit())
                            .foregroundStyle(.white)
                            .background(AuralPalette.coral, in: Circle())
                    } else {
                        Image(systemName: "circle")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(AuralPalette.muted.opacity(0.7))
                    }
                }
                .frame(width: 32, height: 32)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AuralPalette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(playlist.name), \(songs.count) songs\(rank.map { ", merge order \($0)" } ?? "")")
        .accessibilityAddTraits(rank == nil ? [] : .isSelected)
    }

    private var mergeButton: some View {
        Button(action: merge) {
            Text("Create merged playlist")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(AuralPalette.coral, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!canMerge)
        .opacity(canMerge ? 1 : 0.55)
    }

    private func merge() {
        guard canMerge,
              store.mergePlaylists(selectedPlaylistIDs, named: playlistName) != nil else { return }
        isNameFieldFocused = false
        dismiss()
    }
}
