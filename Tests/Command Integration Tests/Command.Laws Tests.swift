import Argument_Test_Support
import Command
import Command_Test_Support
import Testing

@Suite
struct `Command.Laws Tests` {

    struct Silent: Command.Schema.Node {
        typealias Root = Every.Leaf

        func accept<Visitor: Command.Schema.Visitor>(_: inout Visitor) throws(Visitor.Failure) where Visitor.Root == Root {}
    }

    final class Shared: Command.Schema.Visitor {
        typealias Root = Every.Leaf

        var count = 0

        func visit<V: Sendable & Equatable>(positional _: Command.Positional<Root, V>) { count += 1 }

        func visit<V: Sendable & Equatable>(positionalMany _: Command.Positional<Root, V>.Many) { count += 1 }

        func visit<V: Sendable & Equatable>(option _: Command.Option<Root, V>) { count += 1 }

        func visit<V: Sendable & Equatable>(optionMany _: Command.Option<Root, V>.Many) { count += 1 }

        func visit(flag _: Command.Flag<Root>) { count += 1 }

        func visit(flagCount _: Command.Flag<Root>.Count) { count += 1 }

        func visit(flagInverted _: Command.Flag<Root>.Inverted) { count += 1 }

        func visit<E: Argument.Flag.Enumerable>(flagEnumerable _: Command.Flag<Root>.Enumerable<E>) { count += 1 }

        func visit(subcommandGroup _: Command.Subcommand.Group<Root>) { count += 1 }

        func visit<G: Sendable & Equatable>(optionGroup _: Command.Group<Root, G>) { count += 1 }
    }

    struct Twice: Command.`Protocol`, Equatable {
        var count = 0
        var isLoud = false

        static var configuration: Command.Configuration { Command.Configuration(name: "twice") }

        static var schema: Command.Schema.Definition<Self> {
            Command.Schema.Definition<Self> {
                Command.Flag.Count(\.count, name: .literal(long: "loud"))
                Command.Flag(\.isLoud, name: .literal(long: "loud"))
            }
        }

        mutating func validate() throws(Command.Error) { count += 1 }

        mutating func run() async throws(Command.Error) {}
    }

    struct Misnamed: Command.Subcommand.Binding {
        let name = "add"
        let aliases = ["add"]
        let visibility = Argument.Visibility.visible
        let help = Argument.Help(abstract: "Adds.")
        let isDefault = false

        func parse(subArgv _: [String]) throws(Command.Error) -> Git { .clone(Clone()) }

        func render(into buffer: inout String, titled _: String) { buffer = "help" }

        func completion() -> Command.Completion.Node { Command.Completion.Node(name: "remove") }
    }

    static func holds(_ node: some Command.Schema.Node) -> Bool {
        Command.Laws.visiting(node) && Command.Laws.refusal(reachesThrough: node)
    }

    @Test
    func `each declaration obeys the laws of a node of a schema`() {
        #expect(Every.Leaf.schema.nodes.count == 9)
        for node in Every.Leaf.schema.nodes {
            let isLawful = Self.holds(node)
            #expect(isLawful)
        }
        for node in Every.Nested.schema.nodes {
            let isLawful = Self.holds(node)
            #expect(isLawful)
        }
        for node in Git.schema.nodes {
            let isLawful = Self.holds(node)
            #expect(isLawful)
        }
    }

    @Test
    func `a declaration that no visitor sees breaks the laws of a node of a schema`() {
        #expect(!Command.Laws.visiting(Silent()))
        #expect(!Command.Laws.refusal(reachesThrough: Silent()))
    }

    @Test
    func `each visitor obeys the law of a copy, and one that its copies share breaks it`() throws {
        #expect(Command.Laws.copy(of: Command.Completion.Visitor<Every.Nested>(), visiting: Every.Nested.schema) { $0 })
        #expect(Command.Laws.copy(of: Command.Completion.Visitor<Git>(), visiting: Git.schema) { $0 })
        #expect(Command.Laws.copy(of: Command.Help<Git>.Visitor(configuration: Git.configuration), visiting: Git.schema) { $0.render() })
        let parser = try Command.Schema.Parser(argv: ["a"], rootName: "flat", root: Every.Flat())
        #expect(Command.Laws.copy(of: parser, visiting: Every.Flat.schema) { $0.root })
        #expect(!Command.Laws.copy(of: Shared(), visiting: Every.Leaf.schema) { $0.count })
    }

    @Test
    func `each command obeys the laws of a command`() {
        #expect(Command.Laws.names(of: Every.Nested.self))
        #expect(Command.Laws.names(of: Every.Flat.self))
        #expect(Command.Laws.names(of: Git.self))
        #expect(Command.Laws.names(of: Validate.Cross.self))
        #expect(Command.Laws.validation(of: ["in", "--loud", "--no-color"], initial: Every.Flat()))
        #expect(Command.Laws.validation(of: ["--mode", "far", "--remote"], initial: Validate.Cross()))
        #expect(Command.Laws.validation(of: ["status", "--short"], initial: Git.clone(Clone())))
    }

    @Test
    func `a command with two options of one name, and one that its validation changes, break the laws of a command`() {
        #expect(!Command.Laws.names(of: Twice.self))
        #expect(!Command.Laws.validation(of: [], initial: Twice()))
        #expect(!Command.Laws.validation(of: ["--remote"], initial: Validate.Cross()))
    }

    @Test
    func `each subcommand obeys the laws of a subcommand, and one that is known by another name breaks them`() {
        let clone = Command.Subcommand.Case("copy", aliases: ["cp"], help: .init(abstract: "Copy."), initial: { Clone() }, map: Git.clone)
        #expect(Command.Laws.completion(of: clone))
        #expect(Command.Laws.rendering(of: clone))
        #expect(Command.Laws.completion(of: clone.default))
        #expect(!Command.Laws.completion(of: Misnamed()))
        #expect(!Command.Laws.rendering(of: Misnamed()))
    }
}
