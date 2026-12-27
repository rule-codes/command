#if Interface
    import Argument
    public import Command
    public import Interface
    public import JSON
    public import JSON_Operation
    public import Operation

    extension Command {
        public protocol Operations: Interface::Interface.List.Operations {
            static func subcommands<Root: Interface::Interface.Structured & Sendable>(
                of root: @escaping @Sendable () throws(Command.Error) -> Root,
                at path: Interface::Interface.Path<Root, Owner>,
                descriptions: [Command.Description],
                failure: @escaping @Sendable (any Swift.Error) -> Int32
            ) -> [Command.Subcommand.Derived<Command.Invocation>]
        }
    }

    extension Interface::Interface.Empty: Command.Operations
    where Owner: Interface::Interface.Structured {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: @escaping @Sendable () throws(Command.Error) -> Root,
            at path: Interface::Interface.Path<Root, Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            []
        }
    }

    extension Interface::Interface.Cons: Command.Operations
    where
        Head: Interface::Interface.Operation.Declared,
        Head.Input: JSON.Coded,
        Head.Returned: JSON.Service.Returning,
        Head.Returned.Output == Head.Output,
        Tail: Command.Operations,
        Tail.Owner == Head.Owner
    {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: @escaping @Sendable () throws(Command.Error) -> Root,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            [subcommand(of: root, at: path, descriptions: descriptions, failure: failure)]
                + Tail.subcommands(of: root, at: path, descriptions: descriptions, failure: failure)
        }

        static func subcommand<Root: Interface::Interface.Structured & Sendable>(
            of root: @escaping @Sendable () throws(Command.Error) -> Root,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> Command.Subcommand.Derived<Command.Invocation> {
            let members: [JSON.Shape.Member] =
                if case .object(let members) = Head.Input.coder.shape.unnamed {
                    members
                } else {
                    []
                }
            let description = Command.Description.find(for: Head.self, under: path.names, in: descriptions)
            let abstract = description?.text ?? ""
            let discussion = description?.discussion ?? ""
            let fields = description?.fields ?? []
            let output = description?.output ?? .json
            precondition(
                Set(fields.map(\.key)).isSubset(of: members.map(\.key)),
                "a field of \(Head.name) is declared that its input does not have"
            )
            return Command.Subcommand.Derived(
                name: Head.name,
                help: Argument.Help(abstract: abstract, discussion: discussion),
                parsing: { argv throws(Command.Error) in
                    let arguments = try Command.Values.parse(argv, members: members, fields: fields).json(members)
                    return Command.Invocation { () async throws(Command.Error) -> String in
                        let owner = path.child(of: try root())
                        switch await Head.serve(arguments, on: owner) {
                        case .invalid(let error):
                            throw .validationFailed(reason: "\(error)")

                        case .failed(let error):
                            throw .exit(code: failure(error), message: "Error: \(error)")

                        case .returned(let value):
                            return value.map(output.string) ?? ""
                        }
                    }
                },
                rendering: { buffer, name in
                    Command.Values.render(
                        members,
                        fields: fields,
                        titled: name,
                        abstract: abstract,
                        discussion: discussion,
                        into: &buffer
                    )
                },
                completing: {
                    Command.Completion.Node(name: Head.name, abstract: abstract, members: members, fields: fields)
                }
            )
        }
    }

    extension Interface::Interface.Join: Command.Operations
    where Left: Command.Operations, Right: Command.Operations, Right.Owner == Left.Owner {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: @escaping @Sendable () throws(Command.Error) -> Root,
            at path: Interface::Interface.Path<Root, Left.Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            Left.subcommands(of: root, at: path, descriptions: descriptions, failure: failure)
                + Right.subcommands(of: root, at: path, descriptions: descriptions, failure: failure)
        }
    }
#endif
