import Foundation
import SwiftUI

@MainActor
final class AnalysisViewModel: ObservableObject {
    @Published var result: TextAnalysisResult?
    @Published var isAnalyzing = false
    @Published var analysisDetails: [TextAnalysisResult.AnalysisDetail] = []
    @Published var errorMessage: String?
    @Published var history: [TextAnalysisResult] = []

    @AppStorage("analysisHistory") private var historyData: Data = Data()

    private let analyzer = SentimentAnalyzer()

    init() {
        loadHistory()
    }

    func analyzeText(_ text: String) {
        guard !text.isEmpty else { return }

        isAnalyzing = true
        errorMessage = nil

        Task {
            do {
                let result = try await analyzer.analyze(text)
                self.result = result
                self.analysisDetails = result.details
                appendToHistory(result)
            } catch {
                self.errorMessage = "Ошибка анализа: \(error.localizedDescription)"
            }
            self.isAnalyzing = false
        }
    }

    func clearResults() {
        result = nil
        analysisDetails = []
        errorMessage = nil
    }

    func deleteHistory(at offsets: IndexSet) {
        history.remove(atOffsets: offsets)
        saveHistory()
    }

    private func appendToHistory(_ result: TextAnalysisResult) {
        history.insert(result, at: 0)
        if history.count > 50 {
            history = Array(history.prefix(50))
        }
        saveHistory()
    }

    private func loadHistory() {
        guard let decoded = try? JSONDecoder().decode([TextAnalysisResult].self, from: historyData) else {
            return
        }
        history = decoded.sorted { $0.timestamp > $1.timestamp }
    }

    private func saveHistory() {
        guard let encoded = try? JSONEncoder().encode(history) else { return }
        historyData = encoded
    }
}
