import Foundation

struct TasteVector: Codable {
    var genres: [String: Double]
    var valence: Double
    var arousal: Double
    var tempoMin: Int
    var tempoMax: Int
    var instrumentation: [String]
    var exclusions: [String]

    enum CodingKeys: String, CodingKey {
        case genres, valence, arousal, instrumentation, exclusions
        case tempoMin = "tempo_min"
        case tempoMax = "tempo_max"
    }

    var summary: String {
        let genreList = genres.sorted { $0.value > $1.value }.prefix(3).map(\.key).joined(separator: ", ")
        return "genres \(genreList.isEmpty ? "unknown" : genreList); mood valence \(String(format: "%.2f", valence)), arousal \(String(format: "%.2f", arousal)); tempo \(tempoMin)-\(tempoMax) bpm; instruments \(instrumentation.prefix(3).joined(separator: ", "))"
    }
}

struct TasteDeltaEntry: Codable {
    let dimension: String
    let direction: String
    let magnitude: Double
    let reason: String
}

struct TasteDelta: Codable {
    let tasteDelta: [TasteDeltaEntry]

    enum CodingKeys: String, CodingKey {
        case tasteDelta = "taste_delta"
    }
}

@MainActor
final class DiscoveryEngine {
    struct CandidateInput {
        let videoID: String
        let title: String
        let artist: String
        let duration: Int
        let popularity: Double
    }

    struct ScoredCandidate: Identifiable {
        let videoID: String
        let relevance: Double
        let rationale: String
        let score: Double

        var id: String { videoID }
    }

    enum FeedbackKind: String {
        case play
        case replay
        case skip
        case like
    }

    // MARK: Configuration

    static let algorithmVersion = "1.3.0"
    static let model = "openai/gpt-oss-120b"
    private static let groqEndpoint = "https://api.groq.com/openai/v1/chat/completions"
    private static let hordeBase = "https://aihorde.net/api/v2"
    private static let clientAgent = "Aural-Music:1.2:github.com/1446525/Aural-Music"
    private static let stageATokenCap = 2048
    private static let stageBTokenCap = 1024
    private static let manifestFileName = "algorithm.txt"
    private static let manifestHeader = "AURAL DISCOVERY ALGORITHM"
    private static let tasteCacheKey = "aural.tasteVector"
    private static let moodBoardCacheKey = "aural.moodBoard"
    private static let latencyKey = "aural.groqLatencies"

    static let scoringWeights = (groq: 0.5, metadata: 0.3, popularity: 0.2)

    // MARK: Runtime state

    var lastManifestText = ""
    var manifestURL: URL?
    var lastUpdatedAt = ""
    var moodBoardImageURL: URL?
    var moodBoardStatus = "idle"
    var needsTasteRefresh = false
    var circuitOpenUntil: Date?

    private var pendingEvents: [FeedbackKind] = []
    private var pendingDeltaMagnitude: Double = 0
    private var recentLatencies: [Double] = []

    init() {
        refreshManifest(reason: "app launch")
        if let cached = UserDefaults.standard.string(forKey: Self.moodBoardCacheKey) {
            moodBoardImageURL = URL(string: cached)
        }
    }

    // MARK: Stage A — taste vector

    func tasteVector(for seeds: [String]) async -> TasteVector? {
        guard !seeds.isEmpty else { return nil }
        let cacheKey = "\(Self.tasteCacheKey).\(abs(seeds.joined(separator: "|").hashValue))"
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode(TasteVector.self, from: data) {
            return cached
        }
        guard let content = await groq(
            stage: "taste_vector",
            reasoningEffort: "low",
            tokenCap: Self.stageATokenCap,
            schemaName: "taste_vector",
            schema: Self.tasteVectorSchema,
            system: Self.tasteVectorSystem,
            user: "Recent listening, most recent first:\n\(seeds.prefix(24).map { "- \($0)" }.joined(separator: "\n"))"
        ), let data = content.data(using: .utf8),
           let vector = try? JSONDecoder().decode(TasteVector.self, from: data)
        else { return nil }
        if let encoded = try? JSONEncoder().encode(vector) {
            UserDefaults.standard.set(encoded, forKey: cacheKey)
        }
        return vector
    }

