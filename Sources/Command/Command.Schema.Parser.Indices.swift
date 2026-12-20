extension Command.Schema.Parser {

    @usableFromInline
    internal struct Indices {

        @usableFromInline internal let optionShort: [Character: Int]
        @usableFromInline internal let optionLong: [String: Int]
        @usableFromInline internal let manyShort: [Character: Int]
        @usableFromInline internal let manyLong: [String: Int]
        @usableFromInline internal let flagShort: [Character: Int]
        @usableFromInline internal let flagLong: [String: Int]
        @usableFromInline internal let countShort: [Character: Int]
        @usableFromInline internal let countLong: [String: Int]
        @usableFromInline internal let invertedPositive: [String: Int]
        @usableFromInline internal let invertedNegative: [String: Int]

        @usableFromInline
        internal init(of parser: Command.Schema.Parser<Root>) {
            optionShort = Self.table(parser.options) { $0.name.short?.character }
            optionLong = Self.table(parser.options) { $0.name.long?.string }
            manyShort = Self.table(parser.optionManies) { $0.name.short?.character }
            manyLong = Self.table(parser.optionManies) { $0.name.long?.string }
            flagShort = Self.table(parser.flags) { $0.name.short?.character }
            flagLong = Self.table(parser.flags) { $0.name.long?.string }
            countShort = Self.table(parser.flagCounts) { $0.name.short?.character }
            countLong = Self.table(parser.flagCounts) { $0.name.long?.string }
            invertedPositive = Self.table(parser.flagInverteds) { $0.positive }
            invertedNegative = Self.table(parser.flagInverteds) { $0.negative }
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
