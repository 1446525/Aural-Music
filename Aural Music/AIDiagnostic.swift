import Foundation

struct AIDiagnosticCandidate: Codable, Hashable {
    let artist: String
    let title: String
}

struct AIDiagnosticEntry: Codable, Identifiable, Hashable {
    let id: String
    let trackID: String
    let recordedAt: Date
    let filename: String
    let inputArtist: String
    let inputTitle: String
    let groqModel: String
    let groqAnswer: AIDiagnosticCandidate?
    let hordeAnswer: AIDiagnosticCandidate?
    let reconciledAnswer: AIDiagnosticCandidate?
    let lookup: String?
    let verification: String
    let decision: String
    let finalArtist: String
    let finalTitle: String
    var artworkURL: String?
    var artworkStatus: String
}
