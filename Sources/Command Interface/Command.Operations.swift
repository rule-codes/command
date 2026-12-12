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
                of root: Root,
                at path: Interface::Interface.Path<Root, Owner>,
                descriptions: [Command.Description]
            ) -> [Command.Subcommand.Derived<Command.Invocation>]
        }
    }

    extension Interface::Interface.Empty: Command.Operations
    where Owner: Interface::Interface.Structured {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            at path: Interface::Interface.Path<Root, Owner>,
            descriptions: [Command.Description]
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
            of root: Root,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description]
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            [subcommand(of: root, at: path, descriptions: descriptions)]
                + Tail.subcommands(of: root, at: path, descriptions: descriptions)
        }

        static func subcommand<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description]
        ) -> Command.Subcommand.Derived<Command.Invocation> {
            let members: [JSON.Shape.Member] =
                if case .object(let members) = Head.Input.coder.shape {
                    members
                } else {
                    []
                }
            let abstract = Command.Description.text(for: Head.self, under: path.names, in: descriptions)
            return Command.Subcommand.Derived(
                name: Head.name,
                help: Argument.Help(abstract: abstract),
                parsing: { argv throws(Command.Error) in
                    let arguments = try Command.Values.parse(argv, members: members).json(members)
                    return Command.Invocation { () async throws(Command.Error) -> String in
                        switch await Head.serve(arguments, on: path.child(of: root)) {
                        case .invalid(let error):
                            throw .validationFailed(reason: "\(error)")

                        case .failed(let error):
                            throw .exit(code: 1, message: "Error: \(error)")

                        case .returned(let value):
                            return value?.serialize() ?? ""
                        }
                    }
                },
                rendering: { buffer, name in
                    Command.Values.render(members, titled: name, abstract: abstract, into: &buffer)
                }
            )
        }
    }
#endif
