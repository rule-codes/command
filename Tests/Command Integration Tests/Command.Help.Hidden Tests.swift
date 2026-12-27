import Argument_Test_Support
import Cardinal
import Testing

@testable import Command

private struct Bare: Command.`Protocol`, Equatable {
    static var configuration: Command.Configuration { Command.Configuration(name: "bare") }
    static var schema: Command.Schema.Definition<Self> { Command.Schema.Definition<Self> {} }

    mutating func run() async throws(Command.Error) {}
}

@Suite
struct `Command.Help.Hidden Tests` {
    static let hidden = Command.Schema.Definition<Every.Flat> {
        Command.Positional(\.leaf.input, name: "input", visibility: .hidden)
        Command.Positional.Many(\.leaf.extras, name: "extras", visibility: .hidden)
        Command.Option(\.leaf.out, name: .literal(long: "out"), visibility: .hidden)
        Command.Option.Many(\.leaf.tags, name: .literal(long: "tag"), visibility: .hidden)
        Command.Flag(\.leaf.force, name: .literal(long: "force"), visibility: .hidden)
        Command.Flag<Every.Flat>.Count(\.leaf.loud, name: .literal(long: "loud"), visibility: .hidden)
        Command.Flag<Every.Flat>.Inverted(\.leaf.color, base: .literal("color"), visibility: .hidden)
        Command.Flag<Every.Flat>.Enumerable<Operation>(\.leaf.operation, visibility: .hidden)
        Command.Group(\.leaf, schema: Every.Leaf.schema, visibility: .hidden)
    }

    static func help(_ schema: Command.Schema.Definition<Every.Flat>, initial: Every.Flat? = nil) -> String {
        let layout = Command.Layout(width: 100)
        var visitor =
            initial.map { Command.Help<Every.Flat>.Visitor(configuration: Every.Flat.configuration, initial: $0, layout: layout) }
            ?? Command.Help<Every.Flat>.Visitor(configuration: Every.Flat.configuration, layout: layout)
        schema.accept(&visitor)
        return visitor.render()
    }

    @Test
    func `hidden arguments of every kind leave no trace in the help`() {
        #expect(Self.help(Self.hidden) == Self.help(.init {}))
    }

    @Test
    func `hidden arguments of every kind are not offered, and a hidden positional keeps its place`() {
        var visitor = Command.Completion.Visitor<Every.Flat>()
        Self.hidden.accept(&visitor)
        let node = visitor.node(configuration: Every.Flat.configuration, name: "flat")
        #expect(node.options.map(\.spellings) == [["-h", "--help"]])
        #expect(node.operands == [.init(), .init(arity: .many)])
    }

    @Test
    func `the whole help of every kind of argument with its default`() {
        #expect(
            Self.help(Every.Flat.schema, initial: .init()) == """
                USAGE: flat [-o, --out <out>] [-t, --tag <tag>]... [-f, --force] [-l, --loud...]
                            [--color|--no-color] [--enable-cache|--disable-cache] [--add|--multiply|--divide]
                            <input> <extras>...

                OVERVIEW: One option group.

                ARGUMENTS:
                  <input>                   Input file. (default: in.txt)
                  <extras>...               More files.

                OPTIONS:
                  -o, --out <out>           Output file. (default: a.out)
                  -t, --tag <tag>...        A tag.
                  -f, --force               Overwrite.
                  -l, --loud...             Say more.
                  --color/--no-color        Colour the output. (default: --color)
                  --enable-cache/--disable-cache
                                            Keep a cache. (default: --disable-cache)
                                            Operation: (default: --add)
                  --add                     Add operands.
                  --multiply                Multiply operands.
                  --divide                  Divide operands.
                  -h, --help                Show help information.

                """
        )
    }

    @Test
    func `a hidden subcommand is left out of the list, and the usage still asks for one`() {
        let schema = Command.Schema.Definition<Every.Flat> {
            Command.Subcommand.Group<Every.Flat> {
                Command.Subcommand.Case("bare", visibility: .hidden, initial: { Bare() }, map: { _ in Every.Flat() })
            }
        }
        #expect(
            Self.help(schema) == """
                USAGE: flat <subcommand>

                OVERVIEW: One option group.

                OPTIONS:
                  -h, --help                Show help information.

                """
        )
    }

    @Test
    func `a default that is written, empty or zero is not taken from the value`() {
        func help(_ written: Argument.Help, _ flat: Every.Flat) -> String {
            Self.help(
                .init { Command.Option(\.leaf.loud, name: .literal(long: "loud"), help: written) },
                initial: flat
            )
        }
        var loud = Every.Flat()
        #expect(!help(.init(abstract: "Say more."), loud).contains("default"))
        loud.leaf.loud = 2
        #expect(help(.init(abstract: "Say more."), loud).contains("Say more. (default: 2)\n"))
        #expect(help(.init(abstract: "Say more.", defaults: "three"), loud).contains("Say more. (default: three)\n"))
        #expect(help(.init(abstract: "Say more.", defaults: ""), loud).contains("Say more.\n"))
        let tags = Command.Schema.Definition<Every.Flat> { Command.Option.Many(\.leaf.tags, name: .literal(long: "tag")) }
        #expect(!Self.help(tags, initial: loud).contains("default"))
        loud.leaf.tags = ["a"]
        #expect(Self.help(tags, initial: loud).contains(#"(default: ["a"])"#))
    }

    private struct Quiet: Command.`Protocol`, Equatable {
        var operation = Operation.add
        var isOn = true

        static var configuration: Command.Configuration { Command.Configuration(name: "quiet") }
        static var schema: Command.Schema.Definition<Self> {
            Command.Schema.Definition<Self> {
                Command.Option(\.isOn, name: .literal(long: "on"))
            }
        }

        mutating func run() async throws(Command.Error) {}
    }

    @Test
    func `a truth value shows no default, and a choice of flags without a text shows its own`() {
        var visitor = Command.Help<Quiet>.Visitor(configuration: Quiet.configuration, layout: .init(width: 80))
        visitor.visit(flagEnumerable: Command.Flag<Quiet>.Enumerable<Operation>(\.operation))
        #expect(
            visitor.render() == """
                USAGE: quiet [--add|--multiply|--divide]

                OPTIONS:
                  --add                     Add operands.
                  --multiply                Multiply operands.
                  --divide                  Divide operands.
                  -h, --help                Show help information.

                """
        )
        var initial = Command.Help<Quiet>.Visitor(configuration: Quiet.configuration, initial: Quiet(), layout: .init(width: 80))
        Quiet.schema.accept(&initial)
        initial.visit(flagEnumerable: Command.Flag<Quiet>.Enumerable<Operation>(\.operation))
        #expect(
            initial.render() == """
                USAGE: quiet [--on <on>] [--add|--multiply|--divide]

                OPTIONS:
                  --on <on>
                                            (default: --add)
                  --add                     Add operands.
                  --multiply                Multiply operands.
                  --divide                  Divide operands.
                  -h, --help                Show help information.

                """
        )
    }
}
