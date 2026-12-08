import Foundation

struct RecognitionRecord: Identifiable, Codable {
    let id: UUID
    let date: Date
    let question: String
    let answer: String
    let provider: String
    let imageData: Data
}
