import Testing

@testable import Command

extension `Command Tests` {
    @Suite
    struct `Glued Short Option` {

        @Test
        func `-Dfoo=bar binds 'foo=bar' to the short option -D`() throws(Command.Error) {
            let parsed = try Command.parse(
                Tokenization.Glued.D.self,
                from: ["-Dfoo=bar"],
                initial: .init()
            )
            #expect(parsed == Tokenization.Glued.D(define: "foo=bar"))
        }

        @Test
        func `-Xmx2g binds 'mx2g' to the short option -X (javac style)`() throws(Command.Error) {
            let parsed = try Command.parse(
                Tokenization.Glued.X.self,
                from: ["-Xmx2g"],
                initial: .init()
            )
            #expect(parsed == Tokenization.Glued.X(jvmFlag: "mx2g"))
        }

        @Test
        func `-fvalue regression check — single-char glued form still works`() throws(Command.Error) {
            let parsed = try Command.parse(
                Tokenization.Glued.F.self,
                from: ["-fvalue"],
                initial: .init()
            )
            #expect(parsed == Tokenization.Glued.F(flag: "value"))
        }
    }
}

extension `Command Tests` {
    @Suite
    struct `Negative Number Positional` {

        @Test
        func `-5 with a single Int positional binds value == -5`() throws(Command.Error) {
            let parsed = try Command.parse(
                Tokenization.Negative.Integral.self,
                from: ["-5"],
                initial: .init()
            )
            #expect(parsed == Tokenization.Negative.Integral(value: -5))
        }

        @Test
        func `-3.14 with a Float positional binds value == -3.14`() throws(Command.Error) {
            let parsed = try Command.parse(
                Tokenization.Negative.Fractional.self,
                from: ["-3.14"],
                initial: .init()
            )
            #expect(parsed == Tokenization.Negative.Fractional(value: -3.14))
        }

        @Test
        func `Schema-explicit -5 flag wins over numeric-positional heuristic`() throws(Command
            .Error)
        {

            let parsed = try Command.parse(
                Tokenization.Negative.Flagged.self,
                from: ["-5", "7"],
                initial: .init()
            )
            #expect(parsed == Tokenization.Negative.Flagged(fiveFlag: true, value: 7))
        }
    }
}

enum `Command.Schema.Parser Suggestion Tests` {}

extension `Command.Schema.Parser Suggestion Tests` {
    @Suite
    struct Test {

        @Test
        func `Unknown long option --buld suggests 'build'`() {
            do throws(Command.Error) {
                _ = try Command.parse(
                    Tokenization.Build.self,
                    from: ["--buld"],
                    initial: .init()
                )
                Issue.record("Expected unknownLongOption throw")
            } catch {
                switch error {
                case .unknownLongOption(let name, _, let suggestion):
                    #expect(name == "--buld")
                    #expect(suggestion == "build")

                default:
                    Issue.record("Expected unknownLongOption, got \(error)")
                }
            }
        }

        @Test
        func `Unknown subcommand 'clne' suggests 'clone'`() {
            do throws(Command.Error) {
                _ = try Command.parse(
                    Tokenization.Suggest.self,
                    from: ["clne"],
                    initial: .clone(.init())
                )
                Issue.record("Expected unknownSubcommand throw")
            } catch {
                switch error {
                case .unknownSubcommand(let name, _, let suggestion):
                    #expect(name == "clne")
                    #expect(suggestion == "clone")

                default:
                    Issue.record("Expected unknownSubcommand, got \(error)")
                }
            }
        }

        @Test
        func `Far-from-any-declared-name '--xyz' carries nil suggestion`() {
            do throws(Command.Error) {
                _ = try Command.parse(
                    Tokenization.Build.self,
                    from: ["--xyz"],
                    initial: .init()
                )
                Issue.record("Expected unknownLongOption throw")
            } catch {
                switch error {
                case .unknownLongOption(let name, _, let suggestion):
                    #expect(name == "--xyz")
                    #expect(suggestion == nil)

                default:
                    Issue.record("Expected unknownLongOption, got \(error)")
                }
            }
        }
    }
}
