extension Command.Help {
    // UNFROZEN: help renderer state that gains fields.
    public struct Visitor: Command.Schema.Visitor {
        @usableFromInline
        internal let configuration: Command.Configuration

        @usableFromInline
        internal let initial: Root?

        @usableFromInline
        internal let layout: Command.Layout

        @usableFromInline
        internal var rows: [Command.Help<Root>.Row] = []

        @inlinable
        public init(configuration: Command.Configuration, layout: Command.Layout = .init()) {
            self.configuration = configuration
            self.initial = nil
            self.layout = layout
        }

        @inlinable
        public init(
            configuration: Command.Configuration,
            initial: Root,
            layout: Command.Layout = .init()
        ) {
            self.configuration = configuration
            self.initial = initial
            self.layout = layout
        }
    }
}

extension Command.Help.Visitor {
    public typealias Root = Subject

    public typealias Failure = Never

    public mutating func visit<V: Sendable & Equatable>(
        positional: Command.Positional<Root, V>
    ) throws(Never) {
        let help = Command.Help<Root>.Default.inject(
            positional.declaration.help,
            initial: initial,
            keyPath: positional.keyPath
        )
        rows.append(
            .positional(
                name: positional.declaration.name,
                placeholder: positional.declaration.placeholder,
                help: help,
                visibility: positional.declaration.visibility
            )
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        positionalMany: Command.Positional<Root, V>.Many
    ) throws(Never) {
        let help = Command.Help<Root>.Default.inject(
            positionalMany.declaration.help,
            initial: initial,
            keyPath: positionalMany.keyPath
        )
        rows.append(
            .positionalMany(
                name: positionalMany.declaration.name,
                placeholder: positionalMany.declaration.placeholder,
                help: help,
                visibility: positionalMany.declaration.visibility
            )
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        option: Command.Option<Root, V>
    ) throws(Never) {
        let help = Command.Help<Root>.Default.inject(
            option.declaration.help,
            initial: initial,
            keyPath: option.keyPath
        )
        rows.append(
            .option(
                name: option.declaration.name,
                placeholder: option.declaration.placeholder,
                help: help,
                visibility: option.declaration.visibility
            )
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        optionMany: Command.Option<Root, V>.Many
    ) throws(Never) {
        let help = Command.Help<Root>.Default.inject(
            optionMany.declaration.help,
            initial: initial,
            keyPath: optionMany.keyPath
        )
        rows.append(
            .optionMany(
                name: optionMany.declaration.name,
                placeholder: optionMany.declaration.placeholder,
                help: help,
                visibility: optionMany.declaration.visibility
            )
        )
    }

    public mutating func visit(flag: Command.Flag<Root>) throws(Never) {
        rows.append(
            .flag(
                name: flag.declaration.name,
                help: flag.declaration.help,
                visibility: flag.declaration.visibility
            )
        )
    }

    public mutating func visit(
        flagCount: Command.Flag<Root>.Count
    ) throws(Never) {
        let help = Command.Help<Root>.Default.inject(
            flagCount.declaration.help,
            initial: initial,
            keyPath: flagCount.keyPath
        )
        rows.append(
            .flagCount(
                name: flagCount.declaration.name,
                help: help,
                visibility: flagCount.declaration.visibility
            )
        )
    }

    public mutating func visit(
        flagInverted: Command.Flag<Root>.Inverted
    ) throws(Never) {
        var help = flagInverted.help
        if help.defaults == nil, let initial {
            let value = initial[keyPath: flagInverted.keyPath]
            let renderedName = value ? flagInverted.positive : flagInverted.negative
            help = Argument.Help(
                abstract: help.abstract,
                discussion: help.discussion,
                placeholder: help.placeholder,
                defaults: "--" + renderedName
            )
        }
        rows.append(
            .flagInverted(
                positive: flagInverted.positive,
                negative: flagInverted.negative,
                help: help,
                visibility: flagInverted.visibility
            )
        )
    }

    public mutating func visit<E: Argument.Flag.Enumerable>(
        flagEnumerable: Command.Flag<Root>.Enumerable<E>
    ) throws(Never) {
        var help = flagEnumerable.help
        if help.defaults == nil, let initial {
            let value = initial[keyPath: flagEnumerable.keyPath]
            let renderedName = E.name(for: value).string
            help = Argument.Help(
                abstract: help.abstract,
                discussion: help.discussion,
                placeholder: help.placeholder,
                defaults: "--" + renderedName
            )
        }
        let cases: [Command.Help<Root>.Case] = E.allCases.map { value in
            Command.Help<Root>.Case(
                name: E.name(for: value).string,
                help: E.help(for: value)
            )
        }
        rows.append(
            .flagEnumerable(
                cases: cases,
                help: help,
                visibility: flagEnumerable.visibility
            )
        )
    }

    public mutating func visit(
        subcommandGroup group: Command.Subcommand.Group<Root>
    ) throws(Never) {
        for binding in group.bindings {
            rows.append(
                .subcommand(
                    name: binding.name,
                    help: binding.help,
                    visibility: binding.visibility
                )
            )
        }
    }

    public mutating func visit<G: Sendable & Equatable>(
        optionGroup: Command.Group<Root, G>
    ) throws(Never) {
        if optionGroup.visibility == .hidden {
            return
        }

        let innerInitial: G? = initial.map { $0[keyPath: optionGroup.keyPath] }
        var fragment = Command.Help<Root>.Collector<G>(initial: innerInitial)
        optionGroup.schema.accept(&fragment)
        rows.append(contentsOf: fragment.rows)
    }

    public func render() -> String {
        var output = ""
        renderUsage(into: &output)

        if !configuration.abstract.isEmpty {
            output += "\n"
            layout.paragraph(configuration.abstract, after: "OVERVIEW: ", into: &output)
        }

        if !configuration.aliases.isEmpty {
            output += "\n"
            layout.paragraph(
                configuration.aliases.joined(separator: ", "),
                after: "ALIASES: ",
                into: &output
            )
        }

        if !configuration.discussion.isEmpty {
            output += "\nDISCUSSION:\n"
            layout.paragraph(configuration.discussion, indent: "  ", into: &output)
        }

        let visibleRows = rows.filter { row in
            switch row {
            case .positional(_, _, _, let visibility),
                .positionalMany(_, _, _, let visibility),
                .option(_, _, _, let visibility),
                .optionMany(_, _, _, let visibility),
                .flag(_, _, let visibility),
                .flagCount(_, _, let visibility),
                .flagInverted(_, _, _, let visibility),
                .flagEnumerable(_, _, let visibility),
                .subcommand(_, _, let visibility):
                return visibility == .visible
            }
        }

        var arguments: [(left: String, right: String)] = []
        var options: [(left: String, right: String)] = []
        var subcommands: [(left: String, right: String)] = []
        for row in visibleRows {
            switch row {
            case .positional(_, let placeholder, let help, _):
                arguments.append(("<\(placeholder)>", described(help)))

            case .positionalMany(_, let placeholder, let help, _):
                arguments.append(("<\(placeholder)>...", described(help)))

            case .option(let name, let placeholder, let help, _):
                options.append((formatOptionName(name) + " <\(placeholder)>", described(help)))

            case .optionMany(let name, let placeholder, let help, _):
                options.append((formatOptionName(name) + " <\(placeholder)>...", described(help)))

            case .flag(let name, let help, _):
                options.append((formatOptionName(name), described(help)))

            case .flagCount(let name, let help, _):
                options.append((formatOptionName(name) + "...", described(help)))

            case .flagInverted(let positive, let negative, let help, _):
                options.append(("--\(positive)/--\(negative)", described(help)))

            case .flagEnumerable(let cases, let groupHelp, _):
                if !groupHelp.abstract.isEmpty || groupHelp.defaults != nil {
                    options.append(("", described(groupHelp)))
                }
                for caseEntry in cases {
                    options.append(("--" + caseEntry.name, caseEntry.help.abstract))
                }

            case .subcommand(let name, let help, _):
                subcommands.append((name, help.abstract))
            }
        }
        options.append(("-h, --help", "Show help information."))

        if !arguments.isEmpty {
            output += "\nARGUMENTS:\n"
            layout.table(arguments, column: Command.Layout.column, into: &output)
        }
        output += "\nOPTIONS:\n"
        layout.table(options, column: Command.Layout.column, into: &output)
        if !subcommands.isEmpty {
            output += "\nSUBCOMMANDS:\n"
            layout.table(subcommands, column: Command.Layout.column, into: &output)
            output += "\n"
            layout.paragraph(
                "See '\(configuration.name) help <subcommand>' for detailed help.",
                indent: "  ",
                into: &output
            )
        }
        return output
    }

    private func described(_ help: Argument.Help) -> String {
        guard let defaults = help.defaults, !defaults.isEmpty else { return help.abstract }
        return help.abstract + " (default: \(defaults))"
    }

    private func renderUsage(into output: inout String) {
        var parts: [String] = []
        for row in rows {
            switch row {
            case .positional, .positionalMany, .subcommand:
                continue

            case .option(let name, let placeholder, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(formatOptionName(name)) <\(placeholder)>]")

            case .optionMany(let name, let placeholder, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(formatOptionName(name)) <\(placeholder)>]...")

            case .flag(let name, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(formatOptionName(name))]")

            case .flagCount(let name, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(formatOptionName(name))...]")

            case .flagInverted(let positive, let negative, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[--\(positive)|--\(negative)]")

            case .flagEnumerable(let cases, _, let visibility):
                guard visibility == .visible, !cases.isEmpty else { continue }
                let caseList = cases.map { "--" + $0.name }.joined(separator: "|")
                parts.append("[\(caseList)]")
            }
        }

        let hasSubcommands = rows.contains { row in
            if case .subcommand = row { return true }
            return false
        }
        if hasSubcommands {
            parts.append("<subcommand>")
        }
        for row in rows {
            switch row {
            case .positional(_, let placeholder, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("<\(placeholder)>")

            case .positionalMany(_, let placeholder, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("<\(placeholder)>...")

            default:
                continue
            }
        }
        layout.usage(configuration.name, parts, into: &output)
    }

    private func formatOptionName(_ name: Argument.Name) -> String {
        switch name {
        case .short(let short):
            return "-\(short.character)"

        case .long(let long):
            return "--\(long.string)"

        case .both(let short, let long):
            return "-\(short.character), --\(long.string)"
        }
    }
}
