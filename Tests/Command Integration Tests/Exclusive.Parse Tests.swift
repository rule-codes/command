import Testing

@testable import Command

extension `Command Tests` {
    @Suite
    struct `Root Level Group Validation` {

        @Test
        func `Root-level flag combined with Subcommand.Group throws .validationFailed`() {
            do throws(Command.Error) {
                _ = try Command.parse(
                    Exclusive.Flagged.self,
                    from: ["--verbose", "child"],
                    initial: Exclusive.Flagged()
                )
                Issue.record("Expected .validationFailed, parse succeeded")
            } catch {
                switch error {
                case .validationFailed:
                    break

                default:
                    Issue.record("Expected .validationFailed, got \(error)")
                }
            }
        }

        @Test
        func `Rejection fires even when argv omits the root-level flag`() {

            do throws(Command.Error) {
                _ = try Command.parse(
                    Exclusive.Flagged.self,
                    from: ["child"],
                    initial: Exclusive.Flagged()
                )
                Issue.record("Expected .validationFailed, parse succeeded")
            } catch {
                switch error {
                case .validationFailed:
                    break

                default:
                    Issue.record("Expected .validationFailed, got \(error)")
                }
            }
        }
    }
}
