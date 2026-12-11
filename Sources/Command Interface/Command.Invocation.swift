#if Interface
    public import Command
    public import Interface

    extension Command {
        @frozen public struct Invocation: Sendable {
            public let run: @Sendable () async throws(Command.Error) -> String

            @inlinable
            public init(run: @escaping @Sendable () async throws(Command.Error) -> String) {
                self.run = run
            }
        }
    }

    extension Command.Invocation {
        public static func parse<Root: Interface::Interface.Structured & Sendable>(
            _ argv: [String],
            of implementation: Root,
            name: String,
            descriptions: [Command.Description] = []
        ) throws(Command.Error) -> Self
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Operations.Owner == Root,
            Root.Structure.Members: Command.Members,
            Root.Structure.Members.Parent == Root
        {
            try dispatch(argv, name: name, among: subcommands(of: implementation, descriptions: descriptions))
        }

        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of implementation: Root,
            descriptions: [Command.Description] = []
        ) -> [Command.Subcommand.Derived<Self>]
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Operations.Owner == Root,
            Root.Structure.Members: Command.Members,
            Root.Structure.Members.Parent == Root
        {
            Root.Structure.Operations.subcommands(of: implementation, at: .root, descriptions: descriptions)
                + Root.Structure.Members.subcommands(of: implementation, below: .root, descriptions: descriptions)
        }

        static func dispatch(
            _ argv: [String],
            name: String,
            among subcommands: [Command.Subcommand.Derived<Self>]
        ) throws(Command.Error) -> Self {
            var parser = Command.Schema.Parser<Self>(
                tokens: try Command.Tokenizer().tokenize(argv),
                argv: argv,
                rootName: name,
                root: Self { "" }
            )
            let group = Command.Subcommand.Group<Self>(bindings: subcommands.map { $0 })
            try Command.Schema.Definition<Self>(nodes: [group]).accept(&parser)
            try parser.finalize()
            return parser.root
        }
    }
#endif
