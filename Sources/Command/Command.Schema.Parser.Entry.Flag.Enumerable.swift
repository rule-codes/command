extension Command.Schema.Parser.Entry.Flag {

    package struct Enumerable: Sendable {

        package let casesByLongName: [String: @Sendable (inout Root) -> Void]
    }
}