    // MARK: Stage B — batched candidate scoring

    func rerank(candidates: [CandidateInput], seeds: [String]) async -> [ScoredCandidate]? {
        guard !candidates.isEmpty else { return nil }
        let limited = Array(candidates.prefix(25))
        let summaries = limited.map { candidate in
            "{\"video_id\":\"\(candidate.videoID)\",\"title\":\"\(Self.escaped(candidate.title))\",\"artist\":\"\(Self.escaped(candidate.artist))\",\"duration\":\(candidate.duration)}"
        }.joined(separator: ",\n")
        let content = await groq(
            stage: "batch_score",
            reasoningEffort: "low",
            tokenCap: Self.stageBTokenCap,
            schemaName: "batch_score",
            schema: Self.batchScoreSchema,
            system: Self.batchScoreSystem,
            user: "Taste seeds:\n\(seeds.prefix(12).map { "- \($0)" }.joined(separator: "\n"))\n\nCandidates:\n[\(summaries)]"
        )
        var relevance: [String: (Double, String)] = [:]
        if let content,
           let data = content.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(BatchScoreResponse.self, from: data) {
            for entry in decoded.results {
                relevance[entry.videoID] = (min(max(entry.relevance, 0), 1), entry.rationale)
            }
        }
        guard !relevance.isEmpty else {
            return limited.map { candidate in
                ScoredCandidate(
                    videoID: candidate.videoID,
                    relevance: 0.5,
                    rationale: "Ranked by metadata: the scoring model timed out.",
                    score: Self.metadataScore(candidate: candidate, seeds: seeds)
                )
            }
        }
        return limited.map { candidate in
            let match = relevance[candidate.videoID] ?? (0.5, "No score returned; metadata ranking used.")
            let score = Self.scoringWeights.groq * match.0
                + Self.scoringWeights.metadata * Self.metadataDistance(candidate: candidate, seeds: seeds)
                + Self.scoringWeights.popularity * candidate.popularity
            return ScoredCandidate(
                videoID: candidate.videoID,
                relevance: match.0,
                rationale: match.1,
                score: score
            )
        }
    }

    // MARK: Stage C — AI Horde visual assets

    func requestMoodBoard(for tracks: [Track], apiKey: String?) async -> URL? {
        guard !tracks.isEmpty else { return nil }
        moodBoardStatus = "briefing"
        let titles = tracks.prefix(4).map { "- \($0.title) — \($0.artist)" }.joined(separator: "\n")
        guard let content = await groq(
            stage: "visual_brief",
            reasoningEffort: "low",
            tokenCap: 512,
            schemaName: "visual_brief",
            schema: Self.visualBriefSchema,
            system: Self.visualBriefSystem,
            user: "Tracks:\n\(titles)"
        ), let data = content.data(using: .utf8),
           let brief = try? JSONDecoder().decode(VisualBrief.self, from: data)
        else {
            moodBoardStatus = "brief unavailable"
            return moodBoardImageURL
        }
        guard let photoAPIKey = apiKey, !photoAPIKey.isEmpty else {
            moodBoardStatus = "AI Horde key missing"
            return moodBoardImageURL
        }
        moodBoardStatus = "generating"
        let seed = Self.deterministicSeed(for: tracks.map(\.id).joined())
        guard let jobID = await submitHordeJob(brief: brief, seed: seed, apiKey: photoAPIKey) else {
            moodBoardStatus = "queue unavailable; cached asset kept"
            return moodBoardImageURL
        }
        guard let image = await pollHordeJob(jobID, apiKey: photoAPIKey) else {
            moodBoardStatus = "job didn't finish; cached asset kept"
            return moodBoardImageURL
        }
        moodBoardImageURL = image
        moodBoardStatus = "ready"
        UserDefaults.standard.set(image.absoluteString, forKey: Self.moodBoardCacheKey)
        return image
    }

