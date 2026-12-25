import Testing

@testable import Command

extension Completion {
    @Suite
    struct Model {
        private static var node: Command.Completion.Node {
            var visitor = Command.Completion.Visitor<Completion.Tool>()
            Completion.Tool.schema.accept(&visitor)
            return visitor.node(configuration: Completion.Tool.configuration, name: "tool")
        }

        private static func option(_ spelling: String) -> Command.Completion.Option? {
            node.subcommands.first?.options.first { $0.spellings.contains(spelling) }
        }

        @Test
        func `subcommands come at every depth with their aliases and abstracts, the hidden one not`() {
            #expect(Self.node.subcommands.map(\.name) == ["build", "remote"])
            #expect(Self.node.subcommands[0].aliases == ["b"])
            #expect(Self.node.subcommands[0].abstract == "Build \"it\": $now [all]'s")
            #expect(Self.node.subcommands[1].abstract == "Manage remotes.")
            #expect(Self.node.subcommands[1].subcommands.map(\.name) == ["add"])
        }

        @Test
        func `options have both names, inverted flags both forms and hidden ones none`() {
            #expect(Self.option("--mode")?.spellings == ["-m", "--mode"])
            #expect(Self.option("--color") != nil)
            #expect(Self.option("--no-color") != nil)
            #expect(Self.option("--secret") == nil)
            #expect(Self.node.options.map(\.spellings) == [["-h", "--help"], ["--version"]])
        }

        @Test
        func `enumerable flags offer each case`() {
            var visitor = Command.Completion.Visitor<Calculator>()
            Calculator.schema.accept(&visitor)
            let spellings = visitor.node(configuration: Calculator.configuration, name: "calculator")
                .options.flatMap(\.spellings)
            #expect(spellings.starts(with: ["--add", "--multiply", "--divide"]))
        }

        @Test
        func `each value is what was stated, and an enumerable type states its cases`() {
            #expect(Self.option("--mode")?.value == .values(["debug", "release"]))
            #expect(Self.option("--input")?.value == .files(extensions: ["swift"]))
            #expect(Self.option("--output")?.value == .directories)
            #expect(Self.option("--who")?.value == .values(["a b", "it's", "$x", "[y]"]))
            #expect(Self.option("--branch")?.value == .lines(of: "printf 'main\\ntopic\\n'"))
            #expect(Self.option("--note")?.value == Command.Completion.Value.none)
            #expect(Self.option("--verbose")?.value == nil)
            #expect(
                Self.node.subcommands[0].operands == [
                    .init(value: .values(["debug", "release"])),
                    .init(value: .files(), arity: .many),
                ]
            )
        }

        @Test
        func `a tool prints its script for the flag and for nothing else`() {
            for shell in Command.Completion.Shell.allCases {
                let script = Command.completion(Completion.Tool.self, from: ["--generate-completion-script", shell.rawValue])
                #expect(script == Command.completion(Completion.Tool.self, from: ["--generate-completion-script=\(shell.rawValue)"]))
                var serialized = ""
                Command.Completion.Script<Completion.Tool>(shell).serialize(Completion.Tool.schema, into: &serialized)
                #expect(script == serialized)
            }
            #expect(Command.completion(Completion.Tool.self, from: ["--generate-completion-script", "csh"]) == nil)
            #expect(Command.completion(Completion.Tool.self, from: ["build", "--generate-completion-script", "bash"]) == nil)
        }

        @Test
        func `repeated options, counted flags and the options of a group are offered`() {
            var visitor = Command.Completion.Visitor<Completion.Install>()
            Completion.Install.schema.accept(&visitor)
            let options = visitor.node(configuration: Completion.Install.configuration, name: "install").options
            #expect(
                options.map(\.spellings) == [
                    ["--shell"], ["--profile"], ["--tag"], ["--verbose"], ["--pager"], ["-h", "--help"],
                ]
            )
            #expect(
                options.map(\.value) == [
                    .values(["bash", "zsh", "fish"]), .values(["debug", "release"]), .values(["debug", "release"]),
                    nil, Command.Completion.Value.none, nil,
                ]
            )
        }

        @Test
        func `a shell is read from its name`() throws(Command.Error) {
            let parsed = try Command.parse(
                Completion.Install.self,
                from: ["--shell", "fish"],
                initial: Completion.Install()
            )
            #expect(parsed.shell == .fish)
        }

        @Test
        func `words are quoted for each shell`() {
            #expect(Command.Completion.Node.quoted("it's $x") == "'it'\\''s $x'")
            #expect(Command.Completion.Node.fishQuoted("it's \\ $x") == "'it\\'s \\\\ $x'")
        }
    }
}
