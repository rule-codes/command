import Argument_Test_Support
import Environment
import Testing

@testable import Command

enum Variable {}

enum `Command Tests` {}

extension `Command Tests` {
    @Suite
    struct `Environment Variable` {

        @Test
        func `Env-var supplies value when option is absent from argv`() throws(Command.Error) {
            let parsed = try Environment.overlay(["ENVCOUNTED_COUNT_TEST": "7"]) {
                () throws(Command.Error) -> Variable.Counted in
                try Command.parse(Variable.Counted.self, from: ["hello"], initial: Variable.Counted())
            }
            #expect(parsed.count == 7)
            #expect(parsed.phrase == "hello")
        }

        @Test
        func `argv value takes precedence over env-var value`() throws(Command.Error) {
            let parsed = try Environment.overlay(["ENVCOUNTED_COUNT_TEST": "7"]) {
                () throws(Command.Error) -> Variable.Counted in
                try Command.parse(
                    Variable.Counted.self,
                    from: ["--count", "3", "hello"],
                    initial: Variable.Counted()
                )
            }
            #expect(parsed.count == 3)
        }

        @Test
        func `Unset env-var leaves the initial default in place`() throws(Command.Error) {

            let parsed = try Command.parse(
                Variable.Counted.self,
                from: ["hello"],
                initial: Variable.Counted()
            )
            #expect(parsed.count == 2)
        }

        @Test
        func `Env-var value that fails Argument.Codable throws .invalidEnvironmentValue`() {
            do throws(Command.Error) {
                _ = try Environment.overlay(["ENVCOUNTED_COUNT_TEST": "not-an-int"]) {
                    () throws(Command.Error) -> Variable.Counted in
                    try Command.parse(Variable.Counted.self, from: ["hello"], initial: Variable.Counted())
                }
                Issue.record("Expected .invalidEnvironmentValue, parse succeeded")
            } catch {
                switch error {
                case .invalidEnvironmentValue(let name, let envVar, let value):
                    #expect(name == "--count")
                    #expect(envVar == "ENVCOUNTED_COUNT_TEST")
                    #expect(value == "not-an-int")

                default:
                    Issue.record("Expected .invalidEnvironmentValue, got \(error)")
                }
            }
        }

        @Test
        func `Env-var fallback works for options inside an OptionGroup`() throws(Command.Error) {
            let parsed = try Environment.overlay([
                "ENVGROUP_OUTPUT_TEST": "/tmp/result"
            ]) {
                () throws(Command.Error) -> Variable.Grouped in
                try Command.parse(Variable.Grouped.self, from: ["mytarget"], initial: Variable.Grouped())
            }
            #expect(parsed.options.output == "/tmp/result")
            #expect(parsed.target == "mytarget")
        }
    }
}

extension Variable {
    struct Counted: Command.`Protocol`, Equatable {
        var phrase: String = ""
        var count: Int = 2
    }
}

extension Variable.Counted {
    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "envcounted",
            abstract: "Counts environment-variable fallback."
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.phrase, name: "phrase", help: .init(abstract: "A phrase."))
            Command.Option(
                \.count,
                name: .literal(long: "count"),
                help: .init(abstract: "Repeat count."),
                environment: "ENVCOUNTED_COUNT_TEST"
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Variable {
    struct Fragment: Sendable, Equatable {
        var verbose: Bool = false
        var output: String = "default"
    }
}

extension Variable.Fragment {
    static let schema: Command.Schema.Definition<Self> = .init {
        Command.Flag(\.verbose, name: .literal(long: "verbose"), help: .init(abstract: "Verbose."))
        Command.Option(
            \.output,
            name: .literal(long: "output"),
            help: .init(abstract: "Output path."),
            environment: "ENVGROUP_OUTPUT_TEST"
        )
    }
}

extension Variable {
    struct Grouped: Command.`Protocol`, Equatable {
        var options: Variable.Fragment = .init()
        var target: String = ""
    }
}

extension Variable.Grouped {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "envgrouped", abstract: "OptionGroup env-var.")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Group(\.options, schema: Variable.Fragment.schema)
            Command.Positional(\.target, name: "target", help: .init(abstract: "Target."))
        }
    }

    mutating func run() async throws(Command.Error) {}
}
