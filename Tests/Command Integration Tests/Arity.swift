import Argument_Test_Support
import Command

enum Arity {}

extension Arity {
    struct Shared: Sendable, Equatable {
        var root: String = "."
    }
}

extension Arity.Shared {
    static let schema: Command.Schema.Definition<Self> = .init {
        Command.Option(\.root, name: .literal(long: "root"))
    }
}

extension Arity {
    struct Plain: Command.`Protocol`, Equatable {
        var target: String = "kept"
    }
}

extension Arity.Plain {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "plain", abstract: "One optional positional.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.target, name: "target", arity: .atMost(1))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Arity {
    struct Required: Command.`Protocol`, Equatable {
        var target: String = ""
    }
}

extension Arity.Required {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "required", abstract: "One required positional.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.target, name: "target")
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Arity {
    struct Grouped: Command.`Protocol`, Equatable {
        var options: Arity.Shared = .init()
        var target: String = "kept"
    }
}

extension Arity.Grouped {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "grouped", abstract: "A group and an optional positional.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.options, schema: Arity.Shared.schema)
            Command.Positional(\.target, name: "target", arity: .atMost(1))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Arity {
    struct Destination: Sendable, Equatable {
        var target: String = "kept"
    }
}

extension Arity.Destination {
    static let schema: Command.Schema.Definition<Self> = .init {
        Command.Positional(\.target, name: "target", arity: .atMost(1))
    }
}

extension Arity {
    struct Nested: Command.`Protocol`, Equatable {
        var destination: Arity.Destination = .init()
    }
}

extension Arity.Nested {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "nested", abstract: "An optional positional inside a group.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.destination, schema: Arity.Destination.schema)
        }
    }

    mutating func run() async throws(Command.Error) {}
}
