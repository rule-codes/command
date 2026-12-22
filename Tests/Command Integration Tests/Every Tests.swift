import Argument_Test_Support
import Testing

@testable import Command

@Suite
struct `Every Tests` {
    static let arguments = [
        "source", "one", "two", "-o", "built", "--tag", "x", "-t", "y", "-f", "-ll", "--no-color", "--enable-cache", "--divide",
    ]

    static let expected = Every.Leaf(
        input: "source",
        extras: ["one", "two"],
        out: "built",
        tags: ["x", "y"],
        force: true,
        loud: 2,
        color: false,
        cache: true,
        operation: .divide
    )

    @Test
    func `every kind of argument is read through two option groups`() throws(Command.Error) {
        let parsed = try Command.parse(Every.Nested.self, from: Self.arguments, initial: .init())
        #expect(parsed.middle.leaf == Self.expected)
    }

    @Test
    func `every kind of argument is read through one option group`() throws(Command.Error) {
        let parsed = try Command.parse(Every.Flat.self, from: Self.arguments, initial: .init())
        #expect(parsed.leaf == Self.expected)
    }

    @Test
    func `help through two option groups names every argument and its default`() {
        var rendered = ""
        Command.Help<Every.Nested>().serialize(Every.Nested.schema, into: &rendered, initial: .init())
        for text in [
            "<input>", "<extras>...", "(default: in.txt)", "--out", "(default: a.out)", "--tag", "--force", "--loud",
            "--color/--no-color", "(default: --color)", "--enable-cache/--disable-cache", "(default: --disable-cache)",
            "--multiply", "Divide operands.", "(default: --add)",
        ] {
            #expect(rendered.contains(text), "help lacks \(text)")
        }
    }

    @Test
    func `help of the arguments declared without a group is the same as through one`() {
        var through = Command.Help<Every.Flat>.Visitor(configuration: Every.Flat.configuration, initial: .init())
        Every.Flat.schema.accept(&through)
        var direct = Command.Help<Every.Flat>.Visitor(configuration: Every.Flat.configuration)
        direct.visit(positionalMany: .init(\.leaf.extras, name: "extras"))
        direct.visit(optionMany: .init(\.leaf.tags, name: .literal(long: "tag")))
        direct.visit(flagCount: .init(\.leaf.loud, name: .literal(long: "loud")))
        direct.visit(flagInverted: .init(\.leaf.color, base: .literal("color")))
        direct.visit(flagEnumerable: Command.Flag<Every.Flat>.Enumerable<Operation>(\.leaf.operation))
        direct.visit(
            optionGroup: .init(\.leaf, schema: Every.Leaf.schema, visibility: .hidden)
        )
        for text in ["<extras>...", "--tag", "--loud", "--no-color", "--divide"] {
            #expect(direct.render().contains(text), "help lacks \(text)")
            #expect(through.render().contains(text), "help lacks \(text)")
        }
        #expect(!direct.render().contains("--force"))
    }
}
