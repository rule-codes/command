import Process

public enum Command {}

extension Command {

    public static func parse<C: `Protocol`>(
        _ type: C.Type,
        from argv: [Swift.String],
        initial: C
    ) throws(Error) -> C {

        let tokens = try Command.Tokenizer().tokenize(argv)

        var visitor = Self.Schema.ParseVisitor<C>(
            tokens: tokens,
            argv: argv,
            rootName: C.configuration.name,
            rootVersion: C.configuration.version,
            root: initial
        )
        try C.schema.accept(&visitor)

        try visitor.finalize()

        var root = visitor.root
        try root.validate()
        return root
    }
}

extension Command {

    public static func main<C: `Protocol`>(
        _ commandType: C.Type,
        initial: C,
        arguments: [Swift.String]? = nil
    ) async -> Never {
        let argv: [Swift.String]
        if let arguments {
            argv = arguments
        } else {

            let raw = Swift.CommandLine.arguments
            argv = raw.isEmpty ? raw : Array(raw.dropFirst())
        }

        do {
            var root = try Self.parse(commandType, from: argv, initial: initial)
            do throws(C.Failure) {
                try await root.run()
            } catch {
                if let commandError = error as? Command.Error {
                    let message = Self.Diagnostic.message(for: commandError)
                    if !message.isEmpty {
                        print(message)
                    }
                    Process.Exit.normal(Self.Diagnostic.exitCode(for: commandError))
                }
                print("Error: \(Swift.String(describing: error))")
                Process.Exit.normal(1)
            }
            Process.Exit.normal(0)
        } catch {

            if case .helpRequested = error {
                var helpText = ""
                Self.Help<C>().serialize(C.schema, into: &helpText)
                print(helpText, terminator: "")
            } else {
                print(Self.Diagnostic.message(for: error))
            }
            Process.Exit.normal(Self.Diagnostic.exitCode(for: error))
        }
    }
}
