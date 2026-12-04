extension Command.Schema.Parser.Entry.Flag {

    @usableFromInline
    internal struct Count: Sendable {

        @usableFromInline let name: Argument.Name

        @usableFromInline let increment: @Sendable (inout Root) -> Void
    }
}
