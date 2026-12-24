#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Command
    import Command_Interface
    import JSON
    import Testing

    extension Allocations {
        static let members = [JSON.Shape.Member(key: "a", shape: .any, isRequired: true)]

        static let subcommand = Command.Subcommand.Derived<Int>(name: "a", parsing: { _ in 1 }, rendering: { _, _ in })
        static let subcommands = [subcommand]

        @Test
        func `the help of the values into a reserved buffer by hand`() {
            Self.record("Command.Values.render(_:fields:titled:abstract:discussion:into:layout:)", expected: 10) {
                var buffer = ""
                buffer.reserveCapacity(1024)
                Command.Values.render(
                    Self.members,
                    titled: "a",
                    abstract: "a",
                    into: &buffer,
                    layout: .init(columns: nil, terminal: nil)
                )
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `the list of the subcommands into a reserved buffer by hand`() {
            Self.record("Command.Subcommand.Derived.render(_:titled:discussion:into:layout:)", expected: 10) {
                var buffer = ""
                buffer.reserveCapacity(1024)
                Command.Subcommand.Derived.render(
                    Self.subcommands,
                    titled: "a",
                    into: &buffer,
                    layout: .init(columns: nil, terminal: nil)
                )
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `a refused missing option by hand`() {
            Self.record("Command.Values.json(_:)", expected: 1) {
                do throws(Command.Error) {
                    Benchmark.consume(try Command.Values().json(Self.members))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }
    }
#endif
