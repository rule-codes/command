#if Interface
    public import Command
    public import Interface
    import Process

    extension Command {
        public static func main<Root: Interface::Interface.Structured & Sendable>(
            of implementation: Root,
            name: Swift.String,
            descriptions: [Command.Description] = [],
            arguments: [Swift.String]? = nil
        ) async -> Never
        where
            Root.Structure.Operations: Command.Operations,
            Root.Structure.Operations.Owner == Root,
            Root.Structure.Members: Command.Members,
            Root.Structure.Members.Parent == Root
        {
            let argv = arguments ?? Array(Swift.CommandLine.arguments.dropFirst())
            let subcommands = Command.Invocation.subcommands(of: implementation, descriptions: descriptions)
            do throws(Command.Error) {
                let invocation = try Command.Invocation.dispatch(argv, name: name, among: subcommands)
                let output = try await invocation.run()
                if !output.isEmpty {
                    print(output)
                }
                Process.Exit.normal(0)
            } catch {
                if case .helpRequested = error {
                    var help = ""
                    Command.Subcommand.Derived.render(subcommands, titled: name, into: &help)
                    print(help, terminator: "")
                } else {
                    let message = Command.Diagnostic.message(for: error)
                    if !message.isEmpty {
                        print(message)
                    }
                }
                Process.Exit.normal(Command.Diagnostic.exit(for: error).code)
            }
        }
    }
#endif
