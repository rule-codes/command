import Testing

@testable import Command

extension `Command Tests` {
    @Suite
    struct `Optional Argument` {

        @Test
        func `Both options absent: retain nil defaults`() throws(Command.Error) {
            let parsed = try Command.parse(
                Unset.self,
                from: [],
                initial: Unset()
            )
            #expect(parsed == Unset(label: nil, count: nil))
        }

        @Test
        func `--label populates Optional<String> to .some`() throws(Command.Error) {
            let parsed = try Command.parse(
                Unset.self,
                from: ["--label", "hello"],
                initial: Unset()
            )
            #expect(parsed == Unset(label: "hello", count: nil))
        }

        @Test
        func `--count populates Optional<Int> to .some`() throws(Command.Error) {
            let parsed = try Command.parse(
                Unset.self,
                from: ["--count", "42"],
                initial: Unset()
            )
            #expect(parsed == Unset(label: nil, count: 42))
        }

        @Test
        func `Both options present`() throws(Command.Error) {
            let parsed = try Command.parse(
                Unset.self,
                from: ["--label", "x", "--count", "7"],
                initial: Unset()
            )
            #expect(parsed == Unset(label: "x", count: 7))
        }

        @Test
        func `--label= empty argv produces .some("")`() throws(Command.Error) {

            let parsed = try Command.parse(
                Unset.self,
                from: ["--label", ""],
                initial: Unset()
            )
            #expect(parsed == Unset(label: "", count: nil))
        }

        @Test
        func `Invalid Int argv surfaces .invalidValue`() {
            do throws(Command.Error) {
                _ = try Command.parse(
                    Unset.self,
                    from: ["--count", "not-num"],
                    initial: Unset()
                )
                Issue.record("Expected invalidValue, parse succeeded")
            } catch {
                switch error {
                case .invalidValue:
                    break

                default:
                    Issue.record("Expected invalidValue, got \(error)")
                }
            }
        }

        @Test
        func `--count=value form populates Optional<Int>`() throws(Command.Error) {
            let parsed = try Command.parse(
                Unset.self,
                from: ["--count=99"],
                initial: Unset()
            )
            #expect(parsed == Unset(label: nil, count: 99))
        }
    }
}
