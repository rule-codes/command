import Argument_Test_Support
import Command

enum Group {}

extension Group {
    struct Shared: Sendable, Equatable {

        var root: String = "."
    }
}

extension Group.Shared {

    static let schema: Command.Schema.Definition<Self> = .init {
        Command.Option(
            \.root,
            name: .literal(long: "root"),
            help: .init(abstract: "Repository root directory.")
        )
    }
}

extension Group {
    struct Build: Command.`Protocol`, Equatable {
        var options: Group.Shared = .init()
        var target: String = ""
    }
}

extension Group.Build {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "build", abstract: "Build a target.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.options, schema: Group.Shared.schema)
            Command.Positional(\.target, name: "target", help: .init(abstract: "Target name."))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Group {
    struct Test: Command.`Protocol`, Equatable {
        var options: Group.Shared = .init()
        var filter: String = ""
    }
}

extension Group.Test {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "test", abstract: "Run tests.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.options, schema: Group.Shared.schema)
            Command.Positional(\.filter, name: "filter", help: .init(abstract: "Test filter."))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Group {
    enum CLI: Command.`Protocol`, Equatable {
        case build(Group.Build)
        case test(Group.Test)
    }
}

extension Group.CLI {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "og",
            abstract: "Demonstrates option groups across subcommands."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case(
                    "build",
                    initial: { Group.Build() },
                    map: Self.build
                )
                Command.Subcommand.Case(
                    "test",
                    initial: { Group.Test() },
                    map: Self.test
                )
            }
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Group {
    struct Flat: Command.`Protocol`, Equatable {
        var options: Group.Shared = .init()
        var name: String = ""
    }
}

extension Group.Flat {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "ogflat", abstract: "Flat schema with one OptionGroup.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.options, schema: Group.Shared.schema)
            Command.Positional(\.name, name: "name", help: .init(abstract: "A name."))
        }
    }

    mutating func run() async throws(Command.Error) {}
}
