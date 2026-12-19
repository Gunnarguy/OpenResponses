import Foundation

/// What an answer cost in dollars, estimated from its token counts and OpenAI's published prices (3.3, part of
/// OpenResponses Pro; the token counts themselves stay free).
///
/// Prices: the Standard table on https://developers.openai.com/api/docs/pricing, read 2026-12-19, in US dollars per
/// one million tokens, for every model in `Resources/ModelCatalog/ModelCatalog.json` (`current` and `earlier`) that
/// the page prices. The table is built into the app, so a price OpenAI changes later is wrong here until the next
/// release; every place that shows a figure calls it an estimate.
///
/// How the counts are billed (prompt caching guide, https://developers.openai.com/api/docs/guides/prompt-caching,
/// read 2026-12-19): `input_tokens` includes the cached and the written tokens, so ordinary input is
/// input - cached - written. Cached tokens are billed at the cached-input price, 30-minute writes at the "30m write"
/// price (1.25 times input) and 12-hour writes at the "12h write" price (2.5 times input).
///
/// Long context (pricing page): a request with more than 272,000 input tokens, cached input included, is billed at
/// the Long rates for all of its input and output.
///
/// Not included, because the answer's saved counts do not say: the Fast, Ultrafast, Flex and Batch rates (Standard
/// is assumed), the 10% regional processing surcharge, per-call tool fees (web search, file search, containers) and
/// image generation.
nonisolated enum ModelPricing {
    /// The date the prices were read, shown with the estimate.
    static let readOn = "December 19, 2026"

    /// The footnote under a conversation's estimate.
    static let footnote = "Estimated from OpenAI's Standard token prices, read \(readOn). Fast, Flex and Batch rates, regional surcharges, tool call fees and image generation are not included, and an answer that took more than one request is priced as one, so your OpenAI bill can differ."

    /// US dollars per one million tokens.
    struct Rates: Equatable, Sendable {
        var input: Double
        /// nil where the page lists no cached price ("-"): cached tokens are then counted at the input price.
        var cachedInput: Double?
        /// nil where the page lists no write price: writes are then counted at the input price.
        var write30m: Double?
        var write12h: Double?
        var output: Double
    }

    struct Price: Equatable, Sendable {
        var short: Rates
        /// Rates for a request over `longContextThreshold` input tokens; nil where the page has one rate.
        var long: Rates?
    }

    static let longContextThreshold = 272_000

    private static func tiered(
        _ input: Double, _ output: Double, _ cached: Double?, _ write30m: Double?, _ write12h: Double?,
        long: (Double, Double, Double?, Double?, Double?)
    ) -> Price {
        Price(
            short: Rates(input: input, cachedInput: cached, write30m: write30m, write12h: write12h, output: output),
            long: Rates(input: long.0, cachedInput: long.2, write30m: long.3, write12h: long.4, output: long.1))
    }

    private static func flat(_ input: Double, _ output: Double, _ cached: Double?) -> Price {
        Price(short: Rates(input: input, cachedInput: cached, write30m: nil, write12h: nil, output: output), long: nil)
    }

    /// Standard prices, in the page's column order: input, output, cached input, 30m write, 12h write.
    static let table: [String: Price] = [
        "gpt-6.3-astra": tiered(8.00, 40.00, 0.40, 10.00, 20.00, long: (16.00, 60.00, 0.80, 20.00, 40.00)),
        "gpt-6.2-sol": tiered(2.00, 10.00, 0.10, 2.50, 5.00, long: (4.00, 15.00, 0.20, 5.00, 10.00)),
        "gpt-6.1-terra": tiered(1.00, 5.00, 0.05, 1.25, 2.50, long: (2.00, 7.50, 0.10, 2.50, 5.00)),
        "gpt-6-luna": tiered(0.10, 0.50, 0.01, 0.125, 0.25, long: (0.20, 0.75, 0.02, 0.25, 0.50)),
        "gpt-6.2-astra": tiered(8.00, 40.00, 0.40, 10.00, 20.00, long: (16.00, 60.00, 0.80, 20.00, 40.00)),
        "gpt-6-astra": tiered(10.00, 50.00, 1.00, 12.50, 25.00, long: (20.00, 75.00, 2.00, 25.00, 50.00)),
        "gpt-6.1-sol": tiered(2.00, 10.00, 0.10, 2.50, 5.00, long: (4.00, 15.00, 0.20, 5.00, 10.00)),
        "gpt-6-sol": tiered(2.00, 10.00, 0.20, 2.50, 5.00, long: (4.00, 15.00, 0.40, 5.00, 10.00)),
        "gpt-5.6-sol": tiered(5.00, 30.00, 0.50, 6.25, 12.50, long: (10.00, 45.00, 1.00, 12.50, 25.00)),
        "gpt-5.6-terra": tiered(2.00, 12.00, 0.20, 2.50, 5.00, long: (4.00, 18.00, 0.40, 5.00, 10.00)),
        "gpt-5.6-luna": tiered(0.20, 1.20, 0.02, 0.25, 0.50, long: (0.40, 1.80, 0.04, 0.50, 1.00)),
        "gpt-5.5": tiered(5.00, 30.00, 0.50, nil, nil, long: (10.00, 45.00, 1.00, nil, nil)),
        "gpt-5.5-pro": tiered(30.00, 180.00, nil, nil, nil, long: (60.00, 270.00, nil, nil, nil)),
        "gpt-5.4": tiered(2.50, 15.00, 0.25, nil, nil, long: (5.00, 22.50, 0.50, nil, nil)),
        "gpt-5.4-pro": tiered(30.00, 180.00, nil, nil, nil, long: (60.00, 270.00, nil, nil, nil)),
        "gpt-5.4-mini": flat(0.75, 4.50, 0.075),
        "gpt-5.4-nano": flat(0.20, 1.25, 0.02),
        "gpt-5.2": flat(1.75, 14.00, 0.175),
        "gpt-5.2-pro": flat(21.00, 168.00, nil),
        "gpt-5.1": flat(1.25, 10.00, 0.125),
        "gpt-4.1": flat(2.00, 8.00, 0.50),
        "gpt-4.1-mini": flat(0.40, 1.60, 0.10),
        "gpt-4o": flat(2.50, 10.00, 1.25),
        "gpt-4o-mini": flat(0.15, 0.60, 0.075),
    ]

    /// The price for a model as a request or a response names it: the name itself, or the name without its
    /// snapshot date ("gpt-6.2-sol-2026-11-17"). nil for a model the table does not hold; no guessing from a
    /// similar name, because "gpt-5.4-mini" and "gpt-5.4" differ by a factor of three.
    static func price(for model: String?) -> Price? {
        guard let name = model?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !name.isEmpty else { return nil }
        if let price = table[name] { return price }
        if let dated = name.range(of: #"-\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) {
            return table[String(name[..<dated.lowerBound])]
        }
        return nil
    }

    /// Dollars for one request. `input` is the API's `input_tokens` (cached and written tokens included);
    /// `cacheWrite` is every written token and `cacheWrite12h` the part of it written for 12 hours.
    /// nil for a model without a price.
    static func cost(
        model: String?, input: Int, cachedInput: Int = 0, cacheWrite: Int = 0, cacheWrite12h: Int = 0, output: Int
    ) -> Double? {
        guard let price = price(for: model) else { return nil }
        let rates = input > longContextThreshold ? (price.long ?? price.short) : price.short
        let cached = min(max(cachedInput, 0), max(input, 0))
        let written = min(max(cacheWrite, 0), max(input, 0) - cached)
        let written12h = min(max(cacheWrite12h, 0), written)
        let written30m = written - written12h
        let ordinary = max(input, 0) - cached - written
        let dollarsPerMillion =
            Double(ordinary) * rates.input
            + Double(cached) * (rates.cachedInput ?? rates.input)
            + Double(written30m) * (rates.write30m ?? rates.input)
            + Double(written12h) * (rates.write12h ?? rates.input)
            + Double(max(output, 0)) * rates.output
        return dollarsPerMillion / 1_000_000
    }

    /// Dollars for one answer, from the counts saved with it. nil while the answer is still streaming (no final
    /// counts yet), when it was saved before 3.3 (no model recorded) and for a model without a price.
    static func cost(of usage: TokenUsage?) -> Double? {
        guard let usage, let input = usage.input, let output = usage.output else { return nil }
        return cost(
            model: usage.model, input: input, cachedInput: usage.cachedInput ?? 0, cacheWrite: usage.cacheWrite ?? 0,
            cacheWrite12h: usage.cacheWrite12h ?? 0, output: output)
    }

    /// A conversation's total: the sum over the answers that can be priced. `answers` counts the answers that
    /// reported final token counts, so the caller can say when the total covers only some of them.
    struct ConversationCost: Equatable, Sendable {
        var dollars: Double
        var priced: Int
        var answers: Int

        /// "$0.0123", or "$0.0123 for 3 of 5 answers" when some answers could not be priced.
        var text: String {
            priced == answers ? ModelPricing.format(dollars) : "\(ModelPricing.format(dollars)) for \(priced) of \(answers) answers"
        }
    }

    /// nil when no answer in the conversation can be priced.
    static func conversationCost(_ messages: [ChatMessage]) -> ConversationCost? {
        var total = 0.0
        var priced = 0
        var answers = 0
        for message in messages where message.role == .assistant {
            guard let usage = message.tokenUsage, usage.input != nil, usage.output != nil else { continue }
            answers += 1
            if let dollars = cost(of: usage) {
                total += dollars
                priced += 1
            }
        }
        return priced > 0 ? ConversationCost(dollars: total, priced: priced, answers: answers) : nil
    }

    /// "$1.23" from one dollar up, four decimals below it ("$0.0123"), and "under $0.0001" for less than that.
    static func format(_ dollars: Double) -> String {
        if dollars >= 1 { return String(format: "$%.2f", locale: Locale(identifier: "en_US_POSIX"), dollars) }
        if dollars > 0, dollars < 0.0001 { return "under $0.0001" }
        return String(format: "$%.4f", locale: Locale(identifier: "en_US_POSIX"), dollars)
    }
}
