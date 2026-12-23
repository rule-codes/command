extension Command.Completion {

    // UNFROZEN: a record of an option that gains fields.
    public struct Option: Sendable, Hashable, Equatable {

        public let spellings: [String]

        public let abstract: String

        public let value: Command.Completion.Value?

        public init(
            spellings: [String],
            abstract: String = "",
            value: Command.Completion.Value? = nil
        ) {
            self.spellings = spellings
            self.abstract = abstract
            self.value = value
        }
    }
}
