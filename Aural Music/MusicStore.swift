import AVFoundation
import Combine
import Foundation
import Observation

struct Track: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let artist: String
}

private struct GitHubContent: Decodable {
    let name: String
    let type: String
}

@MainActor
@Observable
final class MusicStore {
    // Music streams from the music/ folder of the private GitHub repo.
    private static let repoOwner = "1446525"
    private static let repoName = "Aural-Music"
    private static let branch = "main"
    private static let musicFolder = "music"
    private static let tokenKey = "GITHUB_MUSIC_TOKEN"
    private static let audioExtensions: Set<String> = ["mp3", "m4a", "aac", "flac", "wav", "ogg", "opus", "aiff"]
    private static let httpHeaderFieldsKey = "AVURLAssetHTTPHeaderFieldsKey"

    private static let favoritesKey = "aural.favorites"

    let player = AVPlayer()

    var tracks: [Track] = []
    var favorites: [Track] = []
    var queue: [Track] = []
    var queueIndex: Int?

    var isConnecting = false
    var isConnected = false
    var isPlaying = false
    var errorMessage: String?
    var progress = 0.0
    var trackDuration = 0.0

    var currentTrack: Track? {
        guard let queueIndex, queue.indices.contains(queueIndex) else { return nil }
        return queue[queueIndex]
    }

    private var statusCancellable: AnyCancellable?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.favoritesKey),
           let saved = try? JSONDecoder().decode([Track].self, from: data) {
            favorites = saved
        }

        statusCancellable = player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.isPlaying = status == .playing
            }

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            Task { @MainActor in
                self?.updateProgress(currentTime: time.seconds)
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleTrackEnd()
            }
        }
    }

    // MARK: Connecting

    func connect() async {
        guard !isConnecting else { return }
        isConnecting = true
        defer { isConnecting = false }

        guard let token = ApiKeyManager.shared.get(key: Self.tokenKey), !token.isEmpty else {
            errorMessage = "A GitHub music token is needed to connect. Add it in the app's key settings and try again."
            return
        }

        do {
            var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repoOwner)/\(Self.repoName)/contents/\(Self.musicFolder)")!)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("Aural", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                errorMessage = "GitHub couldn't list your music folder. Check that the token has read access to the \(Self.repoName) repo."
                return
            }
            let entries = try JSONDecoder().decode([GitHubContent].self, from: data)
            tracks = entries
                .filter { entry in
                    guard entry.type == "file" else { return false }
                    let extensionPart = entry.name.split(separator: ".").last.map(String.init)?.lowercased() ?? ""
                    return Self.audioExtensions.contains(extensionPart)
                }
                .map { Self.parsedTrack(named: $0.name) }
                .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
            isConnected = true
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't reach your GitHub library. Check your connection and try again."
        }
    }

    private static func parsedTrack(named fileName: String) -> Track {
        let withoutExtension = fileName.replacingOccurrences(of: "\\.[^.]+$", with: "", options: .regularExpression)
        let parts = withoutExtension.components(separatedBy: " - ")
        if parts.count >= 2 {
            return Track(
                id: fileName,
                title: parts.dropFirst().joined(separator: " - ").trimmingCharacters(in: .whitespaces),
                artist: parts[0].trimmingCharacters(in: .whitespaces)
            )
        }
        return Track(id: fileName, title: withoutExtension.trimmingCharacters(in: .whitespaces), artist: "Unknown artist")
    }

    // MARK: Search

    func search(_ term: String) -> [Track] {
        let query = term.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return [] }
        return tracks.filter {
            $0.title.lowercased().contains(query) || $0.artist.lowercased().contains(query)
        }
    }

    // MARK: Favorites

    func isFavorite(_ track: Track) -> Bool {
        favorites.contains { $0.id == track.id }
    }

    func toggleFavorite(_ track: Track) {
        if let index = favorites.firstIndex(where: { $0.id == track.id }) {
            favorites.remove(at: index)
        } else {
            favorites.insert(track, at: 0)
        }
        persistFavorites()
    }

    private func persistFavorites() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        UserDefaults.standard.set(data, forKey: Self.favoritesKey)
    }

    // MARK: Playback

    func play(_ track: Track, from list: [Track]) {
        let source = list.isEmpty ? [track] : list
        guard let index = source.firstIndex(where: { $0.id == track.id }) else { return }
        queue = source
        queueIndex = index
        startCurrentTrack()
    }

    private func startCurrentTrack() {
        guard let track = currentTrack else { return }
        progress = 0
        trackDuration = 0
        var headers: [String: String] = ["User-Agent": "Aural"]
        if let token = ApiKeyManager.shared.get(key: Self.tokenKey), !token.isEmpty {
            headers["Authorization"] = "Bearer \(token)"
        }
        let asset = AVURLAsset(url: streamURL(for: track), options: [Self.httpHeaderFieldsKey: headers])
        player.replaceCurrentItem(with: AVPlayerItem(asset: asset))
        player.play()
    }

    func streamURL(for track: Track) -> URL {
        var components = URLComponents(string: "https://raw.githubusercontent.com/\(Self.repoOwner)/\(Self.repoName)/\(Self.branch)/\(Self.musicFolder)")!
        components.path += "/\(track.id)"
        return components.url!
    }

    func togglePlayback() {
        if player.timeControlStatus == .playing {
            player.pause()
        } else if player.currentItem != nil {
            player.play()
        } else if let first = queue.first ?? tracks.first {
            play(first, from: queue.isEmpty ? tracks : queue)
        }
    }

    func skipToNext() {
        guard let queueIndex, queueIndex + 1 < queue.count else {
            errorMessage = "There isn't another track in this queue yet."
            return
        }
        self.queueIndex = queueIndex + 1
        startCurrentTrack()
    }

    func skipToPrevious() {
        guard let queueIndex, queueIndex > 0 else {
            errorMessage = "There isn't a previous track in this queue yet."
            return
        }
        self.queueIndex = queueIndex - 1
        startCurrentTrack()
    }

    func seek(to fraction: Double) {
        guard trackDuration > 0 else { return }
        let seconds = min(max(fraction, 0), 1) * trackDuration
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600))
        progress = min(max(fraction, 0), 1)
    }

    // MARK: Observers

    private func updateProgress(currentTime: Double) {
        guard let item = player.currentItem,
              item.status == .readyToPlay,
              item.duration.seconds.isFinite,
              item.duration.seconds > 0
        else { return }
        trackDuration = item.duration.seconds
        progress = min(max(currentTime / item.duration.seconds, 0), 1)
    }

    private func handleTrackEnd() {
        guard let queueIndex else { return }
        if queueIndex + 1 < queue.count {
            self.queueIndex = queueIndex + 1
            startCurrentTrack()
        } else {
            progress = 1
        }
    }
}
