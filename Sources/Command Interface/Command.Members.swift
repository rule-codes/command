#if Interface
    import Argument
    public import Command
    public import Interface

    extension Command {
        public protocol Members: Interface::Interface.List.Members {
            static func subcommands<Root: Interface::Interface.Structured & Sendable>(
                of root: @escaping @Sendable () throws(Command.Error) -> Root,
                below path: Interface::Interface.Path<Root, Parent>,
                descriptions: [Command.Description],
                failure: @escaping @Sendable (any Swift.Error) -> Int32
            ) -> [Command.Subcommand.Derived<Command.Invocation>]
        }
    }

    extension Interface::Interface.Empty: Command.Members
    where Owner: Interface::Interface.Structured {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: @escaping @Sendable () throws(Command.Error) -> Root,
            below path: Interface::Interface.Path<Root, Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            []
        }
    }

    extension Interface::Interface.Cons: Command.Members
    where
        Head: Interface::Interface.Member,
        Head.Value.Structure.Offered.Operations: Command.Operations,
        Head.Value.Structure.Offered.Members: Command.Members,
        Tail: Command.Members,
        Tail.Parent == Head.Owner
    {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: @escaping @Sendable () throws(Command.Error) -> Root,
            below path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            let child = path.appending(Head.self)
            let subcommands =
                Head.Value.Structure.Offered.Operations.subcommands(of: root, at: child, descriptions: descriptions, failure: failure)
                + Head.Value.Structure.Offered.Members.subcommands(of: root, below: child, descriptions: descriptions, failure: failure)
            let description = Command.Description.find(for: Head.self, under: path.names, in: descriptions)
            let discussion = description?.discussion ?? ""
            let derived = Command.Subcommand.Derived<Command.Invocation>(
                name: Head.name,
                help: Argument.Help(abstract: description?.text ?? "", discussion: discussion),
                parsing: { argv throws(Command.Error) in
                    try Command.Invocation.dispatch(
                        argv,
                        name: child.names.joined(separator: " "),
                        among: Command.Subcommand.Derived.group(subcommands)
                    )
                },
                rendering: { buffer, name in
                    Command.Subcommand.Derived.render(subcommands, titled: name, discussion: discussion, into: &buffer)
                },
                completing: {
                    Command.Completion.Node(
                        name: Head.name,
                        abstract: description?.text ?? "",
                        options: [.help],
                        subcommands: subcommands.map { $0.completion() }
                    )
                }
            )
            return [derived] + Tail.subcommands(of: root, below: path, descriptions: descriptions, failure: failure)
        }
    }

    extension Interface::Interface.Join: Command.Members
    where Left: Command.Members, Right: Command.Members, Right.Parent == Left.Parent {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: @escaping @Sendable () throws(Command.Error) -> Root,
            below path: Interface::Interface.Path<Root, Left.Parent>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            Left.subcommands(of: root, below: path, descriptions: descriptions, failure: failure)
                + Right.subcommands(of: root, below: path, descriptions: descriptions, failure: failure)
        }
    }
#endif
