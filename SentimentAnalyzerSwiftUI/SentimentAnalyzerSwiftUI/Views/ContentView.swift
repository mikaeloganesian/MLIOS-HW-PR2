import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = AnalysisViewModel()
    @State private var inputText = "Я очень доволен этим продуктом! Работает отлично."
    @State private var showingDetails = false
    @State private var showingHistory = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    RealTimeAnalysisView(text: $inputText)
                    TextEditorView(text: $inputText)
                    AnalysisButton(viewModel: viewModel, text: inputText)
                    AnalysisResultsView(viewModel: viewModel)
                    TestCasesView(viewModel: viewModel, inputText: $inputText)
                    AnalysisDetailsView(viewModel: viewModel, isExpanded: $showingDetails)

                    Button("Запустить автотесты") {
                        runTests()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                }
                .padding()
            }
            .navigationTitle("Анализатор тональности")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button(action: { showingDetails.toggle() }) {
                        Image(systemName: showingDetails ? "info.circle.fill" : "info.circle")
                    }
                }
                ToolbarItem(placement: .automatic) {
                    Button("История") {
                        showingHistory = true
                    }
                }
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView(viewModel: viewModel)
            }
        }
    }

    private func runTests() {
        let testTexts = [
            "Это отличный день! Я счастлив.",
            "Все ужасно, ничего не работает.",
            "Сегодня обычный день, ничего особенного.",
            "Ты дурак, иди отсюда!"
        ]

        for (index, text) in testTexts.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 2) {
                inputText = text
                viewModel.analyzeText(text)
            }
        }
    }
}

struct TextEditorView: View {
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Введите текст для анализа:")
                .font(.headline)

            TextEditor(text: $text)
                .frame(height: 150)
                .padding(8)
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                }

            HStack {
                Text("Символов: \(text.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Очистить") {
                    text = ""
                }
                .font(.caption)
                .disabled(text.isEmpty)
            }
        }
    }
}

struct AnalysisButton: View {
    @ObservedObject var viewModel: AnalysisViewModel
    let text: String

    var body: some View {
        Button(action: {
            viewModel.analyzeText(text)
        }) {
            HStack {
                Image(systemName: "text.magnifyingglass")
                Text("Анализировать тональность")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .disabled(text.isEmpty)
        .opacity(text.isEmpty ? 0.6 : 1)
    }
}

struct RealTimeAnalysisView: View {
    @Binding var text: String
    @State private var realTimeResult: Sentiment?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Анализ в реальном времени:")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let sentiment = realTimeResult, text.count > 10 {
                Text(sentiment.rawValue)
                    .fontWeight(.medium)
                    .foregroundStyle(sentiment.color)
                    .transition(.opacity)
            }
        }
        .onChange(of: text) { _, newValue in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                performQuickAnalysis(newValue)
            }
        }
    }

    private func performQuickAnalysis(_ text: String) {
        guard text.count > 10 else {
            realTimeResult = nil
            return
        }

        let positiveWords = ["хорошо", "отлично", "супер", "нравится", "доволен"]
        let negativeWords = ["плохо", "ужасно", "кошмар", "ненавижу", "сломался"]

        var score = 0
        let words = text.lowercased().split { !$0.isLetter }

        for word in words {
            let token = String(word)
            if positiveWords.contains(token) { score += 1 }
            if negativeWords.contains(token) { score -= 1 }
        }

        if score > 0 {
            realTimeResult = .positive
        } else if score < 0 {
            realTimeResult = .negative
        } else {
            realTimeResult = .neutral
        }
    }
}

struct TestCasesView: View {
    @ObservedObject var viewModel: AnalysisViewModel
    @Binding var inputText: String

    let testCases = [
        ("Позитивный", "Я очень доволен покупкой! Отличный сервис и быстрая доставка. Рекомендую всем!"),
        ("Негативный", "Ужасный продукт, сломался через день. Деньги на ветер, больше никогда не куплю."),
        ("Нейтральный", "Приобрел товар для тестирования. Качество стандартное, доставка заняла 3 дня."),
        ("Токсичный", "Ты полный идиот, если думаешь, что это работает!")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Тестовые примеры:")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(testCases, id: \.0) { title, text in
                        Button(action: {
                            inputText = text
                            viewModel.analyzeText(text)
                        }) {
                            Text(title)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .multilineTextAlignment(.center)
                                .frame(width: 100, height: 80)
                                .background(Color(nsColor: .controlBackgroundColor))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct HistoryView: View {
    @ObservedObject var viewModel: AnalysisViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.history) { result in
                    HistoryRow(result: result)
                }
                .onDelete(perform: viewModel.deleteHistory)
            }
            .navigationTitle("История анализов")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
        .frame(minWidth: 480, minHeight: 400)
    }
}

struct HistoryRow: View {
    let result: TextAnalysisResult

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(result.text.prefix(50) + (result.text.count > 50 ? "..." : ""))
                    .font(.caption)
                    .lineLimit(2)

                HStack {
                    Text(result.sentiment.rawValue)
                        .font(.caption)
                        .foregroundStyle(result.sentiment.color)
                    Spacer()
                    Text(result.timestamp, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
