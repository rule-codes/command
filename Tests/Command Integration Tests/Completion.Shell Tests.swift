import Process
import Testing

@testable import Command

extension Completion {
    @Suite
    struct Shell {
        static func installed(_ name: String) -> Bool {
            do throws(Process.Error) {
                _ = try Process.Spawn.Executable.resolve(name)
                return true
            } catch {
                return false
            }
        }

        static func script(_ shell: Command.Completion.Shell) -> String {
            var buffer = ""
            Command.Completion.Script<Completion.Tool>(shell).serialize(Completion.Tool.schema, into: &buffer)
            return buffer
        }

        static func run(_ name: String, _ arguments: [String]) throws -> Process.Output {
            try Process.Spawn.run(
                .init(
                    executable: try Process.Spawn.Executable.resolve(name),
                    arguments: arguments,
                    stdout: .pipe,
                    stderr: .pipe
                )
            )
        }

        static func offers(_ words: [String]) throws -> [String] {
            let line = words.map(Command.Completion.Node.quoted).joined(separator: " ")
            let code = """
                \(script(.bash))
                COMP_WORDS=(\(line))
                COMP_CWORD=\(words.indices.last ?? 0)
                _tool_complete
                if ((${#COMPREPLY[@]})); then printf '%s\\n' "${COMPREPLY[@]}"; fi
                """
            let output = try run("bash", ["--norc", "-c", code])
            #expect(output.succeeded, "\(output.error)")
            return output.output.split(separator: "\n").map(String.init)
        }

        @Test(.enabled(if: installed("bash")))
        func `bash offers subcommands, aliases and options along the line`() throws {
            #expect(try Self.offers(["tool", ""]) == ["build", "b", "remote"])
            #expect(try Self.offers(["tool", "re"]) == ["remote"])
            #expect(try Self.offers(["tool", "remote", ""]) == ["add"])
            #expect(try Self.offers(["tool", "--v"]) == ["--version"])
            #expect(try Self.offers(["tool", "b", "--co"]) == ["--color"])
            #expect(try Self.offers(["tool", "build", "--s"]) == [])
        }

        @Test(.enabled(if: installed("bash")))
        func `bash offers the values of options and positionals`() throws {
            #expect(try Self.offers(["tool", "build", "--mode", ""]) == ["debug", "release"])
            #expect(try Self.offers(["tool", "build", "-m", "r"]) == ["release"])
            #expect(try Self.offers(["tool", "build", "--mode", "=", "d"]) == ["debug"])
            #expect(try Self.offers(["tool", "build", "--mode", "="]) == ["debug", "release"])
            #expect(try Self.offers(["tool", "build", "--branch", "t"]) == ["topic"])
            #expect(try Self.offers(["tool", "build", "--note", ""]) == [])
            #expect(try Self.offers(["tool", "build", "--verbose", "r"]) == ["release"])
            #expect(try Self.offers(["tool", "build", "--mode", "debug", "d"]) == ["debug"])
        }

        @Test(.enabled(if: installed("bash")))
        func `bash offers words with quotes, dollar signs and brackets as one word each`() throws {
            #expect(try Self.offers(["tool", "build", "--who", ""]) == ["a\\ b", "it\\'s", "\\$x", "\\[y\\]"])
            #expect(try Self.offers(["tool", "build", "--who", "$"]) == ["\\$x"])
        }

        @Test(.enabled(if: installed("bash")))
        func `bash accepts the script`() throws {
            let output = try Self.run("bash", ["-n", "-c", Self.script(.bash)])
            #expect(output.succeeded, "\(output.error)")
        }

        @Test(.enabled(if: installed("zsh")))
        func `zsh accepts the script`() throws {
            let output = try Self.run("zsh", ["-n", "-c", Self.script(.zsh)])
            #expect(output.succeeded, "\(output.error)")
        }

        @Test(.enabled(if: installed("fish")))
        func `fish accepts the script and completes from it`() throws {
            let checked = try Self.run("fish", ["--no-config", "--no-execute", "-c", Self.script(.fish)])
            #expect(checked.succeeded, "\(checked.error)")
            for (line, expected) in [
                ("tool re", ["remote"]),
                ("tool remote a", ["add"]),
                ("tool build --mode r", ["release"]),
                ("tool b --branch t", ["topic"]),
                ("tool build --who it", ["it's"]),
            ] {
                let code = Self.script(.fish) + "\ncomplete -C \(Command.Completion.Node.fishQuoted(line))\n"
                let output = try Self.run("fish", ["--no-config", "-c", code])
                #expect(output.error.isEmpty, "\(output.error)")
                let offers = output.output.split(separator: "\n").map { String($0.prefix { $0 != "\t" }) }
                #expect(offers == expected, "\(line)")
            }
        }

        static func zshOffers(_ words: [String]) throws -> [String] {
            let line = words.map(Command.Completion.Node.quoted).joined(separator: " ")
            let code = """
                compdef() { : }
                compadd() { shift; print -rl -- "$@" }
                compset() { : }
                _describe() { print -rl -- "${(@P)2}" }
                \(script(.zsh))
                words=(\(line))
                CURRENT=\(words.count)
                _tool
                """
            let output = try run("zsh", ["-f", "-c", code])
            #expect(output.error.isEmpty, "\(output.error)")
            return output.output.split(separator: "\n").map(String.init)
        }

        @Test(.enabled(if: installed("zsh")))
        func `zsh reaches the same place along the line`() throws {
            #expect(try Self.zshOffers(["tool", "remote", ""]) == ["add:Add a remote."])
            #expect(try Self.zshOffers(["tool", "b", "--mode", ""]) == ["debug", "release"])
            #expect(try Self.zshOffers(["tool", "build", "--who", ""]) == ["a b", "it's", "$x", "[y]"])
            #expect(try Self.zshOffers(["tool", "build", "--branch", ""]) == ["main", "topic"])
        }
    }
}
