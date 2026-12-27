extension Command.Help {

    @usableFromInline
    internal enum Row: Sendable {
        case positional(
            name: String,
            placeholder: String,
            help: Argument.Help,
            visibility: Argument.Visibility
        )

        case positionalMany(
            name: String,
            placeholder: String,
            help: Argument.Help,
            visibility: Argument.Visibility
        )
        case option(
            name: Argument.Name,
            placeholder: String,
            help: Argument.Help,
            visibility: Argument.Visibility
        )

        case optionMany(
            name: Argument.Name,
            placeholder: String,
            help: Argument.Help,
            visibility: Argument.Visibility
        )
        case flag(name: Argument.Name, help: Argument.Help, visibility: Argument.Visibility)

        case flagCount(name: Argument.Name, help: Argument.Help, visibility: Argument.Visibility)

        case flagInverted(
            positive: String,
            negative: String,
            help: Argument.Help,
            visibility: Argument.Visibility
        )

        case flagEnumerable(
            cases: [Case],
            help: Argument.Help,
            visibility: Argument.Visibility
        )
        case subcommand(name: String, help: Argument.Help, visibility: Argument.Visibility)
    }
}

extension Command.Help.Row {

    var isVisible: Bool {
        switch self {
        case .positional(_, _, _, let visibility),
            .positionalMany(_, _, _, let visibility),
            .option(_, _, _, let visibility),
            .optionMany(_, _, _, let visibility),
            .flag(_, _, let visibility),
            .flagCount(_, _, let visibility),
            .flagInverted(_, _, _, let visibility),
            .flagEnumerable(_, _, let visibility),
            .subcommand(_, _, let visibility):
            visibility == .visible
        }
    }
}
