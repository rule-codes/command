import Testing

@testable import Command

@Suite
struct `Command.Completion.Node Tests` {
    static let node = Command.Completion.Node(
        name: "a-b 2é",
        options: [
            .init(spellings: ["--none"], value: Command.Completion.Value.none),
            .init(spellings: ["--dir"], abstract: "Where\nit's \\ put", value: .directories),
        ],
        operands: [.init(), .init(value: .values(["x"])), .init(arity: .many)]
    )

    @Test
    func `the name of the function holds only letters, numbers and lines below`() {
        #expect(Self.node.identifier == "a_b_2_")
    }

    @Test
    func `a value nothing is known of has no action, and what follows it keeps its place`() {
        for shell in [Command.Completion.Shell.bash, .zsh] {
            let script = Self.node.script(for: shell)
            #expect(script.contains("'0:--none'|'0:--dir') taking=$word ;;"))
            #expect(!script.contains("'0:--none') " + "_"))
            #expect(!script.contains("        0:0) "))
            #expect(script.contains("        0:1) "))
            #expect(!script.contains("        0:*) "))
        }
        let fish = Self.node.script(for: .fish)
        #expect(fish.contains("-l 'none' -x\n"))
        #expect(fish.contains("_operand 0 -eq 1' -x -a"))
        #expect(!fish.contains("-eq 0'"))
        #expect(!fish.contains("-ge 2'"))
    }

    @Test
    func `an abstract stands on one line with its quotes and colons kept`() {
        #expect(Self.node.script(for: .zsh).contains(#"'--dir:Where it'\''s \ put'"#))
        #expect(Self.node.script(for: .fish).contains(#"-d 'Where it\'s \\ put'"#))
        #expect(Command.Completion.Node.escaped("a:b\\", characters: [":", "\\"]) == "a\\:b\\\\")
    }

    @Test
    func `a list that states no value offers the cases of its type`() {
        var visitor = Command.Completion.Visitor<[Completion.Mode]>()
        visitor.visit(positionalMany: .init(\.self, name: "modes"))
        #expect(visitor.operands == [.init(value: .values(["debug", "release"]), arity: .many)])
    }

    @Test
    func `an extension is matched as it is written`() {
        let node = Command.Completion.Node(name: "a", operands: [.init(value: .files(extensions: ["c*", "h(1)", "x"]))])
        #expect(node.script(for: .zsh).contains(#"_files -g '*.(c\*|h\(1\)|x)' ;;"#))
    }
}
