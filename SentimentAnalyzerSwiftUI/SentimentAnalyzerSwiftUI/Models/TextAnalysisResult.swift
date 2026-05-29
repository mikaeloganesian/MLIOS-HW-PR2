import Foundation
import SwiftUI

enum Sentiment: String, Codable {
    case positive = "Позитивный"
    case negative = "Негативный"
    case neutral = "Нейтральный"

    var color: Color {
        switch self {
        case .positive: return .green
        case .negative: return .red
        case .neutral: return .gray
        }
    }
}

struct TextAnalysisResult: Codable, Identifiable {
    var id: Date { timestamp }

    let text: String
    let sentiment: Sentiment
    let confidence: Double
    let language: String
    let wordCount: Int
    let entities: [String]
    let details: [AnalysisDetail]
    let timestamp: Date

    struct AnalysisDetail: Codable, Hashable {
        let title: String
        let value: String
        let type: DetailType

        enum DetailType: String, Codable {
            case info, warning, success, error
        }
    }
}
