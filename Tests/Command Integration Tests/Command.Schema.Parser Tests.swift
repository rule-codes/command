import Argument_Test_Support
import Environment
import Testing

@testable import Command

private struct Counted: Command.`Protocol`, Equatable {
    var files: [Int] = []
    var tags: [Int] = []

    static var configuration: Command.Configuration { Command.Configuration(name: "counted") }
    static var schema: Command.Schema.Definition<Self> { schema(.atLeast(0), .atLeast(0)) }

    static func schema(_ files: Argument.Arity, _ tags: Argument.Arity) -> Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional.Many(\.files, name: "files", arity: files)
            Command.Option.Many(\.tags, name: .literal(long: "tag"), arity: tags)
        }
    }

    mutating func run() async throws(Command.Error) {}
}

private struct Pair: Command.`Protocol`, Equatable {
    var left: Int = 0
    var rest: [Int] = []

    static var configuration: Command.Configuration { Command.Configuration(name: "pair") }
    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> { Command.Positional(\.left, name: "left") }
    }

    mutating func run() async throws(Command.Error) {}
}

private struct Holder: Command.`Protocol`, Equatable {
    var first = Pair()
    var second = Pair()

    static var configuration: Command.Configuration { Command.Configuration(name: "holder") }
    static var schema: Command.Schema.Definition<Self> { Command.Schema.Definition<Self> {} }

    mutating func run() async throws(Command.Error) {}
}

private enum Routed: Command.`Protocol`, Equatable {
    case counted(Counted)

    static var configuration: Command.Configuration { Command.Configuration(name: "routed", version: "1.0") }
    static var schema: Command.Schema.Definition<Self> { schema(isDefault: true) }

    static func schema(isDefault: Bool) -> Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group<Self> {
                Command.Subcommand.Case("counted", isDefault: isDefault, initial: { Counted() }, map: { .counted($0) })
            }
        }
    }

    mutating func run() async throws(Command.Error) {}
}

@Suite
struct `Command.Schema.Parser Tests` {

    private static func parse<Root: Sendable>(
        _ argv: [String],
        _ root: Root,
        version: Version.Opaque? = nil,
        name: String = "",
        _ schema: Command.Schema.Definition<Root>
    ) throws(Command.Error) -> Root {
        var parser = try Command.Schema.Parser(argv: argv, rootName: name, rootVersion: version, root: root)
        try schema.accept(&parser)
        try parser.finalize()
        return parser.root
    }

    private static func failure<Root: Sendable>(
        _ argv: [String],
        _ root: Root,
        version: Version.Opaque? = nil,
        name: String = "",
        _ schema: Command.Schema.Definition<Root>
    ) -> Command.Error? {
        do throws(Command.Error) {
            _ = try parse(argv, root, version: version, name: name, schema)
            return nil
        } catch {
            return error
        }
    }

    @Test(
        arguments: [
            (.exactly(2), 1, "Expected exactly 2 value(s) for positional 'files', got 1."),
            (.exactly(2), 2, nil),
            (.exactly(2), 3, "Expected exactly 2 value(s) for positional 'files', got 3."),
            (.atMost(2), 2, nil),
            (.atMost(2), 3, "Expected at most 2 value(s) for positional 'files', got 3."),
            (.atLeast(2), 1, "Expected at least 2 value(s) for positional 'files', got 1."),
            (.atLeast(2), 2, nil),
            (.range(1...2), 0, "Expected 1…2 value(s) for positional 'files', got 0."),
            (.range(1...2), 1, nil),
            (.range(1...2), 2, nil),
            (.range(1...2), 3, "Expected 1…2 value(s) for positional 'files', got 3."),
            (.count, 0, nil),
        ] as [(Argument.Arity, Int, String?)]
    )
    func `a list takes as many values as its arity says`(arity: Argument.Arity, count: Int, reason: String?) {
        let failure = Self.failure(Array(repeating: "7", count: count), Counted(), Counted.schema(arity, .atLeast(0)))
        #expect(failure == reason.map { .validationFailed(reason: $0) })
    }

