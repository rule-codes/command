#if Interface
    import Argument
    public import Command
    public import Interface
    public import JSON
    public import Operation

    extension Command {
        public protocol Operations {
            associatedtype Owner: Interface::Interface.Structured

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
        Head.Returned: Command.Returning,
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
                        let input: Head.Input
                        do throws(JSON.Error) {
                            input = try Head.Input.deserialize(arguments)
                        } catch {
                            throw .validationFailed(reason: "\(error)")
                        }
                        do throws(Head.Failure) {
                            return Head.Returned.text(of: try await Head.run(path.child(of: root), input))
                        } catch {
                            throw .exit(code: 1, message: "Error: \(error)")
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
