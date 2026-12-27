extension Command.Schema.Parser {

    // UNFROZEN: a list of kinds of argument that grows. The number of an option is its place in the table.
    package enum Slot: Sendable {

        case positional(Entry.Positional)

        case positionalMany(Entry.Positional.Many)

        case option(Entry.Option, Int)

        case optionMany(Entry.Option.Many)
    }
}
