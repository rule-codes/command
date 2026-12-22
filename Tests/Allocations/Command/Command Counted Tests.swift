#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Command
    import Command_Interface
    import Testing

    extension Allocations {
        static let binding = Command.Subcommand.Derived<Int>(name: "a", parsing: { _ in 1 }, rendering: { _, _ in })

        @Test
        func `a group of one binding by hand`() {
            Self.record("Command.Subcommand.Group.Builder.buildExpression(_: Binding)", expected: 2) {
                Benchmark.consume(Command.Subcommand.Group<Int>.Builder.buildExpression(Self.binding))
            }
        }
    }
#endif
