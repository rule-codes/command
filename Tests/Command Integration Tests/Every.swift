import Argument_Test_Support
import Command

enum Every {}

extension Every {
    struct Leaf: Sendable, Equatable {
        var input: String = "in.txt"
        var extras: [String] = []
        var out: String = "a.out"
        var tags: [String] = []
        var force = false
        var loud: Int = 0
        var color = true
        var cache = false
        var operation: Operation = .add
    }

    struct Middle: Sendable, Equatable {
        var leaf: Every.Leaf = .init()
    }

    struct Nested: Command.`Protocol`, Equatable {
        var middle: Every.Middle = .init()
    }

    struct Flat: Command.`Protocol`, Equatable {
        var leaf: Every.Leaf = .init()
    }
}

extension Every.Leaf {
    static let schema: Command.Schema.Definition<Self> = .init {
        Command.Positional(\.input, name: "input", help: .init(abstract: "Input file."))
        Command.Positional.Many(\.extras, name: "extras", help: .init(abstract: "More files."))
        Command.Option(\.out, name: .both(short: .literal("o"), long: .literal("out")), help: .init(abstract: "Output file."))
        Command.Option.Many(\.tags, name: .both(short: .literal("t"), long: .literal("tag")), help: .init(abstract: "A tag."))
        Command.Flag(\.force, name: .both(short: .literal("f"), long: .literal("force")), help: .init(abstract: "Overwrite."))
        Command.Flag.Count(\.loud, name: .both(short: .literal("l"), long: .literal("loud")), help: .init(abstract: "Say more."))
        Command.Flag.Inverted(\.color, base: .literal("color"), help: .init(abstract: "Colour the output."))
        Command.Flag.Inverted(\.cache, base: .literal("cache"), inversion: .prefixedEnableDisable, help: .init(abstract: "Keep a cache."))
        Command.Flag<Self>.Enumerable<Operation>(\.operation, help: .init(abstract: "Operation:"))
    }
}

extension Every.Middle {
    static let schema: Command.Schema.Definition<Self> = .init {
        Command.Group(\.leaf, schema: Every.Leaf.schema)
    }
}

extension Every.Nested {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "nested", abstract: "Option groups two deep.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.middle, schema: Every.Middle.schema)
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Every.Flat {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "flat", abstract: "One option group.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.leaf, schema: Every.Leaf.schema)
        }
    }

    mutating func run() async throws(Command.Error) {}
}