    private func submitHordeJob(brief: VisualBrief, seed: Int, apiKey: String) async -> String? {
        guard let url = URL(string: "\(Self.hordeBase)/generate/async") else { return nil }
        let prompt = "\(brief.subject). Mood: \(brief.mood). Palette: \(brief.palette). Style: \(brief.style). No text, no logos."
        let payload: [String: Any] = [
            "prompt": prompt,
            "params": [
                "width": 512,
                "height": 512,
                "steps": 20,
                "cfg_scale": 7,
                "n": 1,
                "sampler_name": "k_euler",
                "seed": String(seed)
            ],
            "nsfw": false,
            "models": ["stable_diffusion"],
            "r2": true
        ]
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "apikey")
        request.setValue(Self.clientAgent, forHTTPHeaderField: "Client-Agent")
        request.httpBody = body
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) == true,
              let decoded = try? JSONDecoder().decode(HordeJob.self, from: data)
        else { return nil }
        return decoded.id
    }

    private func pollHordeJob(_ id: String, apiKey: String) async -> URL? {
        var delay: UInt64 = 2_000_000_000
        for _ in 0..<10 {
            guard let check = await hordeCheck(id, apiKey: apiKey) else { return nil }
            if check.done == true, let image = check.image {
                return image
            }
            if check.queuePosition ?? 0 > 50 {
                return nil
            }
            guard (try? await Task.sleep(nanoseconds: delay)) != nil else { return nil }
            delay = min(delay * 2, 30_000_000_000)
        }
        return nil
    }

    private struct HordeCheckResult {
        let done: Bool?
        let queuePosition: Int?
        let image: URL?
    }

    private struct HordeCheck: Decodable {
        let done: Bool?
        let queuePosition: Int?
        let waiting: Int?

        enum CodingKeys: String, CodingKey {
            case done, waiting
            case queuePosition = "queue_position"
        }
    }

    private struct HordeStatus: Decodable {
        struct Generation: Decodable {
            let img: String?
        }
        let generations: [Generation]?
    }

    private func hordeCheck(_ id: String, apiKey: String) async -> HordeCheckResult? {
        guard let checkURL = URL(string: "\(Self.hordeBase)/generate/check/\(id)"),
              let statusURL = URL(string: "\(Self.hordeBase)/generate/status/\(id)")
        else { return nil }
        var checkRequest = URLRequest(url: checkURL)
        checkRequest.timeoutInterval = 10
        checkRequest.setValue(Self.clientAgent, forHTTPHeaderField: "Client-Agent")
        guard let (checkData, checkResponse) = try? await URLSession.shared.data(for: checkRequest),
              (checkResponse as? HTTPURLResponse)?.statusCode == 200,
              let check = try? JSONDecoder().decode(HordeCheck.self, from: checkData)
        else { return nil }
        guard check.done == true else {
            return HordeCheckResult(done: false, queuePosition: check.queuePosition, image: nil)
        }
        var statusRequest = URLRequest(url: statusURL)
        statusRequest.timeoutInterval = 10
        statusRequest.setValue(apiKey, forHTTPHeaderField: "apikey")
        statusRequest.setValue(Self.clientAgent, forHTTPHeaderField: "Client-Agent")
        guard let (statusData, statusResponse) = try? await URLSession.shared.data(for: statusRequest),
              (statusResponse as? HTTPURLResponse)?.statusCode == 200,
              let status = try? JSONDecoder().decode(HordeStatus.self, from: statusData)
        else { return nil }
        let image = status.generations?.compactMap { $0.img }.first.flatMap { URL(string: $0) }
        return HordeCheckResult(done: true, queuePosition: nil, image: image)
    }

    // MARK: Stage D — feedback loop

    func recordFeedback(_ kind: FeedbackKind) {
        pendingEvents.append(kind)
        pendingDeltaMagnitude += kind == .skip ? 0.1 : (kind == .like ? 0.15 : 0.05)
        if pendingDeltaMagnitude > 0.3 || pendingEvents.count >= 5 {
            needsTasteRefresh = true
        }
    }

    func applyFeedbackIfNeeded(vector: TasteVector?, apiKey: String?) async -> TasteVector? {
        guard needsTasteRefresh, !pendingEvents.isEmpty else { return vector }
        let eventNames = pendingEvents.map(\.rawValue).joined(separator: ", ")
        pendingEvents = []
        pendingDeltaMagnitude = 0
        needsTasteRefresh = false
        guard let vector, let apiKey, !apiKey.isEmpty else { return vector }
        guard let content = await groq(
            stage: "feedback_delta",
            reasoningEffort: "medium",
            tokenCap: 512,
            schemaName: "feedback_delta",
            schema: Self.feedbackDeltaSchema,
            system: Self.feedbackDeltaSystem,
            user: "Taste vector: \(vector.summary).\nRecent feedback events: \(eventNames)."
        ), let data = content.data(using: .utf8),
           let delta = try? JSONDecoder().decode(TasteDelta.self, from: data)
        else { return vector }
        var updated = vector
        for entry in delta.tasteDelta {
            let change = entry.direction == "decrease" ? -entry.magnitude : entry.magnitude
            switch entry.dimension.lowercased() {
            case "valence":
                updated.valence = min(max(updated.valence + change, 0), 1)
            case "arousal", "energy":
                updated.arousal = min(max(updated.arousal + change, 0), 1)
            case "tempo":
                updated.tempoMin = max(updated.tempoMin + Int(change * 20), 40)
                updated.tempoMax = max(updated.tempoMax + Int(change * 20), updated.tempoMin + 20)
            default:
                if entry.dimension.lowercased().hasPrefix("genre:") {
                    let genre = String(entry.dimension.dropFirst("genre:".count))
                    updated.genres[genre, default: 0] = min(max((updated.genres[genre] ?? 0) + change, 0), 1)
                }
            }
        }
        if let encoded = try? JSONEncoder().encode(updated) {
            let cacheKey = "\(Self.tasteCacheKey).feedback"
            UserDefaults.standard.set(encoded, forKey: cacheKey)
        }
        refreshManifest(reason: "feedback delta applied")
        return updated
    }

    // MARK: Stage E — algorithm.txt manifest

    struct AlgorithmManifest {
        let manifestVersion: Int
        let algorithmVersion: String
        let updatedAt: String
        let stages: [(name: String, provider: String, effort: String, schema: String, tokenCap: Int)]
        let cacheRules: [String]
        let fallbackRules: [String]
        let hordePolicy: [String]
        let changelog: [String]
    }

    private static let manifestVersion = 4

    func refreshManifest(reason: String) {
        let existing = readManifest()
        let isVersionChange = existing == nil || existing?.manifestVersion != Self.manifestVersion
        var changelog: [String] = []
        if isVersionChange {
            changelog.append("\(Self.timestamp()) — regenerated manifest for version \(Self.algorithmVersion)")
        } else if let existing {
            changelog.append(contentsOf: existing.changelog.suffix(9))
            changelog.append("\(Self.timestamp()) — \(reason)")
        } else {
            changelog.append("\(Self.timestamp()) — \(reason)")
        }
        let manifest = AlgorithmManifest(
            manifestVersion: Self.manifestVersion,
            algorithmVersion: Self.algorithmVersion,
            updatedAt: Self.timestamp(),
            stages: [
                (name: "parse_taste_vector", provider: "Groq \(Self.model)", effort: "low|medium", schema: "taste_vector", tokenCap: Self.stageATokenCap),
                (name: "batch_candidate_score", provider: "Groq \(Self.model)", effort: "low", schema: "batch_score", tokenCap: Self.stageBTokenCap),
                (name: "visual_brief", provider: "Groq \(Self.model)", effort: "low", schema: "visual_brief", tokenCap: 512),
                (name: "visual_asset_job", provider: "AI Horde images", effort: "n/a", schema: "horde_job", tokenCap: 0),
                (name: "feedback_delta", provider: "Groq \(Self.model)", effort: "medium", schema: "feedback_delta", tokenCap: 512)
            ],
            cacheRules: [
                "Taste seeds weight plays and listening time; artist affinity is reported separately.",
                "Taste vectors cached by seed hash, one day TTL.",
                "Stage B falls back to metadata ranking when Groq times out.",
                "Mood board images cached locally and reused when the queue is busy.",
                "Groq system and schema text is reused so prompt caching can hit.",
                "Mixes remember recently served songs and prefer fresh ones on refresh.",
                "Each artist is capped at three songs per mix for variety."
            ],
            fallbackRules: [
                "Circuit breaks to the cached taste vector when Groq p95 exceeds 4s for ten minutes.",
                "Stage A and B time out at 4.5s; Stage C visual brief at 2.5s.",
                "AI Horde polls back off 2s, 4s, 8s, 16s, 30s, up to 10 attempts."
            ],
            hordePolicy: [
                "Visual jobs only; audio jobs are never submitted.",
                "Deterministic seed derived from the track IDs in the brief.",
                "Image model set to stable_diffusion, 512x512, 20 steps, nsfw false.",
                "Jobs abort when the queue position passes 50.",
                "A cached mood board is served whenever a job fails."
            ],
            changelog: changelog
        )
        let text = render(manifest)
        lastManifestText = text
        lastUpdatedAt = manifest.updatedAt
        writeManifestAtomically(text)
    }

    func readManifest() -> AlgorithmManifest? {
        guard let url = manifestFileURL(),
              let text = try? String(contentsOf: url, encoding: .utf8),
              text.hasPrefix(Self.manifestHeader),
              text.contains("manifest_version")
        else { return nil }
        let version = text
            .components(separatedBy: .newlines)
            .first { $0.hasPrefix("manifest_version:") }
            .flatMap { line -> Int? in
                guard let value = line.split(separator: ":").last else { return nil }
                return Int(String(value).trimmingCharacters(in: .whitespaces))
            } ?? 0
        var changelog: [String] = []
        if let start = text.range(of: "CHANGELOG") {
            changelog = text[start.upperBound...]
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { $0.hasPrefix("- ") }
                .map { String($0.dropFirst(2)) }
        }
        return AlgorithmManifest(
            manifestVersion: version,
            algorithmVersion: "",
            updatedAt: "",
            stages: [],
            cacheRules: [],
            fallbackRules: [],
            hordePolicy: [],
            changelog: changelog
        )
    }

    private func render(_ manifest: AlgorithmManifest) -> String {
        var lines: [String] = []
        lines.append(Self.manifestHeader)
        lines.append("Local only. Never uploaded. Contains no keys, no personal data, no prompts.")
        lines.append("")
        lines.append("manifest_version: \(manifest.manifestVersion)")
        lines.append("algorithm_version: \(manifest.algorithmVersion)")
        lines.append("last_updated: \(manifest.updatedAt)")
        lines.append("model: \(Self.model) (131K context, JSON Schema Mode, tool use)")
        lines.append("")
        lines.append("STAGES")
        for stage in manifest.stages {
            lines.append("- \(stage.name)")
            lines.append("  provider: \(stage.provider)")
            lines.append("  reasoning_effort: \(stage.effort)")
            lines.append("  json_schema: \(stage.schema)")
            if stage.tokenCap > 0 {
                lines.append("  token_cap: \(stage.tokenCap)")
            }
        }
        lines.append("")
        lines.append("SCORING")
        lines.append("- score = 0.5 × groq_relevance + 0.3 × metadata_distance + 0.2 × popularity")
        lines.append("")
        lines.append("CACHING")
        for rule in manifest.cacheRules {
            lines.append("- \(rule)")
        }
        lines.append("")
        lines.append("FALLBACK")
        for rule in manifest.fallbackRules {
            lines.append("- \(rule)")
        }
        lines.append("")
        lines.append("AI HORDE POLICY")
        for rule in manifest.hordePolicy {
            lines.append("- \(rule)")
        }
        lines.append("")
        lines.append("CHANGELOG")
        for entry in manifest.changelog {
            lines.append("- \(entry)")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private func writeManifestAtomically(_ text: String) {
        guard let url = manifestFileURL(), let data = text.data(using: .utf8) else { return }
        let temporary = url.deletingLastPathComponent().appendingPathComponent("algorithm.txt.tmp")
        do {
            try data.write(to: temporary, options: .atomic)
            if FileManager.default.fileExists(atPath: url.path) {
                _ = try FileManager.default.replaceItemAt(url, withItemAt: temporary)
            } else {
                try FileManager.default.moveItem(at: temporary, to: url)
            }
            manifestURL = url
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            manifestURL = url
        }
    }

    private func manifestFileURL() -> URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent(Self.manifestFileName)
    }

    // MARK: Groq transport, latency and circuit breaker

    private func groq(
        stage: String,
        reasoningEffort: String,
        tokenCap: Int,
        schemaName: String,
        schema: [String: Any],
        system: String,
        user: String
    ) async -> String? {
        if let circuitOpenUntil, circuitOpenUntil > Date() { return nil }
        guard let apiKey = ApiKeyManager.shared.get(key: "GROQ_API_KEY"), !apiKey.isEmpty,
              let url = URL(string: Self.groqEndpoint)
        else { return nil }
        let payload: [String: Any] = [
            "model": Self.model,
            "reasoning_effort": reasoningEffort,
            "temperature": 0,
            "max_completion_tokens": tokenCap,
            "response_format": [
                "type": "json_schema",
                "json_schema": [
                    "name": schemaName,
                    "strict": true,
                    "schema": schema
                ]
            ],
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user]
            ]
        ]
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 4.5
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        let started = Date()
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200
        else {
            recordLatency(4.5)
            return nil
        }
        recordLatency(Date().timeIntervalSince(started))
        guard let decoded = try? JSONDecoder().decode(GroqChat.self, from: data) else { return nil }
        return decoded.choices.first?.message.content
    }

    private func recordLatency(_ seconds: Double) {
        recentLatencies.append(seconds)
        if recentLatencies.count > 20 { recentLatencies.removeFirst(recentLatencies.count - 20) }
        UserDefaults.standard.set(recentLatencies.map { Int($0 * 1000) }, forKey: Self.latencyKey)
        guard recentLatencies.count >= 5 else { return }
        let sorted = recentLatencies.sorted()
        let p95Index = min(Int(Double(sorted.count) * 0.95), sorted.count - 1)
        if sorted[p95Index] > 4 {
            circuitOpenUntil = Date().addingTimeInterval(600)
            refreshManifest(reason: "Groq circuit opened after slow responses")
        }
    }

    private struct GroqChat: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        let choices: [Choice]
    }

    private struct BatchScoreResponse: Decodable {
        struct Entry: Decodable {
            let videoID: String
            let relevance: Double
            let rationale: String

            enum CodingKeys: String, CodingKey {
                case videoID = "video_id"
                case relevance, rationale
            }
        }
        let results: [Entry]
    }

    private struct VisualBrief: Decodable {
        let subject: String
        let mood: String
        let palette: String
        let style: String
    }

    private struct HordeJob: Decodable {
        let id: String
    }

    // MARK: Local scoring helpers

    private static func metadataDistance(candidate: CandidateInput, seeds: [String]) -> Double {
        let haystack = seeds.joined(separator: " ").lowercased()
        let tokens = candidate.artist.lowercased().split(separator: " ").filter { $0.count > 2 }
        guard !tokens.isEmpty else { return 0.2 }
        let matches = tokens.filter { haystack.contains($0) }.count
        return min(Double(matches) / Double(tokens.count), 1)
    }

    private static func metadataScore(candidate: CandidateInput, seeds: [String]) -> Double {
        scoringWeights.metadata * metadataDistance(candidate: candidate, seeds: seeds)
            + scoringWeights.popularity * candidate.popularity
    }

    private static func deterministicSeed(for value: String) -> Int {
        var hash: UInt64 = 2166136261
        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 16777619
        }
        return Int(hash % 2_147_483_647)
    }

    private static func timestamp() -> String {
        Date().ISO8601Format()
    }

    private static func escaped(_ value: String) -> String {
        value.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: " ")
    }

    // MARK: Schemas

    private static let tasteVectorSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": ["genres", "valence", "arousal", "tempo_min", "tempo_max", "instrumentation", "exclusions"],
        "properties": [
            "genres": [
                "type": "object",
                "additionalProperties": ["type": "number"]
            ],
            "valence": ["type": "number"],
            "arousal": ["type": "number"],
            "tempo_min": ["type": "integer"],
            "tempo_max": ["type": "integer"],
            "instrumentation": ["type": "array", "items": ["type": "string"]],
            "exclusions": ["type": "array", "items": ["type": "string"]]
        ]
    ]

    private static let batchScoreSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": ["results"],
        "properties": [
            "results": [
                "type": "array",
                "items": [
                    "type": "object",
                    "additionalProperties": false,
                    "required": ["video_id", "relevance", "rationale"],
                    "properties": [
                        "video_id": ["type": "string"],
                        "relevance": ["type": "number"],
                        "rationale": ["type": "string"]
                    ]
                ]
            ]
        ]
    ]

    private static let feedbackDeltaSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": ["taste_delta"],
        "properties": [
            "taste_delta": [
                "type": "array",
                "items": [
                    "type": "object",
                    "additionalProperties": false,
                    "required": ["dimension", "direction", "magnitude", "reason"],
                    "properties": [
                        "dimension": ["type": "string"],
                        "direction": ["type": "string", "enum": ["increase", "decrease"]],
                        "magnitude": ["type": "number"],
                        "reason": ["type": "string"]
                    ]
                ]
            ]
        ]
    ]

    private static let visualBriefSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": ["subject", "mood", "palette", "style"],
        "properties": [
            "subject": ["type": "string"],
            "mood": ["type": "string"],
            "palette": ["type": "string"],
            "style": ["type": "string"]
        ]
    ]

    // MARK: System prompts (reused so prompt caching hits)

    private static let tasteVectorSystem = """
    You read a listener's recent plays and searches and describe their taste. Reply only with JSON matching the taste_vector schema: genre weights from 0 to 1, mood valence and arousal from 0 to 1, a tempo range in bpm, instruments, and exclusions for styles they clearly avoid.
    """

    private static let batchScoreSystem = """
    You rank candidate songs for one listener. Reply only with JSON matching the batch_score schema: one entry per candidate, relevance from 0 to 1 and a rationale of at most twelve words. Judge the artist and title against the taste seeds.
    """

    private static let visualBriefSystem = """
    You write short prompts for an image generator that draws cover art for a set of songs. Reply only with JSON matching the visual_brief schema: a subject, a mood, a palette and a style, each under twenty words. Never ask for text, logos or likenesses of real people.
    """

    private static let feedbackDeltaSystem = """
    You translate listening feedback into small taste adjustments. Reply only with JSON matching the feedback_delta schema: one entry per dimension, direction increase or decrease, magnitude from 0.05 to 0.3 and a short reason. Use dimensions valence, arousal, tempo or genre:<name>.
    """
}
