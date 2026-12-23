import Argument_Test_Support
import Testing

@testable import Command

@Suite
struct `Command.Schema.Definition Tests` {

    fileprivate struct TestRoot: Sendable, Equatable {
        var phrase: String = ""
        var count: Int = 0
        var verbose: Bool = false
    }

    @Test
    func `Builder closure accepts mixed-kind nodes`() {
        let definition = Command.Schema.Definition<TestRoot> {
            Command.Positional(\.phrase, name: "phrase")
            Command.Option(
                \.count,
                name: .literal(long: "count")
            )
            Command.Flag(
                \.verbose,
                name: .literal(long: "verbose")
            )
        }
        #expect(definition.nodes.count == 3)
    }

    @Test
    func `Definition supports empty schemas`() {
        let definition = Command.Schema.Definition<TestRoot> {}
        #expect(definition.nodes.isEmpty)
    }

    @Test
    func `Builder keeps the order of its nodes`() {
        let definition = Command.Schema.Definition<TestRoot> {
            Command.Positional(\.phrase, name: "p")
            Command.Flag(\.verbose, name: .literal(long: "v"))
        }
        #expect(definition.nodes.count == 2)
        #expect(definition.nodes.first is Command.Positional<TestRoot, String>)
    }

    @Test
    func `Builder takes the nodes a loop declares`() {
        let definition = Command.Schema.Definition<TestRoot> {
            for name in ["first", "second"] {
                Command.Positional(\.phrase, name: name)
            }
        }
        #expect(definition.nodes.count == 2)
    }

    fileprivate struct Fragment: Sendable, Equatable {
        var name: String = ""
    }

    fileprivate struct CompositeRoot: Sendable, Equatable {
        var fragment: Fragment = .init()
        var count: Int = 0
    }

    @Test
    func `OptionGroup is a Schema.Node`() {

        let definition = Command.Schema.Definition<CompositeRoot> {
            Command.Group(\.fragment, schema: Fragment.schema)
            Command.Option(\.count, name: .literal(long: "count"))
        }
        #expect(definition.nodes.count == 2)
    }

    @Test
    func `OptionGroup with default visibility`() {
        let group = Command.Group<CompositeRoot, Fragment>(
            \.fragment,
            schema: Fragment.schema
        )
        #expect(group.visibility == .visible)
    }

    @Test
    func `OptionGroup with explicit hidden visibility`() {
        let group = Command.Group<CompositeRoot, Fragment>(
            \.fragment,
            schema: Fragment.schema,
            visibility: .hidden
        )
        #expect(group.visibility == .hidden)
    }
}

extension `Command.Schema.Definition Tests`.Fragment {
    static let schema: Command.Schema.Definition<Self> = .init {
        Command.Option(\.name, name: .literal(long: "name"))
    }
}
