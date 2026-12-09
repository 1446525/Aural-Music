import SwiftUI

struct QueueView: View {
    let store: MusicStore

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let current = store.currentTrack {
                    Section {
                        HStack(spacing: 12) {
                            TrackArtworkImage(track: current, store: store, size: 48, cornerRadius: 6)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(current.title)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(AuralPalette.coral)
                                    .lineLimit(1)
                                Text(current.artist)
                                    .font(.system(size: 13))
                                    .foregroundStyle(AuralPalette.muted)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: store.isPlaying ? "waveform" : "pause.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AuralPalette.muted)
                        }
                        .padding(.vertical, 2)
                        .listRowBackground(AuralPalette.surface)
                    } header: {
                        Text("Now playing")
                    }

                    Section {
                        if store.upNext.isEmpty {
                            Text("Nothing up next. Play next or add to queue from any song's menu.")
                                .font(.system(size: 13))
                                .foregroundStyle(AuralPalette.muted)
                                .listRowBackground(AuralPalette.surface)
                        } else {
                            ForEach(Array(store.upNext.enumerated()), id: \.element.id) { index, track in
                                Button {
                                    store.jumpToQueueItem(track)
                                } label: {
                                    HStack(spacing: 12) {
                                        TrackArtworkImage(track: track, store: store, size: 44, cornerRadius: 6)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(track.title)
                                                .font(.system(size: 15, weight: .medium))
                                                .foregroundStyle(.white)
                                                .lineLimit(1)
                                            Text(track.artist)
                                                .font(.system(size: 13))
                                                .foregroundStyle(AuralPalette.muted)
                                                .lineLimit(1)
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .listRowBackground(AuralPalette.surface)
                                .accessibilityLabel("Play \(track.title) next")
                            }
                            .onDelete { offsets in
                                store.removeUpNext(at: offsets)
                            }
                            .onMove { source, destination in
                                store.moveUpNext(from: source, to: destination)
                            }
                        }
                    } header: {
                        Text("Up next")
                    }
                } else {
                    Section {
                        Text("Nothing is playing right now.")
                            .font(.system(size: 13))
                            .foregroundStyle(AuralPalette.muted)
                            .listRowBackground(AuralPalette.surface)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AuralPalette.background)
            .navigationTitle("Queue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(AuralPalette.coral)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
