#if Interface
    import Argument
    public import Command
    public import Interface

    extension Command {
        public protocol Members {
            associatedtype Parent: Interface::Interface.Structured

            static func subcommands<Root: Interface::Interface.Structured & Sendable>(
                of root: Root,
                below path: Interface::Interface.Path<Root, Parent>,
                descriptions: [Command.Description]
            ) -> [Command.Subcommand.Derived<Command.Invocation>]
        }
    }

    extension Interface::Interface.Empty: Command.Members
    where Owner: Interface::Interface.Structured {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            below path: Interface::Interface.Path<Root, Owner>,
            descriptions: [Command.Description]
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            []
        }
    }

    extension Interface::Interface.Cons: Command.Members
    where
        Head: Interface::Interface.Member,
        Head.Value.Structure.Operations: Command.Operations,
        Head.Value.Structure.Operations.Owner == Head.Value,
        Head.Value.Structure.Members: Command.Members,
        Head.Value.Structure.Members.Parent == Head.Value,
        Tail: Command.Members,
        Tail.Parent == Head.Owner
    {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            below path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description]
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            let child = path.appending(Head.self)
            let subcommands =
                Head.Value.Structure.Operations.subcommands(of: root, at: child, descriptions: descriptions)
                + Head.Value.Structure.Members.subcommands(of: root, below: child, descriptions: descriptions)
            let abstract = Command.Description.text(for: Head.self, under: path.names, in: descriptions)
            let derived = Command.Subcommand.Derived<Command.Invocation>(
                name: Head.name,
                help: Argument.Help(abstract: abstract),
                parsing: { argv throws(Command.Error) in
                    try Command.Invocation.dispatch(argv, name: child.names.joined(separator: " "), among: subcommands)
                },
                rendering: { buffer, name in
                    Command.Subcommand.Derived.render(subcommands, titled: name, into: &buffer)
                }
            )
            return [derived] + Tail.subcommands(of: root, below: path, descriptions: descriptions)
        }
    }
#endif
