extension Command.Schema.Parser.Entry {

    @usableFromInline
    internal struct Option: Sendable {

        @usableFromInline let name: Argument.Name

        @usableFromInline let apply: @Sendable (String, inout Root) -> Bool

        @usableFromInline let environment: [Argument.Environment.Variable.Name]
    }
}
