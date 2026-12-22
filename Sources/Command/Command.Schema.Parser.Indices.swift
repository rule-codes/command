extension Command.Schema.Parser {

    @usableFromInline
    internal struct Indices {

        @usableFromInline internal let flagShort: [Character: Int]
        @usableFromInline internal let countShort: [Character: Int]

        @usableFromInline
        internal init(of parser: Command.Schema.Parser<Root>) {
            flagShort = Self.table(parser.flags) { $0.name.short?.character }
            countShort = Self.table(parser.flagCounts) { $0.name.short?.character }
        }
    }
}

extension Command.Schema.Parser.Indices {

    @usableFromInline
    internal static func table<Entry, Key: Hashable>(
        _ entries: [Entry],
        key: (Entry) -> Key?
    ) -> [Key: Int] {
        var table: [Key: Int] = [:]
        table.reserveCapacity(entries.count)
        for (index, entry) in entries.enumerated() {
            if let key = key(entry), table[key] == nil { table[key] = index }
        }
        return table
    }
}
