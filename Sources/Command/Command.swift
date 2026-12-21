public import Argument
internal import Environment
import Process

public enum Command {}

extension Command {

    public static func parse<C: `Protocol`>(
        _ type: C.Type,
        from argv: [Swift.String],
        initial: C
    ) throws(Error) -> C {

        let tokens = try Command.Tokenizer().tokenize(argv)

        var visitor = Self.Schema.Parser<C>(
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
        let argv = arguments ?? Self.arguments

        do throws(Command.Error) {
            var root = try Self.parse(commandType, from: argv, initial: initial)
            do throws(C.Failure) {
                try await root.run()
            } catch {
                if let commandError = error as? Command.Error {
                    let message = Self.Diagnostic.message(for: commandError)
                    if !message.isEmpty {
                        print(message)
                    }
                    Process.Exit.normal(Self.Diagnostic.exit(for: commandError).code)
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
            Process.Exit.normal(Self.Diagnostic.exit(for: error).code)
        }
    }
}

extension Command {

    public static var arguments: [Swift.String] {
        Swift.Array(Swift.CommandLine.arguments.dropFirst())
    }

    public static func arguments(
        appending variable: Argument.Environment.Variable.Name
    ) -> [Swift.String] {
        arguments + words(variable)
    }

    internal static func words(_ variable: Argument.Environment.Variable.Name) -> [Swift.String] {
        do throws(Environment.Name.Error) {
            let text = Environment.task.nonempty(try Environment.Name(variable.underlying)) ?? ""
            return text.split(whereSeparator: \.isWhitespace).map(Swift.String.init)
        } catch {
            return []
        }
    }
}
