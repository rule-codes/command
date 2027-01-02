#if Interface
    public import Command
    public import Command_Interface
    public import Interface

    extension Command.Laws {
        public static func operations<Operations: Command.Operations>(_: Operations.Type) -> Bool where Operations.Owner: Sendable {
            holds(Operations.subcommands(of: closed(), at: .root, descriptions: [], failure: { _ in 1 }))
        }

        public static func members<Members: Command.Members>(_: Members.Type) -> Bool where Members.Parent: Sendable {
            holds(Members.subcommands(of: closed(), below: .root, descriptions: [], failure: { _ in 1 }))
        }

        private static func closed<Root: Interface::Interface.Structured & Sendable>() -> Command.Scope<Root> {
            Command.Scope { _, _ throws(Command.Error) in throw .validationFailed(reason: "no subcommand is run") }
        }

        private static func holds(_ subcommands: [Command.Subcommand.Derived<Command.Invocation>]) -> Bool {
            isDistinct(subcommands.map(\.name)) && subcommands.allSatisfy { completion(of: $0) && rendering(of: $0) }
        }
    }
#endif
