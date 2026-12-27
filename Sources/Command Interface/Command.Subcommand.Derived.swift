#if Interface
    public import Argument
    public import Command

    extension Command.Subcommand {
        // UNFROZEN: a declaration of a subcommand that gains settings.
        public struct Derived<Root: Sendable>: Sendable {
            public let name: String
            public let help: Argument.Help
            public let parsing: @Sendable ([String]) throws(Command.Error) -> Root
            public let rendering: @Sendable (inout String, String) -> Void
            public let completing: (@Sendable () -> Command.Completion.Node)?

            @inlinable
            public init(
                name: String,
                help: Argument.Help = .init(),
                parsing: @escaping @Sendable ([String]) throws(Command.Error) -> Root,
                rendering: @escaping @Sendable (inout String, String) -> Void,
                completing: (@Sendable () -> Command.Completion.Node)? = nil
            ) {
                self.name = name
                self.help = help
                self.parsing = parsing
                self.rendering = rendering
                self.completing = completing
            }
        }
    }

    extension Command.Subcommand.Derived: Command.Subcommand.Binding {
        public var aliases: [String] { [] }

        public var visibility: Argument.Visibility { .visible }

        public var isDefault: Bool { false }

        public func parse(subArgv: [String]) throws(Command.Error) -> Root {
            try parsing(subArgv)
        }

        public func render(into buffer: inout String, titled name: String) {
            rendering(&buffer, name)
        }

        public func completion() -> Command.Completion.Node {
            completing?() ?? Command.Completion.Node(name: name, abstract: help.abstract)
        }
    }

    extension Command.Subcommand.Derived {
        public func map<Whole: Sendable>(_ transform: @escaping @Sendable (Root) -> Whole) -> Command.Subcommand.Derived<Whole> {
            let parsing = self.parsing
            return Command.Subcommand.Derived<Whole>(
                name: name,
                help: help,
                parsing: { argv throws(Command.Error) in transform(try parsing(argv)) },
                rendering: rendering,
                completing: completing
            )
        }

        public static func render(
            _ subcommands: [Self],
            titled name: String,
            discussion: String = "",
            into buffer: inout String,
            layout: Command.Layout = .init()
        ) {
            layout.usage(name, ["<subcommand>"], into: &buffer)
            Command.Values.paragraph(discussion, layout: layout, into: &buffer)
            buffer += "\nSUBCOMMANDS:\n"
            layout.table(
                subcommands.filter { $0.visibility == .visible }.map { ($0.name, $0.help.abstract) },
                into: &buffer
            )
        }

        public static func group(_ subcommands: [Self]) -> Command.Subcommand.Group<Root> {
            Command.Subcommand.Group<Root> {
                for subcommand in subcommands {
                    subcommand
                }
            }
        }

        static func list(
            _ group: Command.Subcommand.Group<Root>,
            layout: Command.Layout,
            into buffer: inout String
        ) {
            buffer += "\nSUBCOMMANDS:\n"
            layout.table(
                group.bindings.filter { $0.visibility == .visible }.map { ($0.name, $0.help.abstract) },
                into: &buffer
            )
        }
    }
#endif
