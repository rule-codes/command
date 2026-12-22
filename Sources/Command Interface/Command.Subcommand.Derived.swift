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

            @inlinable
            public init(
                name: String,
                help: Argument.Help = .init(),
                parsing: @escaping @Sendable ([String]) throws(Command.Error) -> Root,
                rendering: @escaping @Sendable (inout String, String) -> Void
            ) {
                self.name = name
                self.help = help
                self.parsing = parsing
                self.rendering = rendering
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
    }

    extension Command.Subcommand.Derived {
        public static func render(
            _ subcommands: [Self],
            titled name: String,
            discussion: String = "",
            into buffer: inout String
        ) {
            buffer += "USAGE: \(name) <subcommand>\n"
            if !discussion.isEmpty {
                buffer += "\n\(discussion)\n"
            }
            list(group(subcommands), into: &buffer)
        }

        static func group(_ subcommands: [Self]) -> Command.Subcommand.Group<Root> {
            Command.Subcommand.Group<Root> {
                for subcommand in subcommands {
                    subcommand
                }
            }
        }

        static func list(_ group: Command.Subcommand.Group<Root>, into buffer: inout String) {
            buffer += "\nSUBCOMMANDS:\n"
            let visible = group.bindings.filter { $0.visibility == .visible }
            let width = visible.reduce(0) { Swift.max($0, $1.name.count) }
            for subcommand in visible {
                let abstract = subcommand.help.abstract
                buffer += "  \(subcommand.name)"
                if !abstract.isEmpty {
                    buffer += String(repeating: " ", count: width - subcommand.name.count + 2) + abstract
                }
                buffer += "\n"
            }
        }
    }
#endif
