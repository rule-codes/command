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
}
