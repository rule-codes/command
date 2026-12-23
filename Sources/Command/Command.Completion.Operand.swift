extension Command.Completion {

    // UNFROZEN: a record of a positional argument that gains fields.
    public struct Operand: Sendable, Hashable, Equatable {

        public let value: Command.Completion.Value

        public let arity: Command.Completion.Operand.Arity

        public init(
            value: Command.Completion.Value = .none,
            arity: Command.Completion.Operand.Arity = .one
        ) {
            self.value = value
            self.arity = arity
        }
    }
}
