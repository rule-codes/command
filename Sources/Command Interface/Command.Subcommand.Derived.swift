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
        public static func render(
            _ subcommands: [Self],
            titled name: String,
            discussion: String = "",
            into buffer: inout String
        ) {
            buffer += "USAGE: "
            buffer += name
            buffer += " <subcommand>\n"
            Command.Values.paragraph(discussion, into: &buffer)
            buffer += "\nSUBCOMMANDS:\n"
            var width = 0
            for subcommand in subcommands where subcommand.visibility == .visible {
                width = Swift.max(width, subcommand.name.count)
            }
            for subcommand in subcommands where subcommand.visibility == .visible {
                row(subcommand.name, subcommand.help.abstract, width: width, into: &buffer)
            }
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
            var width = 0
            for subcommand in group.bindings where subcommand.visibility == .visible {
                width = Swift.max(width, subcommand.name.count)
            }
            for subcommand in group.bindings where subcommand.visibility == .visible {
                row(subcommand.name, subcommand.help.abstract, width: width, into: &buffer)
            }
        }

        static func row(_ name: String, _ abstract: String, width: Int, into buffer: inout String) {
            buffer += "  "
            buffer += name
            if !abstract.isEmpty {
                for _ in 0..<(width - name.count + 2) { buffer += " " }
                buffer += abstract
            }
            buffer += "\n"
        }
    }
#endif
