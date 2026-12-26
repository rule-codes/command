extension Command.Help {
    // UNFROZEN: help renderer state that gains fields.
    public struct Visitor: Command.Schema.Visitor {
        @usableFromInline
        internal let configuration: Command.Configuration

        @usableFromInline
        internal let layout: Command.Layout

        @usableFromInline
        internal var collector: Command.Help<Root>.Collector<Root>

        @inlinable
        public init(configuration: Command.Configuration, layout: Command.Layout = .init()) {
            self.configuration = configuration
            self.layout = layout
            self.collector = .init()
        }

        @inlinable
        public init(
            configuration: Command.Configuration,
            initial: Root,
            layout: Command.Layout = .init()
        ) {
            self.configuration = configuration
            self.layout = layout
            self.collector = .init(initial: initial)
        }
    }
}

extension Command.Help.Visitor {
    public typealias Root = Subject

    public typealias Failure = Never

    public mutating func visit<V: Sendable & Equatable>(
        positional: Command.Positional<Root, V>
    ) throws(Never) {
        collector.visit(positional: positional)
    }

    public mutating func visit<V: Sendable & Equatable>(
        positionalMany: Command.Positional<Root, V>.Many
    ) throws(Never) {
        collector.visit(positionalMany: positionalMany)
    }

    public mutating func visit<V: Sendable & Equatable>(
        option: Command.Option<Root, V>
    ) throws(Never) {
        collector.visit(option: option)
    }

    public mutating func visit<V: Sendable & Equatable>(
        optionMany: Command.Option<Root, V>.Many
    ) throws(Never) {
        collector.visit(optionMany: optionMany)
    }

    public mutating func visit(
        flag: Command.Flag<Root>
    ) throws(Never) {
        collector.visit(flag: flag)
    }

    public mutating func visit(
        flagCount: Command.Flag<Root>.Count
    ) throws(Never) {
        collector.visit(flagCount: flagCount)
    }

    public mutating func visit(
        flagInverted: Command.Flag<Root>.Inverted
    ) throws(Never) {
        collector.visit(flagInverted: flagInverted)
    }

    public mutating func visit<E: Argument.Flag.Enumerable>(
        flagEnumerable: Command.Flag<Root>.Enumerable<E>
    ) throws(Never) {
        collector.visit(flagEnumerable: flagEnumerable)
    }

    public mutating func visit(
        subcommandGroup group: Command.Subcommand.Group<Root>
    ) throws(Never) {
        for binding in group.bindings {
            collector.rows.append(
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
        collector.visit(optionGroup: optionGroup)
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

        let visibleRows = collector.rows.filter { row in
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
                options.append((name.spelling + " <\(placeholder)>", described(help)))

            case .optionMany(let name, let placeholder, let help, _):
                options.append((name.spelling + " <\(placeholder)>...", described(help)))

            case .flag(let name, let help, _):
                options.append((name.spelling, described(help)))

            case .flagCount(let name, let help, _):
                options.append((name.spelling + "...", described(help)))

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
        for row in collector.rows {
            switch row {
            case .positional, .positionalMany, .subcommand:
                continue

            case .option(let name, let placeholder, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(name.spelling) <\(placeholder)>]")

            case .optionMany(let name, let placeholder, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(name.spelling) <\(placeholder)>]...")

            case .flag(let name, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(name.spelling)]")

            case .flagCount(let name, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[\(name.spelling)...]")

            case .flagInverted(let positive, let negative, _, let visibility):
                guard visibility == .visible else { continue }
                parts.append("[--\(positive)|--\(negative)]")

            case .flagEnumerable(let cases, _, let visibility):
                guard visibility == .visible, !cases.isEmpty else { continue }
                let caseList = cases.map { "--" + $0.name }.joined(separator: "|")
                parts.append("[\(caseList)]")
            }
        }

        let hasSubcommands = collector.rows.contains { row in
            if case .subcommand = row { return true }
            return false
        }
        if hasSubcommands {
            parts.append("<subcommand>")
        }
        for row in collector.rows {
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
}
