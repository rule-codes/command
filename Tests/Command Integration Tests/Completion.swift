import Argument_Test_Support
import Command

enum Completion {
    enum Snapshot {}
}

extension Completion {
    enum Mode: String, CaseIterable, Argument.Codable {
        case debug
        case release

        init?(argument: String) {
            self.init(rawValue: argument)
        }

        var argument: String { rawValue }
    }

    struct Build: Command.`Protocol`, Equatable {
        var mode = Mode.debug
        var input = ""
        var output = ""
        var who = ""
        var branch = ""
        var note = ""
        var verbose = false
        var color = true
        var secret = false
        var target = Mode.debug
        var rest: [String] = []
    }

    struct Add: Command.`Protocol`, Equatable {
        var url = ""
    }

    enum Remote: Command.`Protocol`, Equatable {
        case add(Add)
    }

    enum Tool: Command.`Protocol`, Equatable {
        case build(Build)
        case remote(Remote)
        case hidden(Add)
    }
}

extension Completion.Build {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "build", abstract: "Build it.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(
                \.mode,
                name: .both(short: .literal("m"), long: .literal("mode")),
                help: .init(abstract: "The \"mode\" [of $HOME]: it's")
            )
            Command.Option(\.input, name: .literal(long: "input"), completion: .files(extensions: ["swift"]))
            Command.Option(\.output, name: .literal(long: "output"), completion: .directories)
            Command.Option(\.who, name: .literal(long: "who"), completion: .values(["a b", "it's", "$x", "[y]"]))
            Command.Option(\.branch, name: .literal(long: "branch"), completion: .lines(of: "printf 'main\\ntopic\\n'"))
            Command.Option(\.note, name: .literal(long: "note"))
            Command.Flag(\.verbose, name: .literal(long: "verbose"))
            Command.Flag<Self>.Inverted(\.color, base: .literal("color"))
            Command.Flag(\.secret, name: .literal(long: "secret"), visibility: .hidden)
            Command.Positional(\.target, name: "target")
            Command.Positional.Many(\.rest, name: "rest", completion: .files())
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Completion.Add {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "add", abstract: "Add a remote.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.url, name: "url")
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Completion.Remote {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "remote", abstract: "Manage remotes.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case("add", initial: { Completion.Add() }, map: Self.add)
            }
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Completion.Tool {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "tool", abstract: "A tool.", version: "1")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case(
                    "build",
                    aliases: ["b"],
                    help: .init(abstract: "Build \"it\": $now [all]'s"),
                    initial: { Completion.Build() },
                    map: Self.build
                )
                Command.Subcommand.Case("remote", initial: { Completion.Remote.add(.init()) }, map: Self.remote)
                Command.Subcommand.Case("hidden", visibility: .hidden, initial: { Completion.Add() }, map: Self.hidden)
            }
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Completion {
    struct Paging: Sendable, Equatable {
        var pager = ""
    }

    struct Install: Command.`Protocol`, Equatable {
        var shell = Command.Completion.Shell.bash
        var profile: Completion.Mode?
        var tags: [Completion.Mode] = []
        var verbosity = 0
        var paging = Completion.Paging()
    }
}

extension Completion.Paging {
    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(\.pager, name: .literal(long: "pager"))
        }
    }
}

extension Completion.Install {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "install", abstract: "Install the completion script.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(\.shell, name: .literal(long: "shell"))
            Command.Option(\.profile, name: .literal(long: "profile"))
            Command.Option<Self, Completion.Mode>.Many(\.tags, name: .literal(long: "tag"))
            Command.Flag<Self>.Count(\.verbosity, name: .literal(long: "verbose"))
            Command.Group(\.paging, schema: Completion.Paging.schema)
        }
    }

    mutating func run() async throws(Command.Error) {}
}
