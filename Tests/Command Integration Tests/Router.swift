import Command

enum Router {}

extension Router {
    struct List: Command.`Protocol`, Equatable {
    }
}

extension Router.List {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "list", abstract: "List items.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {}
    }

    mutating func run() async throws(Command.Error) {}
}

extension Router {
    struct Clone: Command.`Protocol`, Equatable {
        var url: String

        init(url: String = "") {
            self.url = url
        }
    }
}

extension Router.Clone {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "clone", abstract: "Clone a repository.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.url, name: "url")
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Router {
    enum Defaulted: Command.`Protocol`, Equatable {
        case list(Router.List)
        case clone(Router.Clone)
    }
}

extension Router.Defaulted {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "router", abstract: "Router with a default.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case(
                    "list",
                    initial: { Router.List() },
                    map: Self.list
                ).default
                Command.Subcommand.Case(
                    "clone",
                    initial: { Router.Clone() },
                    map: Self.clone
                )
            }
        }
    }

    mutating func run() async throws(Command.Error) {
        switch self {
        case .list(var sub):
            try await sub.run()
            self = .list(sub)

        case .clone(var sub):
            try await sub.run()
            self = .clone(sub)
        }
    }
}

extension Router {
    enum Plain: Command.`Protocol`, Equatable {
        case list(Router.List)
        case clone(Router.Clone)
    }
}

extension Router.Plain {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "router-nodefault", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case(
                    "list",
                    initial: { Router.List() },
                    map: Self.list
                )
                Command.Subcommand.Case(
                    "clone",
                    initial: { Router.Clone() },
                    map: Self.clone
                )
            }
        }
    }

    mutating func run() async throws(Command.Error) {
        switch self {
        case .list(var sub):
            try await sub.run()
            self = .list(sub)

        case .clone(var sub):
            try await sub.run()
            self = .clone(sub)
        }
    }
}
