import Foundation
import MusicKit
import Observation

struct SavedTrack: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let artist: String
    let artworkURL: String?

    init(song: Song) {
        id = song.id.rawValue
        title = song.title
        artist = song.artistName
        artworkURL = song.artwork?.url(width: 500, height: 500)?.absoluteString
    }
}

@MainActor
@Observable
final class MusicStore {
    private static let savedTracksKey = "aural.savedTracks"

    private let player = ApplicationMusicPlayer.shared

    var authorizationStatus = MusicAuthorization.currentStatus
    var isConnecting = false
    var canPlayCatalogContent = false
    var featuredSongs: [Song] = []
    var searchResults: [Song] = []
    var librarySongs: [Song] = []
    var savedTracks: [SavedTrack] = []
    var currentSong: Song?
    var errorMessage: String?
    var isSearching = false
    var isLoadingLibrary = false

    var isAuthorized: Bool {
        authorizationStatus == .authorized
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.savedTracksKey),
           let tracks = try? JSONDecoder().decode([SavedTrack].self, from: data) {
            savedTracks = tracks
        }
    }

    func connectAppleMusic() async {
        guard !isConnecting else { return }
        isConnecting = true
        defer { isConnecting = false }

        authorizationStatus = await MusicAuthorization.request()
        guard isAuthorized else {
            errorMessage = "Apple Music access is off. You can enable it in Settings."
            return
        }

        await refreshSubscription()
        await loadFeaturedSongs()
        await loadLibrary()
    }

    func refreshSubscription() async {
        do {
            let subscription = try await MusicSubscription.current
            canPlayCatalogContent = subscription.canPlayCatalogContent
        } catch {
            canPlayCatalogContent = false
        }
    }

    func loadFeaturedSongs() async {
        guard isAuthorized else { return }
        do {
            var request = MusicCatalogChartsRequest(types: [Song.self])
            request.limit = 12
            let response = try await request.response()
            featuredSongs = Array(response.songCharts.first?.items ?? [])
        } catch {
            featuredSongs = []
        }
    }

    func searchCatalog(_ term: String) async {
        guard isAuthorized, !term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        defer { isSearching = false }
        do {
            var request = MusicCatalogSearchRequest(term: term, types: [Song.self])
            request.limit = 30
            let response = try await request.response()
            searchResults = Array(response.songs)
            errorMessage = nil
        } catch {
            errorMessage = "Search couldn't load right now. Check your connection and try again."
            searchResults = []
        }
    }

    func loadLibrary() async {
        guard isAuthorized else { return }
        isLoadingLibrary = true
        defer { isLoadingLibrary = false }
        do {
            let response = try await MusicLibraryRequest<Song>().response()
            librarySongs = Array(response.items)
        } catch {
            errorMessage = "Your Apple Music library couldn't be loaded."
        }
    }

    func isFavorite(_ song: Song) -> Bool {
        savedTracks.contains { $0.id == song.id.rawValue }
    }

    func toggleFavorite(_ song: Song) {
        let track = SavedTrack(song: song)
        if let index = savedTracks.firstIndex(where: { $0.id == track.id }) {
            savedTracks.remove(at: index)
        } else {
            savedTracks.insert(track, at: 0)
        }
        persistSavedTracks()
    }

    func removeFavorite(_ track: SavedTrack) {
        savedTracks.removeAll { $0.id == track.id }
        persistSavedTracks()
    }

    func play(_ song: Song, from songs: [Song]) async {
        guard isAuthorized else {
            errorMessage = "Connect Apple Music before playing a track."
            return
        }
        guard canPlayCatalogContent else {
            errorMessage = "An active Apple Music subscription is needed to play full tracks. You can still explore and save music here."
            return
        }

        let queue = songs.isEmpty ? [song] : songs
        player.queue = ApplicationMusicPlayer.Queue(for: queue, startingAt: song)
        do {
            try await player.play()
            currentSong = song
            errorMessage = nil
        } catch {
            errorMessage = "Playback couldn't start. Try again in a moment."
        }
    }

    func play(_ track: SavedTrack) async {
        guard isAuthorized else { return }
        guard canPlayCatalogContent else {
            errorMessage = "An active Apple Music subscription is needed to play full tracks."
            return
        }

        do {
            let request = MusicCatalogResourceRequest<Song>(
                matching: \.id,
                equalTo: MusicItemID(rawValue: track.id)
            )
            let response = try await request.response()
            guard let song = response.items.first else {
                errorMessage = "That track is no longer available in the catalog."
                return
            }
            await play(song, from: [song])
        } catch {
            errorMessage = "That saved track couldn't be found right now."
        }
    }

    func togglePlayback() async {
        if player.state.playbackStatus == .playing {
            player.pause()
        } else {
            do {
                try await player.play()
            } catch {
                errorMessage = "Playback couldn't resume. Try again in a moment."
            }
        }
    }

    func skipToPrevious() async {
        do {
            try await player.skipToPreviousEntry()
        } catch {
            errorMessage = "There isn't a previous track in this queue yet."
        }
    }

    func skipToNext() async {
        do {
            try await player.skipToNextEntry()
        } catch {
            errorMessage = "There isn't another track in this queue yet."
        }
    }

    private func persistSavedTracks() {
        guard let data = try? JSONEncoder().encode(savedTracks) else { return }
        UserDefaults.standard.set(data, forKey: Self.savedTracksKey)
    }
}
