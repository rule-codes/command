extension Command.Schema.Parser.Entry {

    @usableFromInline
    internal struct Flag: Sendable {

        @usableFromInline let name: Argument.Name

        @usableFromInline let apply: @Sendable (inout Root) -> Void
    }
}
