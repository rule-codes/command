import Testing

@testable import Command

enum `Command.Tokenizer Tests` {}

extension `Command.Tokenizer Tests` {
    @Suite
    struct Test {

        @Test
        func `--long emits .long(name)`() throws(Command.Error) {
            let argv = ["--verbose"]
            let tokens = try Command.Tokenizer().tokenize(argv)
            #expect(tokens.map(\.kind) == [.long("verbose")])
        }

        @Test
        func `--name=value emits .long(name) + .value(v)`() throws(Command.Error) {
            let argv = ["--count=3"]
            let tokens = try Command.Tokenizer().tokenize(argv)
            #expect(tokens.map(\.kind) == [.long("count"), .value("3")])
        }

        @Test
        func `--name value emits .long(name) then operand → .positional(value)`() throws(Command
            .Error)
        {
            let argv = ["--count", "3"]
            let tokens = try Command.Tokenizer().tokenize(argv)

            #expect(tokens.map(\.kind) == [.long("count"), .positional("3")])
        }

        @Test
        func `-f emits .shortCluster('f')`() throws(Command.Error) {
            let argv = ["-f"]
            let tokens = try Command.Tokenizer().tokenize(argv)

            #expect(tokens.map(\.kind) == [.shortCluster("f")])
        }

        @Test
        func `-fvalue emits .shortCluster('f') + .value('value') (Guideline 6)`() throws(Command
            .Error)
        {
            let argv = ["-fvalue"]
            let tokens = try Command.Tokenizer().tokenize(argv)

            #expect(tokens.map(\.kind) == [.shortCluster("f"), .value("value")])
        }

        @Test
        func `Bare operand emits .positional`() throws(Command.Error) {
            let argv = ["hello"]
            let tokens = try Command.Tokenizer().tokenize(argv)
            #expect(tokens.map(\.kind) == [.positional("hello")])
        }

        @Test
        func `-- emits .endOfOptions; subsequent argv emit .positional`() throws(Command.Error) {
            let argv = ["--", "--still-positional"]
            let tokens = try Command.Tokenizer().tokenize(argv)
            #expect(tokens.map(\.kind) == [.endOfOptions, .positional("--still-positional")])
        }

        @Test
        func `Mixed long-option + positional + flag argv`() throws(Command.Error) {
            let argv = ["--count", "3", "--verbose", "hello"]
            let tokens = try Command.Tokenizer().tokenize(argv)
            #expect(
                tokens.map(\.kind) == [
                    .long("count"),
                    .positional("3"),
                    .long("verbose"),
                    .positional("hello"),
                ]
            )
        }

        @Test
        func `each token of the utility syntax has its kind of argument`() {
            #expect(Command.Tokenizer.map(l2Kind: .shortFlag("a")) == .shortCluster("a"))
            #expect(Command.Tokenizer.map(l2Kind: .shortCluster("ab")) == .shortCluster("ab"))
            #expect(Command.Tokenizer.map(l2Kind: .shortValue("b")) == .value("b"))
            #expect(Command.Tokenizer.map(l2Kind: .operand("c")) == .positional("c"))
            #expect(Command.Tokenizer.map(l2Kind: .endOfOptions) == .endOfOptions)
        }

        @Test
        func `each token keeps the range of its element, counted in bytes`() throws(Command.Error) {
            let tokens = try Command.Tokenizer().tokenize(["é", "--a=b", "", "-x"])
            #expect(tokens.map(\.kind) == [.positional("é"), .long("a"), .value("b"), .positional(""), .shortCluster("x")])
            #expect(tokens.map { "\($0.range)" } == ["0..<2", "2..<7", "2..<7", "7..<7", "7..<9"])
        }
    }
}
