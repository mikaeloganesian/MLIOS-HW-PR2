import NaturalLanguage

class SentimentAnalyzer {
    func analyze(_ text: String) async throws -> TextAnalysisResult {
        var details: [TextAnalysisResult.AnalysisDetail] = []

        let language = try await detectLanguage(text)
        details.append(.init(title: "Язык", value: language, type: .info))

        let (wordCount, sentences) = try await tokenize(text)
        details.append(.init(
            title: "Статистика",
            value: "\(wordCount) слов, \(sentences) предложений",
            type: .info
        ))

        let (sentiment, confidence) = try await analyzeSentiment(text)
        details.append(.init(
            title: "Тональность",
            value: sentiment.rawValue,
            type: .success
        ))

        let posDetails = try await analyzePartsOfSpeech(text)
        details.append(contentsOf: posDetails)

        let entities = try await findNamedEntities(text)
        if !entities.isEmpty {
            details.append(.init(
                title: "Именованные сущности",
                value: entities.joined(separator: ", "),
                type: .info
            ))
        }

        let isToxic = try await checkToxicity(text)
        if isToxic {
            details.append(.init(
                title: "Предупреждение",
                value: "Обнаружен потенциально токсичный контент",
                type: .warning
            ))
        }

        return TextAnalysisResult(
            text: text,
            sentiment: sentiment,
            confidence: confidence,
            language: language,
            wordCount: wordCount,
            entities: entities,
            details: details,
            timestamp: Date()
        )
    }

    private func detectLanguage(_ text: String) async -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let language = recognizer.dominantLanguage else {
            return "Не определен"
        }
        return language.rawValue
    }

    private func tokenize(_ text: String) async -> (wordCount: Int, sentenceCount: Int) {
        let tagger = NLTagger(tagSchemes: [.tokenType])
        tagger.string = text

        var wordCount = 0
        var sentenceCount = 0

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .word,
            scheme: .tokenType,
            options: [.omitPunctuation, .omitWhitespace]
        ) { _, _ in
            wordCount += 1
            return true
        }

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .sentence,
            scheme: .tokenType
        ) { _, _ in
            sentenceCount += 1
            return true
        }

        return (wordCount, sentenceCount)
    }

    private func analyzeSentiment(_ text: String) async throws -> (Sentiment, Double) {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text

        if let sentimentTag = tagger.tag(at: text.startIndex, unit: .paragraph, scheme: .sentimentScore).0,
           let score = Double(sentimentTag.rawValue) {
            let sentiment: Sentiment
            switch score {
            case 0.3...:
                sentiment = .positive
            case -0.3..<0.3:
                sentiment = .neutral
            default:
                sentiment = .negative
            }
            return (sentiment, abs(score))
        }

        return analyzeWithKeywordFallback(text)
    }

    private func analyzeWithKeywordFallback(_ text: String) -> (Sentiment, Double) {
        let positiveWords = ["хорошо", "отлично", "супер", "нравится", "доволен", "счастлив", "рекомендую"]
        let negativeWords = ["плохо", "ужасно", "кошмар", "ненавижу", "сломался", "разочарован"]

        var score = 0
        let words = text.lowercased().split { !$0.isLetter }

        for word in words {
            let token = String(word)
            if positiveWords.contains(token) { score += 1 }
            if negativeWords.contains(token) { score -= 1 }
        }

        if score > 0 {
            return (.positive, min(Double(score) / 3.0, 1.0))
        }
        if score < 0 {
            return (.negative, min(Double(abs(score)) / 3.0, 1.0))
        }
        return (.neutral, 0.5)
    }

    private func analyzePartsOfSpeech(_ text: String) async -> [TextAnalysisResult.AnalysisDetail] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass])
        tagger.string = text

        var posCount: [String: Int] = [:]

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .word,
            scheme: .lexicalClass,
            options: [.omitPunctuation, .omitWhitespace]
        ) { tag, _ in
            if let tag {
                posCount[tag.rawValue, default: 0] += 1
            }
            return true
        }

        return posCount.map {
            TextAnalysisResult.AnalysisDetail(
                title: "Часть речи: \($0.key)",
                value: "\($0.value)",
                type: .info
            )
        }
    }

    private func findNamedEntities(_ text: String) async -> [String] {
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = text

        var entities: [String] = []

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .word,
            scheme: .nameType,
            options: [.joinNames]
        ) { tag, range in
            if let tag, tag != .otherWord {
                let entity = String(text[range])
                entities.append("\(entity) (\(tag.rawValue))")
            }
            return true
        }

        return entities
    }

    private func checkToxicity(_ text: String) async -> Bool {
        let toxicPatterns = [
            "идиот", "дурак", "тупой", "ненавижу", "убей", "сдохни"
        ]
        let lowercasedText = text.lowercased()
        return toxicPatterns.contains { lowercasedText.contains($0) }
    }
}
