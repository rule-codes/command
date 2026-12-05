import Argument_Test_Support
import Command

enum Tokenization {}

extension Tokenization {
    enum Glued {}

    enum Negative {}
}

extension Tokenization.Glued {
    struct D: Command.`Protocol`, Equatable {
        var define: String

        init(define: String = "") {
            self.define = define
        }
    }
}

extension Tokenization.Glued.D {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "glued-d", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(\.define, name: .literal(short: "D"))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Glued {
    struct X: Command.`Protocol`, Equatable {
        var jvmFlag: String

        init(jvmFlag: String = "") {
            self.jvmFlag = jvmFlag
        }
    }
}

extension Tokenization.Glued.X {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "glued-x", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(\.jvmFlag, name: .literal(short: "X"))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Glued {
    struct F: Command.`Protocol`, Equatable {
        var flag: String

        init(flag: String = "") {
            self.flag = flag
        }
    }
}

extension Tokenization.Glued.F {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "glued-f", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Option(\.flag, name: .literal(short: "f"))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Negative {
    struct Integral: Command.`Protocol`, Equatable {
        var value: Int

        init(value: Int = 0) {
            self.value = value
        }
    }
}

extension Tokenization.Negative.Integral {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "neg-int", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.value, name: "value")
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Negative {
    struct Fractional: Command.`Protocol`, Equatable {
        var value: Float

        init(value: Float = 0) {
            self.value = value
        }
    }
}

extension Tokenization.Negative.Fractional {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "neg-float", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.value, name: "value")
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Negative {
    struct Flagged: Command.`Protocol`, Equatable {
        var fiveFlag: Bool
        var value: Int

        init(fiveFlag: Bool = false, value: Int = 0) {
            self.fiveFlag = fiveFlag
            self.value = value
        }
    }
}

extension Tokenization.Negative.Flagged {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "flag-five", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Flag(\.fiveFlag, name: .literal(short: "5"))
            Command.Positional(\.value, name: "value")
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization {
    struct Build: Command.`Protocol`, Equatable {
        var build: Bool

        init(build: Bool = false) {
            self.build = build
        }
    }
}

extension Tokenization.Build {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "buildcmd", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Flag(\.build, name: .literal(long: "build"))
        }
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Suggest {
    struct Clone: Command.`Protocol`, Equatable {}
}

extension Tokenization.Suggest.Clone {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "clone", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {}
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Suggest {
    struct Commit: Command.`Protocol`, Equatable {}
}

extension Tokenization.Suggest.Commit {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "commit", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {}
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization.Suggest {
    struct Checkout: Command.`Protocol`, Equatable {}
}

extension Tokenization.Suggest.Checkout {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "checkout", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {}
    }

    mutating func run() async throws(Command.Error) {}
}

extension Tokenization {
    enum Suggest: Command.`Protocol`, Equatable {
        case clone(Tokenization.Suggest.Clone)
        case commit(Tokenization.Suggest.Commit)
        case checkout(Tokenization.Suggest.Checkout)
    }
}

extension Tokenization.Suggest {
    static var configuration: Command.Configuration {
        Command.Configuration(name: "git", abstract: "")
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Subcommand.Group {
                Command.Subcommand.Case(
                    "clone",
                    initial: { Tokenization.Suggest.Clone() },
                    map: Self.clone
                )
                Command.Subcommand.Case(
                    "commit",
                    initial: { Tokenization.Suggest.Commit() },
                    map: Self.commit
                )
                Command.Subcommand.Case(
                    "checkout",
                    initial: { Tokenization.Suggest.Checkout() },
                    map: Self.checkout
                )
            }
        }
    }

    mutating func run() async throws(Command.Error) {}
}
