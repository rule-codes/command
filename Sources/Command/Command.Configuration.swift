public import Version

extension Command {

    // UNFROZEN: a record of a command's description that gains fields.
    public struct Configuration: Sendable, Hashable, Equatable {

        public let name: String

        public let abstract: String

        public let discussion: String

        public let version: Version.Opaque?

        public let aliases: [String]

        @inlinable
        public init(
            name: String,
            abstract: String = "",
            discussion: String = "",
            version: Version.Opaque? = nil,
            aliases: [String] = []
        ) {
            self.name = name
            self.abstract = abstract
            self.discussion = discussion
            self.version = version
            self.aliases = aliases
        }
    }
}
