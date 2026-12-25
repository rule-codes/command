public import Argument
internal import Environment
private import ISO_9899
import Process
import Process_Current

public enum Command {}

extension Command {

    public static func parse<C: `Protocol`>(
        _ type: C.Type,
        from argv: [Swift.String],
        initial: C
    ) throws(Error) -> C {

        var visitor = try Self.Schema.Parser<C>(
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

        if let script = Self.completion(commandType, from: argv) {
            print(script, terminator: "")
            Process.Exit.normal(0)
        }

        do throws(Command.Error) {
            var root = try Self.parse(commandType, from: argv, initial: initial)
            do throws(C.Failure) {
                try await root.run()
            } catch {
                if let commandError = error as? Command.Error {
                    Self.exit(after: commandError)
                }
                Self.write(error: "Error: \(Swift.String(describing: error))")
                Process.Exit.normal(1)
            }
            Process.Exit.normal(0)
        } catch {

            if case .helpRequested = error {
                var helpText = ""
                Self.Help<C>().serialize(C.schema, into: &helpText)
                print(helpText, terminator: "")
                Process.Exit.normal(Self.Diagnostic.exit(for: error).code)
            }
            Self.exit(after: error)
        }
    }
}

extension Command {

    public static func write(error text: Swift.String) {
        (text + "\n").withCString { pointer in
            _ = unsafe ISO.`9899`.Stdio.put(pointer, to: .error)
        }
    }

    package static func exit(after error: Command.Error) -> Never {
        let exit = Command.Diagnostic.exit(for: error)
        let message = Command.Diagnostic.message(for: error)
        if !message.isEmpty {
            if exit == .success {
                print(message)
            } else {
                write(error: message)
            }
        }
        Process.Exit.normal(exit.code)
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

extension Command {

    public static func completion<C: `Protocol`>(
        _ type: C.Type,
        from argv: [Swift.String]
    ) -> Swift.String? {
        guard let shell = requested(by: argv) else { return nil }
        var script = ""
        Command.Completion.Script<C>(shell).serialize(C.schema, into: &script)
        return script
    }

    package static func requested(by argv: [Swift.String]) -> Command.Completion.Shell? {
        let flag = "--generate-completion-script"
        switch argv.count {
        case 1:
            guard argv[0].hasPrefix(flag + "=") else { return nil }
            return Command.Completion.Shell(rawValue: Swift.String(argv[0].dropFirst(flag.count + 1)))

        case 2:
            guard argv[0] == flag else { return nil }
            return Command.Completion.Shell(rawValue: argv[1])

        default:
            return nil
        }
    }
}
