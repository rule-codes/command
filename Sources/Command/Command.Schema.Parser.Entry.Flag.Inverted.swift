extension Command.Schema.Parser.Entry.Flag {

    @usableFromInline
    internal struct Inverted: Sendable {

        @usableFromInline let positive: String

        @usableFromInline let negative: String

        @usableFromInline let apply: @Sendable (Bool, inout Root) -> Void
    }
}
