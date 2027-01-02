import Argument_Test_Support
import Command

extension Command.Laws {
    struct Visits<Root: Sendable> {
        var isRefusing = false
        var taken: [String] = []
    }
}

extension Command.Laws.Visits {
    private mutating func take(_ declaration: String) throws(Command.Laws.Refusal) {
        guard !isRefusing else { throw Command.Laws.Refusal() }
        taken.append(declaration)
    }
}

extension Command.Laws.Visits: Command.Schema.Visitor {
    typealias Failure = Command.Laws.Refusal

    mutating func visit<Value: Sendable & Equatable>(positional: Command.Positional<Root, Value>) throws(Failure) {
        try take("positional \(positional.declaration.name)")
    }

    mutating func visit<Value: Sendable & Equatable>(positionalMany: Command.Positional<Root, Value>.Many) throws(Failure) {
        try take("positionals \(positionalMany.declaration.name)")
    }

    mutating func visit<Value: Sendable & Equatable>(option: Command.Option<Root, Value>) throws(Failure) {
        try take("option \(option.declaration.name)")
    }

    mutating func visit<Value: Sendable & Equatable>(optionMany: Command.Option<Root, Value>.Many) throws(Failure) {
        try take("options \(optionMany.declaration.name)")
    }

    mutating func visit(flag: Command.Flag<Root>) throws(Failure) {
        try take("flag \(flag.declaration.name)")
    }

    mutating func visit(flagCount: Command.Flag<Root>.Count) throws(Failure) {
        try take("count \(flagCount.declaration.name)")
    }

    mutating func visit(flagInverted: Command.Flag<Root>.Inverted) throws(Failure) {
        try take("inverted \(flagInverted.positive) \(flagInverted.negative)")
    }

    mutating func visit<Value: Argument.Flag.Enumerable>(flagEnumerable _: Command.Flag<Root>.Enumerable<Value>) throws(Failure) {
        try take("enumerable \(Value.allCases.map { Value.name(for: $0).string })")
    }

    mutating func visit(subcommandGroup: Command.Subcommand.Group<Root>) throws(Failure) {
        try take("subcommands \(subcommandGroup.bindings.map(\.name))")
    }

    mutating func visit<Value: Sendable & Equatable>(optionGroup: Command.Group<Root, Value>) throws(Failure) {
        var inner = Command.Laws.Visits<Value>(isRefusing: isRefusing)
        try optionGroup.schema.accept(&inner)
        try take("group \(inner.taken)")
    }
}
