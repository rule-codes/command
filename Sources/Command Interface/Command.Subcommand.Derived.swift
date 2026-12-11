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
        public static func render(_ subcommands: [Self], titled name: String, into buffer: inout String) {
            buffer += "USAGE: \(name) <subcommand>\n\nSUBCOMMANDS:\n"
            let width = subcommands.lazy.map(\.name.count).max() ?? 0
            for subcommand in subcommands {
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