    @Test
    func `a repeated option names itself when it is given too often`() {
        #expect(
            Self.failure(["--tag", "1", "--tag", "2"], Counted(), Counted.schema(.atLeast(0), .atMost(1)))
                == .validationFailed(reason: "Expected at most 1 value(s) for option '--tag', got 2.")
        )
    }

    @Test
    func `a range that starts at zero needs no value and one that starts at one does`() {
        func schema(_ arity: Argument.Arity) -> Command.Schema.Definition<Pair> {
            .init { Command.Positional(\.left, name: "left", arity: arity) }
        }
        #expect(Self.failure([], Pair(), schema(.range(0...1))) == nil)
        #expect(Self.failure([], Pair(), schema(.count)) == nil)
        for arity in [Argument.Arity.range(1...1), .atLeast(1)] {
            #expect(
                Self.failure([], Pair(), schema(arity))
                    == .missingPositional(name: "left", position: .init(argvIndex: 0, byteOffset: 0))
            )
        }
    }

    @Test
    func `the first missing positional is named, at the end of the command line`() {
        let schema = Command.Schema.Definition<Holder> {
            Command.Positional(\.first.left, name: "one")
            Command.Positional(\.second.left, name: "two")
        }
        #expect(
            Self.failure(["1", "--"], Holder(), schema)
                == .missingPositional(name: "two", position: .init(argvIndex: 2, byteOffset: 3))
        )
    }

    @Test
    func `a value a list or an option cannot read is refused by the name of its argument, at its place`() {
        let schema = Counted.schema(.atLeast(0), .atLeast(0))
        #expect(
            Self.failure(["1", "", "x"], Counted(), schema)
                == .invalidValue(name: "files", value: "", position: .init(argvIndex: 1, byteOffset: 1))
        )
        #expect(
            Self.failure(["12", "--tag", "x"], Counted(), schema)
                == .invalidValue(name: "--tag", value: "x", position: .init(argvIndex: 1, byteOffset: 2))
        )
        #expect(
            Self.failure(["12", "--tag=x"], Counted(), schema)
                == .invalidValue(name: "--tag", value: "x", position: .init(argvIndex: 1, byteOffset: 2))
        )
    }

    @Test(arguments: [["--tag"], ["--tag", "--"], ["--tag", "--tag", "1"], ["--tag", "-t"]])
    func `an option without a value says so`(argv: [String]) {
        #expect(
            Self.failure(argv, Counted(), Counted.schema(.atLeast(0), .atLeast(0)))
                == .missingOptionValue(name: "--tag", position: .init(argvIndex: 0, byteOffset: 0))
        )
    }

    @Test(arguments: [
        ("ouu", "out"), ("taag", "tag"), ("forse", "force"), ("loudd", "loud"), ("no-colr", "no-color"),
        ("colr", "color"), ("multiplx", "multiply"), ("hepl", "help"), ("versio", "version"),
    ])
    func `an unknown option suggests the nearest name of every kind`(written: String, nearest: String) {
        #expect(
            Self.failure(["--" + written], Every.Leaf(), version: "1", Every.Leaf.schema)
                == .unknownLongOption(
                    name: "--" + written,
                    position: .init(argvIndex: 0, byteOffset: 0),
                    suggestion: nearest
                )
        )
    }

    @Test
    func `the version is only suggested where there is one`() {
        #expect(
            Self.failure(["--versio"], Counted(), Counted.schema)
                == .unknownLongOption(name: "--versio", position: .init(argvIndex: 0, byteOffset: 0), suggestion: nil)
        )
    }

    @Test
    func `a second list without a name is refused, in a schema, in a group and across groups`() {
        let two = Command.Schema.Definition<Pair> {
            Command.Positional.Many(\.rest, name: "a")
            Command.Positional.Many(\.rest, name: "b")
        }
        let one = Command.Schema.Definition<Pair> { Command.Positional.Many(\.rest, name: "a") }
        #expect(Self.failure([], Pair(), two) == .repeatedPositionalMany)
        #expect(
            Self.failure([], Holder(), .init { Command.Group(\.first, schema: two) })
                == .validationFailed(
                    reason: "OptionGroup declares more than one Command.Positional.Many; "
                        + "at most one array-positional is permitted per schema."
                )
        )
        let across = Command.Schema.Definition<Holder> {
            Command.Group(\.first, schema: one)
            Command.Group(\.second, schema: one)
        }
        #expect(
            Self.failure([], Holder(), across)
                == .validationFailed(
                    reason: "Schema declares more than one Command.Positional.Many "
                        + "(including via OptionGroup forwarding); at most one array-positional is permitted."
                )
        )
        #expect(
            Self.failure([], [Holder()], .init { Command.Group(\.[0], schema: across) })
                == .validationFailed(
                    reason: "Nested OptionGroup declares more than one Command.Positional.Many; "
                        + "at most one array-positional is permitted per schema."
                )
        )
    }

    @Test
    func `help of a subcommand is titled with the names before it, chosen or by default`() {
        for (argv, name, title) in [(["counted", "--help"], "", "counted"), (["counted", "-h"], "app", "app counted")] {
            guard
                case .helpRequestedForSubcommand("counted", let rendered)? =
                    Self.failure(argv, Routed.counted(.init()), name: name, Routed.schema)
            else {
                Issue.record("expected help")
                return
            }
            #expect(rendered.hasPrefix("USAGE: \(title) [--tag <tag>]... <files>...\n"))
        }
    }

    @Test
    func `an error of the default subcommand is given as it is`() {
        let schema = Command.Schema.Definition<Routed> {
            Command.Subcommand.Group<Routed> {
                Command.Subcommand.Case("pair", isDefault: true, initial: { Pair() }, map: { _ in .counted(.init()) })
            }
        }
        #expect(
            Self.failure([], Routed.counted(.init()), schema)
                == .missingPositional(name: "left", position: .init(argvIndex: 0, byteOffset: 0))
        )
    }

    @Test
    func `what stands before a subcommand is refused at its place, and nothing after the end of options is an option`() {
        let root = Routed.counted(.init())
        #expect(
            Self.failure(["--", "--counte"], root, Routed.schema)
                == .unknownSubcommand(name: "--counte", position: .init(argvIndex: 1, byteOffset: 0), suggestion: nil)
        )
        #expect(
            Self.failure(["counte"], root, Routed.schema)
                == .unknownSubcommand(name: "counte", position: .init(argvIndex: 0, byteOffset: 0), suggestion: "counted")
        )
        #expect(
            Self.failure(["--", "-c"], root, Routed.schema)
                == .unknownSubcommand(name: "-c", position: .init(argvIndex: 1, byteOffset: 0), suggestion: nil)
        )
        #expect(
            Self.failure(["-x"], root, Routed.schema)
                == .unknownShortOption(name: "x", position: .init(argvIndex: 0, byteOffset: 0))
        )
        #expect(Self.failure(["-h"], root, Routed.schema) == .helpRequested)
        #expect(Self.failure(["--version"], root, version: "1.0", Routed.schema) == .versionRequested(version: "1.0"))
        #expect(
            Self.failure(["--version=2"], root, version: "1.0", Routed.schema)
                == .unknownLongOption(name: "--version", position: .init(argvIndex: 0, byteOffset: 0), suggestion: "version")
        )
        #expect(Self.failure(["--"], root, Routed.schema(isDefault: false)) == .missingSubcommand(available: ["counted"]))
    }

    @Test
    func `a subcommand reads everything after its name`() throws(Command.Error) {
        let parsed = try Self.parse(["counted", "1", "--tag", "2", "--", "3"], Routed.counted(.init()), Routed.schema)
        #expect(parsed == .counted(Counted(files: [1, 3], tags: [2])))
    }

    @Test
    func `a variable with a name no environment can hold is as one that is not set`() throws(Command.Error) {
        let schema = Command.Schema.Definition<Pair> {
            Command.Option(\.left, name: .literal(long: "left"), environment: "A=B", "COMMAND_SCHEMA_LEFT")
        }
        let parsed = try Environment.overlay(["COMMAND_SCHEMA_LEFT": "4"]) { () throws(Command.Error) in
            try Self.parse([], Pair(), schema)
        }
        #expect(parsed.left == 4)
    }

    @Test
    func `a command line that cannot be cut into tokens is refused before anything in it is read`() {
        guard case .tokenizer(_, argvIndex: 1)? = Self.failure(["--unknown", "-="], Counted(), Counted.schema) else {
            Issue.record("expected the tokenizer to refuse")
            return
        }
    }

    @Test
    func `the variable COLUMNS gives the width of a layout`() {
        #expect(Environment.overlay(["COLUMNS": "31"]) { Command.Layout().width } == 31)
    }

    @Test
    func `an option is named with its dashes, also where it takes a list`() throws {
        var parser = try Command.Schema.Parser(argv: [], rootName: "", root: Every.Leaf())
        try Every.Leaf.schema.accept(&parser)
        #expect(parser.option(long: "tag").map(parser.name(of:)) == "-t, --tag")
        #expect(parser.option(short: "o").map(parser.name(of:)) == "-o, --out")
        #expect(parser.positional(at: 0).map(parser.name(of:)) == "input")
        #expect(parser.positional(at: 1).map(parser.name(of:)) == "extras")
        #expect(parser.positional(at: -1).map(parser.name(of:)) == "extras")
    }
}
