import Argument_Test_Support
import Command

enum Exclusive {}

extension Exclusive {
    struct Child: Command.`Protocol`, Equatable {
    }
}

extension Exclusive.Child {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "child", abstract: "A trivial child subcommand.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {}
    }

    mutating func run() async throws(Command.Error) {}
}

extension Exclusive {
    struct Flagged: Command.`Protocol`, Equatable {
        var verbose: Bool = false
        var selected: Selected = .child(Exclusive.Child())

        enum Selected: Equatable {
            case child(Exclusive.Child)
        }
    }
}

extension Exclusive.Flagged {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "rootflagwithgroup",
            abstract: "Root-level flag combined with a Subcommand.Group (F-001 fixture)."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Flag(
                \.verbose,
                name: .literal(long: "verbose"),
                help: .init(abstract: "Verbose.")
            )
            Command.Subcommand.Group {
                Command.Subcommand.Case(
                    "child",
                    initial: { Exclusive.Child() },
                    map: { Self(selected: .child($0)) }
                )
            }
        }
    }

    mutating func run() async throws(Command.Error) {}
}
