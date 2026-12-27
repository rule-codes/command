#if (os(macOS) || os(Linux)) && !DEBUG
    import Argument
    import Benchmark
    import Command
    import Testing

    private struct Counted: Command.`Protocol`, Equatable {
        var input = 0
        var sizes: [Int] = []
        var isLoud = false

        static let configuration = Command.Configuration(name: "counted", abstract: "Counts.")

        static let schema = Command.Schema.Definition<Self> {
            Command.Positional(\.input, name: "input")
            Command.Option.Many(\.sizes, name: .long(.literal("sizes")))
            Command.Flag(\.isLoud, name: .long(.literal("loud")))
        }

        mutating func run() async throws(Command.Error) {}
    }

    extension Allocations {
        static let argv = ["1", "--sizes", "22", "--loud", "--sizes=3"]

        @Test
        func `a command line with every token by hand`() {
            Self.record("Command.parse(_:from:initial:)", expected: 13) {
                do throws(Command.Error) {
                    Benchmark.consume(try Command.parse(Counted.self, from: Self.argv, initial: Counted()))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }

        @Test
        func `the help of a command by hand`() {
            var visitor = Command.Help<Counted>.Visitor(
                configuration: Counted.configuration,
                layout: .init(columns: nil, terminal: nil)
            )
            Counted.schema.accept(&visitor)
            let help = visitor
            Self.record("Command.Help.Visitor.render()", expected: 46) {
                Benchmark.consume(help.render())
            }
        }

        @Test
        func `the script of a command by hand`() {
            Self.record("Command.Completion.Script.serialize(_:into:)", expected: 38) {
                var buffer = ""
                Command.Completion.Script<Counted>(.bash).serialize(Counted.schema, into: &buffer)
                Benchmark.consume(buffer)
            }
        }
    }
#endif
