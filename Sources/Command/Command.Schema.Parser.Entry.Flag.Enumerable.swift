extension Command.Schema.Parser.Entry.Flag {

    @usableFromInline
    internal struct Enumerable: Sendable {

        @usableFromInline let casesByLongName: [String: @Sendable (inout Root) -> Void]
    }
}
