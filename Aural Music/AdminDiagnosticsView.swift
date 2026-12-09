import SwiftUI

struct AdminDiagnosticsAccessView: View {
    let store: MusicStore
    @State private var code = ""
    @State private var isUnlocked = false
    @State private var showInvalidCode = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section("Admin access") {
                SecureField("4-digit code", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .onSubmit(unlock)

                Button("Unlock diagnostics", action: unlock)
                    .disabled(code.isEmpty)
            }

            Section {
                Label("Casual in-app gate only", systemImage: "exclamationmark.shield")
                    .font(.subheadline.weight(.semibold))
                Text("This code only hides the diagnostics screen. It is not secure authentication, and the saved diagnostics are not encrypted.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("Provider answers and verification results are recorded. Private chain-of-thought is not available.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Admin diagnostics")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
            }
        }
        .navigationDestination(isPresented: $isUnlocked) {
            AdminDiagnosticsDashboard(store: store)
        }
        .alert("Incorrect code", isPresented: $showInvalidCode) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Check the code and try again.")
        }
    }

    private func unlock() {
        guard code == "7462" else {
            code = ""
            showInvalidCode = true
            return
        }
        isUnlocked = true
    }
}

private struct AdminDiagnosticsDashboard: View {
    let store: MusicStore
    @State private var isRerunning = false
    @State private var isConfirmingClear = false

    private var latestEntries: [AIDiagnosticEntry] {
        store.aiDiagnostics.sorted { $0.recordedAt > $1.recordedAt }
    }

    var body: some View {
        List {
            Section {
                statusRow("Groq", configured: store.isGroqConfigured)
                LabeledContent("Groq model", value: MusicStore.groqModel)
                statusRow("AI Horde", configured: store.isHordeConfigured)
            } header: {
                Text("Provider setup")
            } footer: {
                Text("Key status only confirms that a key is available locally; it does not test provider reachability.")
            }

            Section {
                LabeledContent("Version", value: DiscoveryEngine.algorithmVersion)
                LabeledContent("Last updated", value: store.discovery.lastUpdatedAt.isEmpty ? "not written yet" : store.discovery.lastUpdatedAt)
                LabeledContent("Mood board", value: store.discovery.moodBoardStatus)
                NavigationLink {
                    AlgorithmManifestView(text: store.discovery.lastManifestText)
                } label: {
                    Label("View algorithm.txt", systemImage: "doc.text")
                }
            } header: {
                Text("Algorithm")
            } footer: {
                Text("algorithm.txt is written on this device only, with no keys, prompts or audio. It is never uploaded.")
            }

            Section {
                Button {
                    guard !isRerunning else { return }
                    isRerunning = true
                    Task {
                        await store.rerunAiRename()
                        isRerunning = false
                    }
                } label: {
                    if isRerunning {
                        Label("Re-identifying library…", systemImage: "arrow.triangle.2.circlepath")
                    } else {
                        Label("Re-identify all songs", systemImage: "arrow.clockwise")
                    }
                }
                .disabled(isRerunning || !store.isConnected)

                Button("Clear diagnostic history", systemImage: "trash", role: .destructive) {
                    isConfirmingClear = true
                }
                .disabled(store.aiDiagnostics.isEmpty)
            } header: {
                Text("Actions")
            } footer: {
                Text("Re-identifying sends filenames and lookup hints to configured providers and may use API quota.")
            }

            Section {
                if latestEntries.isEmpty {
                    ContentUnavailableView(
                        "No diagnostics yet",
                        systemImage: "waveform.path.ecg",
                        description: Text("Existing cached names do not contain provider traces. Use Re-identify all songs to capture fresh answers and verification results.")
                    )
                } else {
                    ForEach(latestEntries) { entry in
                        NavigationLink {
                            AIDiagnosticDetailView(entry: entry)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(entry.finalTitle)
                                    .font(.headline)
                                    .lineLimit(1)
                                Text(entry.finalArtist)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                HStack(spacing: 8) {
                                    Text(entry.decision)
                                    Text("·")
                                    Text(entry.recordedAt, style: .date)
                                }
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            } header: {
                Text("Recent runs · \(store.aiDiagnostics.count)")
            }
        }
        .navigationTitle("Diagnostics")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Clear all saved diagnostics?", isPresented: $isConfirmingClear, titleVisibility: .visible) {
            Button("Clear History", role: .destructive) { store.clearAIDiagnostics() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This only clears the locally saved audit records.")
        }
    }

    private func statusRow(_ name: String, configured: Bool) -> some View {
        LabeledContent(name) {
            if configured {
                Label("Key available", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.subheadline)
            } else {
                Label("Key missing", systemImage: "minus.circle")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }
        }
    }
}

private struct AIDiagnosticDetailView: View {
    let entry: AIDiagnosticEntry

    var body: some View {
        Form {
            Section("Track") {
                LabeledContent("Input title", value: entry.inputTitle)
                LabeledContent("Input artist", value: entry.inputArtist)
                LabeledContent("Final title", value: entry.finalTitle)
                LabeledContent("Final artist", value: entry.finalArtist)
                LabeledContent("Decision", value: entry.decision)
                LabeledContent("Recorded", value: entry.recordedAt.formatted(date: .abbreviated, time: .shortened))
                Text(entry.filename)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            answerSection("Groq · \(entry.groqModel)", candidate: entry.groqAnswer)
            answerSection("AI Horde", candidate: entry.hordeAnswer)
            answerSection("Groq reconciliation", candidate: entry.reconciledAnswer)

            Section("Lookup and verification") {
                Text(entry.lookup ?? "No Geometry Dash / Newgrounds lookup")
                    .foregroundStyle(entry.lookup == nil ? .secondary : .primary)
                Text(entry.verification)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Artwork") {
                Text(entry.artworkStatus)
                if let url = entry.artworkURL {
                    Text(url)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                } else {
                    Text("No verified artwork URL was saved with this identification.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

        }
        .navigationTitle("Run details")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func answerSection(_ title: String, candidate: AIDiagnosticCandidate?) -> some View {
        Section(title) {
            if let candidate {
                LabeledContent("Title", value: candidate.title)
                LabeledContent("Artist", value: candidate.artist)
            } else {
                Text("No structured answer recorded")
                    .foregroundStyle(.secondary)
            }
        }
    }
}



private struct AlgorithmManifestView: View {
    let text: String

    var body: some View {
        ScrollView {
            Text(text.isEmpty ? "algorithm.txt hasn't been written yet." : text)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .textSelection(.enabled)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("algorithm.txt")
        .navigationBarTitleDisplayMode(.inline)
    }
}
