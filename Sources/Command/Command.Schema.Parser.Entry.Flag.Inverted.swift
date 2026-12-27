extension Command.Schema.Parser.Entry.Flag {

    package struct Inverted: Sendable {

        package let positive: String

        package let negative: String

        package let apply: @Sendable (Bool, inout Root) -> Void
    }
}
