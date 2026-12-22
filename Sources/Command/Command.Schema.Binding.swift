extension Command.Schema {

    // UNFROZEN: a list of kinds of argument that grows. An index counts in the reader that gave the binding.
    package enum Binding: Sendable {

        case positional(Int)

        case positionalMany(Int)

        case option(Int)

        case optionMany(Int)

        case flag(Int)

        case flagCount(Int)

        case flagInverted(Int, Bool)

        case flagEnumerable(Int, name: String)
    }
}
