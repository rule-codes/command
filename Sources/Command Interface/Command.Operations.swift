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
                of scope: Command.Scope<Root>,
                at path: Interface::Interface.Path<Root, Owner>,
                descriptions: [Command.Description],
                failure: @escaping @Sendable (any Swift.Error) -> Int32
            ) -> [Command.Subcommand.Derived<Command.Invocation>]
        }
    }

    extension Interface::Interface.Empty: Command.Operations
    where Owner: Interface::Interface.Structured {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of scope: Command.Scope<Root>,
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
            of scope: Command.Scope<Root>,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            [subcommand(of: scope, at: path, descriptions: descriptions, failure: failure)]
                + Tail.subcommands(of: scope, at: path, descriptions: descriptions, failure: failure)
        }

        static func subcommand<Root: Interface::Interface.Structured & Sendable>(
            of scope: Command.Scope<Root>,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> Command.Subcommand.Derived<Command.Invocation> {
            let members = Command.Values.members(of: Head.Input.coder.shape)
            let description = Command.Description.find(for: Head.self, under: path.names, in: descriptions)
            let abstract = description?.text ?? ""
            let discussion = description?.discussion ?? ""
            let fields = description?.fields ?? []
            let output = description?.output ?? .json
            let taken = scope.members + members
            let declared = scope.fields + fields
            return Command.Subcommand.Derived(
                name: Head.name,
                help: Argument.Help(abstract: abstract, discussion: discussion),
                parsing: { argv throws(Command.Error) in
                    try Command.Values.check(fields, of: members, in: Head.name)
                    try Command.Values.check(scope.fields, of: scope.members, in: "the shared options")
                    let shared = Set(scope.members.map(\.key))
                    if let member = members.first(where: { shared.contains($0.key) }) {
                        throw .validationFailed(reason: "An option of every subcommand has the name of an input of \(Head.name): '\(member.key)'.")
                    }
                    let values = try Command.Values.parse(argv, members: taken, fields: declared)
                    let options = try values.json(scope.members)
                    let arguments = try values.json(members)
                    do throws(JSON.Error) {
                        _ = try Head.Input.deserialize(arguments)
                    } catch {
                        throw .validationFailed(reason: "\(error)")
                    }
                    return Command.Invocation { () async throws(Command.Error) -> String in
                        try await scope.entering(options) { root async throws(Command.Error) -> String in
                            switch await Head.serve(arguments, on: path.child(of: root)) {
                            case .invalid(let error):
                                throw .validationFailed(reason: "\(error)")

                            case .failed(let error):
                                throw .exit(code: failure(error), message: "Error: \(error)")

                            case .unwritable(let error):
                                throw .exit(code: 1, message: "Error: the answer has no JSON: \(error)")

                            case .returned(let value):
                                return value.map(output.string) ?? ""
                            }
                        }
                    }
                },
                rendering: { buffer, name in
                    Command.Values.render(
                        taken,
                        fields: declared,
                        titled: name,
                        abstract: abstract,
                        discussion: discussion,
                        into: &buffer
                    )
                },
                completing: {
                    Command.Completion.Node(name: Head.name, abstract: abstract, members: taken, fields: declared)
                }
            )
        }
    }

    extension Interface::Interface.Join: Command.Operations
    where Left: Command.Operations, Right: Command.Operations, Right.Owner == Left.Owner {
        public static func subcommands<Root: Interface::Interface.Structured & Sendable>(
            of scope: Command.Scope<Root>,
            at path: Interface::Interface.Path<Root, Left.Owner>,
            descriptions: [Command.Description],
            failure: @escaping @Sendable (any Swift.Error) -> Int32
        ) -> [Command.Subcommand.Derived<Command.Invocation>] {
            Left.subcommands(of: scope, at: path, descriptions: descriptions, failure: failure)
                + Right.subcommands(of: scope, at: path, descriptions: descriptions, failure: failure)
        }
    }
#endif
