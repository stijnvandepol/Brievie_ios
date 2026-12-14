import Foundation

/// One value the server proposes for a document, with where it was read and how sure the AI is.
public struct Proposal: Equatable, Sendable {
    public let field: String
    /// 0 for values about the document; 1...n ties the values of one proposed action together.
    public let group: Int
    public let value: String
    /// The words in the letter the value was read from; empty for generated text.
    public let quote: String
    public let confidence: Decimal
    public let needsAttention: Bool
    public let provider: String
    public let model: String

    public init(
        field: String, group: Int, value: String, quote: String, confidence: Decimal, needsAttention: Bool,
        provider: String, model: String
    ) {
        self.field = field
        self.group = group
        self.value = value
        self.quote = quote
        self.confidence = confidence
        self.needsAttention = needsAttention
        self.provider = provider
        self.model = model
    }
}
