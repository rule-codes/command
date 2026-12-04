extension Command.Schema.Parser.Entry {

    @usableFromInline
    internal struct Positional: Sendable {

        @usableFromInline let name: String

        @usableFromInline let apply: @Sendable (String, inout Root) -> Bool
    }
}
