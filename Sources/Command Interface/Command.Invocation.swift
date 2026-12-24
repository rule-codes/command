#if Interface
    public import Command
    public import Interface
    public import JSON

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
            descriptions: [Command.Description] = [],
            beside: Command.Subcommand.Group<Self> = .init {},
            failure: @escaping @Sendable (any Swift.Error) -> Int32 = { _ in 1 }
        ) throws(Command.Error) -> Self
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Members: Command.Members
        {
            try read(argv, name: name, members: [], fields: [], descriptions: descriptions, beside: beside, failure: failure) { _ in
                implementation
            }
        }

        public static func parse<Options: JSON.Coded, Root: Interface::Interface.Structured & Sendable>(
            _ argv: [String],
            name: String,
            options: Options.Type,
            fields: [Command.Field] = [],
            descriptions: [Command.Description] = [],
            beside: Command.Subcommand.Group<Self> = .init {},
            failure: @escaping @Sendable (any Swift.Error) -> Int32 = { _ in 1 },
            of make: @escaping @Sendable (Options) throws(Command.Error) -> Root
        ) throws(Command.Error) -> Self
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Members: Command.Members
        {
            let members: [JSON.Shape.Member] =
                if case .object(let members) = Options.coder.shape {
                    members
                } else {
                    []
                }
            precondition(
                members.allSatisfy { !Command.Values.field(for: $0, in: fields).isArgument },
                "an option of the whole command has a name"
            )
            return try read(
                argv,
                name: name,
                members: members,
                fields: fields,
                descriptions: descriptions,
                beside: beside,
                failure: failure
            ) { arguments throws(Command.Error) in
                let options: Options
                do throws(JSON.Error) {
                    options = try Options.deserialize(arguments)
                } catch {
                    throw .validationFailed(reason: "\(error)")
                }
                return try make(options)
            }
        }

        static func read<Root: Interface::Interface.Structured & Sendable>(
            _ argv: [String],
            name: String,
            members: [JSON.Shape.Member],
            fields: [Command.Field],
            descriptions: [Command.Description],
            beside: Command.Subcommand.Group<Self>,
            failure: @escaping @Sendable (any Swift.Error) -> Int32,
            root: @escaping @Sendable (JSON) throws(Command.Error) -> Root
        ) throws(Command.Error) -> Self
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Members: Command.Members
        {
            if let shell = Command.requested(by: argv) {
                let derived = subcommands(
                    at: { () throws(Command.Error) in try root(.object([])) },
                    descriptions: descriptions,
                    failure: failure
                )
                let script = Command.Completion.Node(
                    name: name,
                    members: members,
                    fields: fields,
                    subcommands: derived.map { $0.completion() }
                        + beside.bindings.filter { $0.visibility == .visible }.map { $0.completion() }
                ).script(for: shell)
                return Self { String(script.dropLast()) }
            }
            let boundary = Command.Values.boundary(argv, members: members)
            var values: Command.Values?
            do throws(Command.Error) {
                values = try Command.Values.parse(Array(argv[..<boundary]), members: members, fields: fields)
            } catch {
                guard case .helpRequested = error else { throw error }
            }
            let given = values ?? .init()
            let derived = subcommands(
                at: { () throws(Command.Error) in try root(try given.json(members)) },
                descriptions: descriptions,
                failure: failure
            )
            let group = Command.Subcommand.Group<Self> {
                Command.Subcommand.Derived.group(derived)
                beside
            }
            do throws(Command.Error) {
                guard values != nil else { throw .helpRequested }
                return try dispatch(Array(argv[boundary...]), name: name, among: group)
            } catch {
                guard case .helpRequested = error else { throw error }
                let layout = Command.Layout()
                var help = ""
                layout.usage(name, Command.Values.usage(members, fields) + ["<subcommand>"], into: &help)
                Command.Values.sections(members, fields, layout: layout, into: &help)
                Command.Subcommand.Derived<Self>.list(group, layout: layout, into: &help)
                throw .helpRequestedForSubcommand(name: name, rendered: help)
            }
        }

        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of implementation: Root,
            descriptions: [Command.Description] = [],
            failure: @escaping @Sendable (any Swift.Error) -> Int32 = { _ in 1 }
        ) -> [Command.Subcommand.Derived<Self>]
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Members: Command.Members
        {
            subcommands(at: { () throws(Command.Error) in implementation }, descriptions: descriptions, failure: failure)
        }

        static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            at root: @escaping @Sendable () throws(Command.Error) -> Root,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Self>]
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Members: Command.Members
        {
            Root.Structure.Operations.subcommands(of: root, at: .root, descriptions: descriptions, failure: failure)
                + Root.Structure.Members.subcommands(of: root, below: .root, descriptions: descriptions, failure: failure)
        }

        static let unchosen = Self { "" }

        static func dispatch(
            _ argv: [String],
            name: String,
            among group: Command.Subcommand.Group<Self>
        ) throws(Command.Error) -> Self {
            var parser = try Command.Schema.Parser<Self>(
                argv: argv,
                rootName: name,
                root: unchosen
            )
            try Command.Schema.Definition<Self> { group }.accept(&parser)
            try parser.finalize()
            return parser.root
        }
    }
#endif
