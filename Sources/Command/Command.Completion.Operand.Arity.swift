extension Command.Completion.Operand {

    @frozen public enum Arity: Sendable, Hashable, Equatable {

        case one

        case many
    }
}
