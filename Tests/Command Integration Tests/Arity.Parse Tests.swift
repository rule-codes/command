import Testing

@testable import Command

enum `Arity.Parse Tests` {}

extension `Arity.Parse Tests` {
    @Suite
    struct `Command.Positional arity Parse Tests` {

        @Test
        func `Optional positional keeps the root's value when absent`() throws(Command.Error) {
            let parsed = try Command.parse(Arity.Plain.self, from: [], initial: Arity.Plain())
            #expect(parsed.target == "kept")
        }

        @Test
        func `Optional positional takes a value when given`() throws(Command.Error) {
            let parsed = try Command.parse(
                Arity.Plain.self,
                from: ["x"],
                initial: Arity.Plain()
            )
            #expect(parsed.target == "x")
        }

        @Test
        func `Optional positional refuses a second value and names itself`() {
            #expect(
                throws: Command.Error.validationFailed(
                    reason: "Expected at most 1 value(s) for positional 'target', got 2."
                )
            ) {
                _ = try Command.parse(
                    Arity.Plain.self,
                    from: ["x", "y"],
                    initial: Arity.Plain()
                )
            }
        }

        @Test
        func `Required positional without a value is still refused`() {
            do throws(Command.Error) {
                _ = try Command.parse(
                    Arity.Required.self,
                    from: [],
                    initial: Arity.Required()
                )
                Issue.record("Expected missingPositional, parse succeeded")
            } catch {
                switch error {
                case .missingPositional(let name, _): #expect(name == "target")
                default: Issue.record("Expected missingPositional, got \(error)")
                }
            }
        }

        @Test
        func `Optional positional in a group keeps the root's value when absent`()
            throws(Command.Error)
        {
            let parsed = try Command.parse(
                Arity.Grouped.self,
                from: ["--root", "/r"],
                initial: Arity.Grouped()
            )
            #expect(parsed.target == "kept")
            #expect(parsed.options.root == "/r")
        }

        @Test
        func `Optional positional in a group refuses a second value and names itself`() {
            #expect(
                throws: Command.Error.validationFailed(
                    reason: "Expected at most 1 value(s) for positional 'target', got 2."
                )
            ) {
                _ = try Command.parse(
                    Arity.Grouped.self,
                    from: ["x", "y"],
                    initial: Arity.Grouped()
                )
            }
        }

        @Test
        func `Optional positional of a group's own schema keeps the root's value when absent`()
            throws(Command.Error)
        {
            let parsed = try Command.parse(Arity.Nested.self, from: [], initial: Arity.Nested())
            #expect(parsed.destination.target == "kept")
        }

        @Test
        func `Optional positional of a group's own schema takes a value when given`() throws(Command.Error) {
            let parsed = try Command.parse(Arity.Nested.self, from: ["x"], initial: Arity.Nested())
            #expect(parsed.destination.target == "x")
        }

        @Test
        func `Optional positional of a group's own schema refuses a second value and names itself`() {
            #expect(
                throws: Command.Error.validationFailed(
                    reason: "Expected at most 1 value(s) for positional 'target', got 2."
                )
            ) {
                _ = try Command.parse(Arity.Nested.self, from: ["x", "y"], initial: Arity.Nested())
            }
        }
    }
}
