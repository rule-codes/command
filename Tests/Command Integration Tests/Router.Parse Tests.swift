import Testing

@testable import Command

@Suite
struct `Command.Subcommand.Case Tests` {

    @Test
    func `Empty argv dispatches the default subcommand`() throws(Command.Error) {
        let parsed = try Command.parse(
            Router.Defaulted.self,
            from: [],
            initial: .list(.init())
        )
        #expect(parsed == .list(Router.List()))
    }

    @Test
    func `Explicit subcommand overrides the default`() throws(Command.Error) {
        let parsed = try Command.parse(
            Router.Defaulted.self,
            from: ["clone", "https://example.com"],
            initial: .list(.init())
        )
        #expect(parsed == .clone(Router.Clone(url: "https://example.com")))
    }

    @Test
    func `Empty argv without a default throws .missingSubcommand`() {
        do throws(Command.Error) {
            _ = try Command.parse(
                Router.Plain.self,
                from: [],
                initial: .list(.init())
            )
            Issue.record("expected missingSubcommand throw")
        } catch {
            switch error {
            case .missingSubcommand(let available):
                #expect(available.contains("list"))
                #expect(available.contains("clone"))

            default:
                Issue.record("unexpected error: \(error)")
            }
        }
    }

    fileprivate enum Twice: Command.`Protocol`, Equatable {
        case list(Router.List)

        static var configuration: Command.Configuration { Command.Configuration(name: "twice") }

        static var schema: Command.Schema.Definition<Self> {
            Command.Schema.Definition<Self> {
                Command.Subcommand.Group<Self> {
                    Command.Subcommand.Case("first", isDefault: true, initial: { Router.List() }, map: { .list($0) })
                    Command.Subcommand.Case("second", isDefault: true, initial: { Router.List() }, map: { .list($0) })
                }
            }
        }

        mutating func run() async throws(Command.Error) {}
    }

    @Test
    func `A group with two defaults is refused and both are named`() {
        #expect(
            throws: Command.Error.validationFailed(
                reason: "Command.Subcommand.Group declares more than one default subcommand: first, second; "
                    + "at most one is permitted per group."
            )
        ) {
            try Command.parse(Twice.self, from: ["first"], initial: .list(.init()))
        }
    }
}
