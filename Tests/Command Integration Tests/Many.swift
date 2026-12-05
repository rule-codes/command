import Argument_Test_Support
import Command

enum Many {}

extension Many {
    struct Positional: Command.`Protocol`, Equatable {
        var files: [String]

        init(files: [String] = []) {
            self.files = files
        }
    }
}

extension Many.Positional {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "many-positional",
            abstract: "Accept any number of file values."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional<Self, String>.Many(
                \.files,
                name: "files",
                help: .init(abstract: "Files to process.")
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Many {
    struct Option: Command.`Protocol`, Equatable {
        var tags: [String]

        init(tags: [String] = []) {
            self.tags = tags
        }
    }
}

extension Many.Option {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "many-option", abstract: "Accept repeated tag values.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option<Self, String>.Many(
                \.tags,
                name: .literal(long: "tag"),
                help: .init(abstract: "A tag (repeatable).")
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Many {
    struct Mixed: Command.`Protocol`, Equatable {
        var command: String
        var arguments: [String]

        init(command: String = "", arguments: [String] = []) {
            self.command = command
            self.arguments = arguments
        }
    }
}

extension Many.Mixed {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "mixed", abstract: "First fixed, rest variadic.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.command, name: "command")
            Command.Positional<Self, String>.Many(
                \.arguments,
                name: "arguments",
                help: .init(abstract: "Remaining arguments.")
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}
