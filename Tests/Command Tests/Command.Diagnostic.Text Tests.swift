import Testing

@testable import Command

@Suite
struct `Command.Diagnostic.Text Tests` {
    static let position = Argument.Position(argvIndex: 0, byteOffset: 0)

    static let texts: [(Command.Error, String, Int32)] = [
        (.helpRequested, "Help requested. Pass the schema through Command.Help to render.", 0),
        (.helpRequestedForSubcommand(name: "a", rendered: "USAGE: a"), "USAGE: a", 0),
        (.versionRequested(version: "1.2"), "1.2", 0),
        (.exit(code: 7), "", 7),
        (
            .argument(.validationFailed(reason: "no", position: position)),
            "Error: \(Argument.Error.validationFailed(reason: "no", position: position))", 1
        ),
        (.tokenizer(reason: "bad", argvIndex: 3), "Error: Tokenizer rejected argv[3]: bad", 64),
        (.unknownLongOption(name: "--a", position: position, suggestion: nil), "Error: Unknown option '--a'.", 64),
        (
            .unknownLongOption(name: "--a", position: position, suggestion: "b"),
            "Error: Unknown option '--a' (did you mean '--b'?).", 64
        ),
        (.unknownShortOption(name: "a", position: position), "Error: Unknown option '-a'.", 64),
        (.missingOptionValue(name: "--a", position: position), "Error: Missing value for option '--a'.", 64),
        (.invalidValue(name: "--a", value: "x", position: position), "Error: Invalid value 'x' for '--a'.", 64),
        (
            .invalidEnvironmentValue(name: "--a", environment: "A", value: "x"),
            "Error: Invalid value 'x' for '--a' from environment variable 'A'.", 64
        ),
        (.missingPositional(name: "a", position: position), "Error: Missing expected argument '<a>'.", 64),
        (.unexpectedPositional(value: "x", position: position), "Error: Unexpected argument 'x'.", 64),
        (.validationFailed(reason: "no"), "Error: no", 64),
        (.unknownSubcommand(name: "a", position: position, suggestion: nil), "Error: Unknown subcommand 'a'.", 64),
        (
            .unknownSubcommand(name: "a", position: position, suggestion: "b"),
            "Error: Unknown subcommand 'a' (did you mean 'b'?).", 64
        ),
        (.missingSubcommand(available: []), "Error: No subcommand provided.", 64),
        (
            .missingSubcommand(available: ["a", "b"]),
            "Error: No subcommand provided. Available subcommands: a, b.", 64
        ),
    ]

    @Test(arguments: texts)
    func `each error has its text and its exit code`(error: Command.Error, text: String, code: Int32) {
        #expect(Command.Diagnostic.message(for: error) == text)
        #expect(Command.Diagnostic.exit(for: error).code == code)
    }
}
