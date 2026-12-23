#if Interface
    public import Argument
    public import Command

    extension Command {
        // UNFROZEN: what a command line says of one field of an input, which grows with what it can say.
        public struct Field: Sendable {
            public var key: String
            public var help: String
            public var placeholder: String?
            public var environment: [Argument.Environment.Variable.Name]
            public var isArgument: Bool

            public init(
                _ key: String,
                _ help: String = "",
                placeholder: String? = nil,
                environment: [Argument.Environment.Variable.Name] = [],
                isArgument: Bool = false
            ) {
                self.key = key
                self.help = help
                self.placeholder = placeholder
                self.environment = environment
                self.isArgument = isArgument
            }
        }
    }

    extension Command.Field: Swift.Equatable {}
    extension Command.Field: Swift.Hashable {}
#endif
