#if Interface
    public import Command
    public import Interface
    public import JSON
    import Process
    import Process_Current

    extension Command {
        public static func main<Root: Interface::Interface.Structured & Sendable>(
            of implementation: Root,
            name: Swift.String,
            descriptions: [Command.Description] = [],
            beside: Command.Subcommand.Group<Command.Invocation> = .init {},
            failure: @escaping @Sendable (any Swift.Error) -> Int32 = { _ in 1 },
            arguments: [Swift.String]? = nil
        ) async -> Never
        where
            Root.Structure.Offered.Operations: Command.Operations,
            Root.Structure.Offered.Members: Command.Members
        {
            await run { () throws(Command.Error) in
                try Command.Invocation.parse(
                    arguments ?? Command.arguments,
                    of: implementation,
                    name: name,
                    descriptions: descriptions,
                    beside: beside,
                    failure: failure
                )
            }
        }

        public static func main<Options: JSON.Coded, Root: Interface::Interface.Structured & Sendable>(
            name: Swift.String,
            options: Options.Type,
            fields: [Command.Field] = [],
            descriptions: [Command.Description] = [],
            beside: Command.Subcommand.Group<Command.Invocation> = .init {},
            failure: @escaping @Sendable (any Swift.Error) -> Int32 = { _ in 1 },
            arguments: [Swift.String]? = nil,
            of make: @escaping @Sendable (Options) throws(Command.Error) -> Root
        ) async -> Never
        where
            Root.Structure.Offered.Operations: Command.Operations,
            Root.Structure.Offered.Members: Command.Members
        {
            await run { () throws(Command.Error) in
                try Command.Invocation.parse(
                    arguments ?? Command.arguments,
                    name: name,
                    options: options,
                    fields: fields,
                    descriptions: descriptions,
                    beside: beside,
                    failure: failure,
                    of: make
                )
            }
        }

        static func run(_ parsing: () throws(Command.Error) -> Command.Invocation) async -> Never {
            do throws(Command.Error) {
                let output = try await parsing().run()
                if !output.isEmpty {
                    print(output)
                }
                Process.Exit.normal(0)
            } catch {
                Command.exit(after: error)
            }
        }
    }
#endif
