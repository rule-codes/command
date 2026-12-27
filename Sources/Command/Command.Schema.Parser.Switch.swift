extension Command.Schema.Parser {

    // UNFROZEN: a list of kinds of flag that grows.
    package enum Switch: Sendable {

        case flag(Entry.Flag)

        case count(Entry.Flag.Count)

        case inverted(Entry.Flag.Inverted, Bool)

        case enumerable(@Sendable (inout Root) -> Void)
    }
}
