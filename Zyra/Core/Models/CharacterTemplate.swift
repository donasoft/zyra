import CoreGraphics
import Foundation

struct CharacterTemplate: Codable, Equatable {
    struct StrokeTemplate: Codable, Equatable {
        let points: [[Double]]
        let expectedDirection: Double
    }

    let strokes: [StrokeTemplate]
    let regions: [[Double]]
}

struct NormalizedStroke: Equatable {
    let points: [CGPoint]
    let direction: Double
}

struct CharacterSetFile: Codable {
    let version: Int
    let source: String
    let characters: [String]
}

struct CharacterTemplatesFile: Codable {
    // keyed by character in JSON object form at runtime
}
