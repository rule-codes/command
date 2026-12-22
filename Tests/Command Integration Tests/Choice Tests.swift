import Argument_Test_Support
import Testing

@testable import Command

private struct Choosing: Command.`Protocol`, Equatable {
    var first = ""
    var second = ""
    var third = ""
}

extension Choosing {
    static var configuration: Command.Configuration { .init(name: "choosing") }

    static func schema(wide: Bool) -> Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            if wide {
                Command.Option(\.first, name: .literal(long: "first"))
            } else {
                Command.Option(\.second, name: .literal(long: "second"))
            }
            if wide {
                Command.Option(\.third, name: .literal(long: "third"))
            }
        }
    }

    static var schema: Command.Schema.Definition<Self> { schema(wide: true) }

    mutating func run() async throws(Command.Error) {}
}

private enum Picking: Command.`Protocol`, Equatable {
    case one(Choosing)
    case two(Choosing)
}

extension Picking {
    static var configuration: Command.Configuration { .init(name: "picking") }

    static func group(wide: Bool) -> Command.Subcommand.Group<Self> {
        Command.Subcommand.Group {
            if wide {
                Command.Subcommand.Case("one", initial: { Choosing() }, map: Self.one)
            } else {
                Command.Subcommand.Case("two", initial: { Choosing() }, map: Self.two)
            }
            if wide {
                Command.Subcommand.Case("also", initial: { Choosing() }, map: Self.two)
            }
        }
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> { group(wide: true) }
    }

    mutating func run() async throws(Command.Error) {}
}

private struct Unnamed: Command.`Protocol`, Equatable {
    var first = ""
    var rest: [String] = []
    var short = ""
    var shorts: [String] = []
    var upper = ""
    var uppers: [String] = []
    var last = ""
}

extension Unnamed {
    static var configuration: Command.Configuration { .init(name: "unnamed") }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.first)
            Command.Positional(\.last, transform: { value throws(Command.Error) in value.uppercased() })
            Command.Positional.Many(\.rest)
            Command.Option(\.short, name: .short(.literal("s")))
            Command.Option.Many(\.shorts, name: .short(.literal("m")))
            Command.Option(\.upper, name: .short(.literal("u")), transform: { value throws(Command.Error) in value.uppercased() })
            Command.Option.Many(\.uppers, name: .short(.literal("v")), transform: { value throws(Command.Error) in value.uppercased() })
        }
    }

    mutating func run() async throws(Command.Error) {}
}

private struct Extra: Command.`Protocol`, Equatable {
    var files: [String] = []
}

extension Extra {
    static var configuration: Command.Configuration { .init(name: "extra") }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional.Many(\.files, transform: { value throws(Command.Error) in value.uppercased() })
        }
    }

    mutating func run() async throws(Command.Error) {}
}

private struct Misplaced: Command.`Protocol`, Equatable {
    var inner = Inner()

    struct Inner: Sendable, Equatable {
        var chosen = Choosing()
    }
}

extension Misplaced {
    static var configuration: Command.Configuration { .init(name: "misplaced") }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(
                \.inner,
                schema: Command.Schema.Definition<Inner> {
                    Command.Subcommand.Group {
                        Command.Subcommand.Case("one", initial: { Choosing() }, map: { Inner(chosen: $0) })
                    }
                }
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}

private enum Rooted: Command.`Protocol`, Equatable {
    case one(Choosing)
}

extension Rooted {
    static var configuration: Command.Configuration { .init(name: "rooted") }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case("one", initial: { Choosing() }, map: Self.one)
            }
        }
    }

    mutating func run() async throws(Command.Error) {}
}

@Suite
struct `Choice Tests` {
    @Test
    func `a schema holds the arguments its condition chooses`() {
        let wide = Command.Help<Choosing>().serialize(Choosing.schema(wide: true))
        #expect(wide.contains("--first") && wide.contains("--third") && !wide.contains("--second"))
        let narrow = Command.Help<Choosing>().serialize(Choosing.schema(wide: false))
        #expect(narrow.contains("--second") && !narrow.contains("--first") && !narrow.contains("--third"))
    }

    @Test
    func `a subcommand group holds the cases its condition chooses`() {
        #expect(Picking.group(wide: true).bindings.map(\.name) == ["one", "also"])
        #expect(Picking.group(wide: false).bindings.map(\.name) == ["two"])
    }

    @Test
    func `an argument with no long name or no name is shown as a value`() throws(Command.Error) {
        let help = Command.Help<Unnamed>().serialize(Unnamed.schema)
        #expect(help.contains("<value>") && help.contains("<values>...") && help.contains("-s <value>"))
        let parsed = try Command.parse(
            Unnamed.self,
            from: ["a", "b", "c", "-s", "d", "-m", "e", "-u", "f", "-v", "g"],
            initial: .init()
        )
        #expect(parsed == Unnamed(first: "a", rest: ["c"], short: "d", shorts: ["e"], upper: "F", uppers: ["G"], last: "B"))
    }

    @Test
    func `a transformed list of positionals has a name of its own`() throws(Command.Error) {
        #expect(Command.Help<Extra>().serialize(Extra.schema).contains("<values>..."))
        #expect(try Command.parse(Extra.self, from: ["a"], initial: .init()).files == ["A"])
    }

    @Test
    func `a number that starts with a dash is a positional when no option has its digit`() throws(Command.Error) {
        let parsed = try Command.parse(Every.Flat.self, from: ["-5", "-7"], initial: .init())
        #expect(parsed.leaf.input == "-5")
        #expect(parsed.leaf.extras == ["-7"])
    }

    @Test
    func `a subcommand group inside an option group is refused and left out of help`() {
        do throws(Command.Error) {
            _ = try Command.parse(Misplaced.self, from: [], initial: .init())
            Issue.record("expected a refusal")
        } catch {
            guard case .validationFailed(let reason) = error else {
                Issue.record("got \(error)")
                return
            }
            #expect(reason.contains("Subcommand.Group"))
        }
        #expect(!Command.Help<Misplaced>().serialize(Misplaced.schema).contains("one"))
    }

    @Test
    func `an option before a subcommand is unknown`() {
        for argv in [["--root=x", "one"], ["-r", "one"], ["-rs", "one"]] {
            do throws(Command.Error) {
                _ = try Command.parse(Rooted.self, from: argv, initial: .one(.init()))
                Issue.record("expected a refusal")
            } catch {
                switch error {
                case .unknownLongOption(let name, _, _): #expect(name == "--root")

                case .unknownShortOption(let name, _): #expect(name == "r")

                default: Issue.record("got \(error)")
                }
            }
        }
    }

    @Test
    func `the nearest of several close names is suggested`() {
        do throws(Command.Error) {
            _ = try Command.parse(Choosing.self, from: ["--thirst", "x"], initial: .init())
            Issue.record("expected a refusal")
        } catch {
            guard case .unknownLongOption(_, _, let suggestion) = error else {
                Issue.record("got \(error)")
                return
            }
            #expect(suggestion == "first" || suggestion == "third")
        }
    }

    @Test
    func `an exit without a message says nothing`() {
        #expect(Command.Diagnostic.message(for: .exit(code: 3)).isEmpty)
    }
}
