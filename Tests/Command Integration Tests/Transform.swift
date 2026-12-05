import Argument_Test_Support
import Command

enum Transform {}

extension Transform {
    struct Host: Sendable, Equatable {
        let scheme: String
        let host: String
    }
}

extension Transform.Host {

    static func parse(_ string: String) -> Self? {
        var schemeChars: [Character] = []
        var hostChars: [Character] = []
        var seenColon = false
        var seenFirstSlash = false
        var seenSecondSlash = false
        for character in string {
            if !seenColon {
                if character == ":" {
                    seenColon = true
                } else {
                    schemeChars.append(character)
                }
                continue
            }
            if !seenFirstSlash {
                guard character == "/" else { return nil }
                seenFirstSlash = true
                continue
            }
            if !seenSecondSlash {
                guard character == "/" else { return nil }
                seenSecondSlash = true
                continue
            }
            hostChars.append(character)
        }
        guard seenSecondSlash else { return nil }
        guard !schemeChars.isEmpty, !hostChars.isEmpty else { return nil }
        return Self(
            scheme: String(schemeChars),
            host: String(hostChars)
        )
    }
}

extension Transform {
    struct Positional: Command.`Protocol`, Equatable {
        var endpoint: Transform.Host

        init(endpoint: Transform.Host = Transform.Host(scheme: "", host: "")) {
            self.endpoint = endpoint
        }
    }
}

extension Transform.Positional {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "transformed-positional",
            abstract: "Bind a positional through a transform closure."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional<Self, Transform.Host>(
                \.endpoint,
                name: "endpoint",
                help: .init(abstract: "The endpoint in scheme://host form."),
                transform: { string throws(Command.Error) in
                    guard let parsed = Transform.Host.parse(string) else {
                        throw .invalidValue(
                            name: "endpoint",
                            value: string,
                            position: .init(argvIndex: 0, byteOffset: 0)
                        )
                    }
                    return parsed
                }
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Transform {
    struct Option: Command.`Protocol`, Equatable {
        var endpoint: Transform.Host

        init(endpoint: Transform.Host = Transform.Host(scheme: "", host: "")) {
            self.endpoint = endpoint
        }
    }
}

extension Transform.Option {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "transformed-option",
            abstract: "Bind an option through a transform closure."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option<Self, Transform.Host>(
                \.endpoint,
                name: .literal(long: "endpoint"),
                help: .init(abstract: "The endpoint in scheme://host form."),
                transform: { string throws(Command.Error) in
                    guard let parsed = Transform.Host.parse(string) else {
                        throw .invalidValue(
                            name: "--endpoint",
                            value: string,
                            position: .init(argvIndex: 0, byteOffset: 0)
                        )
                    }
                    return parsed
                }
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Transform.Positional {
    struct Many: Command.`Protocol`, Equatable {
        var endpoints: [Transform.Host]

        init(endpoints: [Transform.Host] = []) {
            self.endpoints = endpoints
        }
    }
}

extension Transform.Positional.Many {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "transformed-positional-many",
            abstract: "Bind a rest-positional through a transform closure."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional<Self, Transform.Host>.Many(
                \.endpoints,
                name: "endpoints",
                help: .init(abstract: "Endpoint values in scheme://host form."),
                transform: { string throws(Command.Error) in
                    guard let parsed = Transform.Host.parse(string) else {
                        throw .invalidValue(
                            name: "endpoints",
                            value: string,
                            position: .init(argvIndex: 0, byteOffset: 0)
                        )
                    }
                    return parsed
                }
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Transform.Option {
    struct Many: Command.`Protocol`, Equatable {
        var endpoints: [Transform.Host]

        init(endpoints: [Transform.Host] = []) {
            self.endpoints = endpoints
        }
    }
}

extension Transform.Option.Many {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "transformed-option-many",
            abstract: "Bind a repeatable option through a transform closure."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option<Self, Transform.Host>.Many(
                \.endpoints,
                name: .literal(long: "endpoint"),
                help: .init(abstract: "Endpoint values in scheme://host form."),
                transform: { string throws(Command.Error) in
                    guard let parsed = Transform.Host.parse(string) else {
                        throw .invalidValue(
                            name: "--endpoint",
                            value: string,
                            position: .init(argvIndex: 0, byteOffset: 0)
                        )
                    }
                    return parsed
                }
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}
