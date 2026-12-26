internal import Argument

extension Command.Schema.Parser: Command.Schema.Reader {

    package func option(long name: String) -> Command.Schema.Binding? {
        if let index = table.options.firstIndex(where: { $0.name.long?.string == name }) { return .option(index) }
        if let index = table.optionManies.firstIndex(where: { $0.name.long?.string == name }) { return .optionMany(index) }
        return nil
    }

    package func option(short character: Character) -> Command.Schema.Binding? {
        if let index = table.options.firstIndex(where: { $0.name.short?.character == character }) { return .option(index) }
        if let index = table.optionManies.firstIndex(where: { $0.name.short?.character == character }) { return .optionMany(index) }
        return nil
    }

    package func flag(long name: String) -> Command.Schema.Binding? {
        if let index = table.flags.firstIndex(where: { $0.name.long?.string == name }) { return .flag(index) }
        if let index = table.flagCounts.firstIndex(where: { $0.name.long?.string == name }) { return .flagCount(index) }
        if let index = table.flagInverteds.firstIndex(where: { $0.positive == name }) { return .flagInverted(index, true) }
        if let index = table.flagInverteds.firstIndex(where: { $0.negative == name }) { return .flagInverted(index, false) }
        if let index = table.flagEnumerables.firstIndex(where: { $0.casesByLongName[name] != nil }) {
            return .flagEnumerable(index, name: name)
        }
        return nil
    }

    package func flag(short character: Character) -> Command.Schema.Binding? {
        if let index = table.flags.firstIndex(where: { $0.name.short?.character == character }) { return .flag(index) }
        if let index = table.flagCounts.firstIndex(where: { $0.name.short?.character == character }) { return .flagCount(index) }
        return nil
    }

    package func positional(at place: Int) -> Command.Schema.Binding? {
        if place < table.positionals.count { return .positional(place) }
        return table.positionalMany == nil ? nil : .positionalMany(0)
    }

    package func positional(missingFrom place: Int) -> Command.Schema.Binding? {
        table.positionals.indices.dropFirst(place).first { table.positionals[$0].minimum > 0 }.map { .positional($0) }
    }

    package func name(of binding: Command.Schema.Binding) -> String {
        switch binding {
        case .positional(let index): table.positionals[index].name
        case .positionalMany: table.positionalMany?.name ?? ""
        case .option(let index): table.options[index].name.spelling
        case .optionMany(let index): table.optionManies[index].name.spelling
        case .flag(let index): table.flags[index].name.spelling
        case .flagCount(let index): table.flagCounts[index].name.spelling
        case .flagInverted(let index, let value): "--" + (value ? table.flagInverteds[index].positive : table.flagInverteds[index].negative)
        case .flagEnumerable(_, let name): "--" + name
        }
    }

    package mutating func store(_ text: String, in binding: Command.Schema.Binding) -> Bool {
        switch binding {
        case .positional(let index):
            return table.positionals[index].apply(text, &root)

        case .positionalMany:
            return table.positionalMany?.append(text, &root) ?? false

        case .option(let index):
            guard table.options[index].apply(text, &root) else { return false }
            filledOptionIndices.insert(index)
            return true

        case .optionMany(let index):
            return table.optionManies[index].append(text, &root)

        case .flag, .flagCount, .flagInverted, .flagEnumerable:
            return false
        }
    }

    package mutating func set(_ binding: Command.Schema.Binding) {
        switch binding {
        case .flag(let index): table.flags[index].apply(&root)
        case .flagCount(let index): table.flagCounts[index].increment(&root)
        case .flagInverted(let index, let value): table.flagInverteds[index].apply(value, &root)
        case .flagEnumerable(let index, let name): table.flagEnumerables[index].casesByLongName[name]?(&root)
        case .positional, .positionalMany, .option, .optionMany: break
        }
    }

    package mutating func fill() throws(Command.Error) {
        for index in table.options.indices where !filledOptionIndices.contains(index) {
            try read(environment: table.options[index].environment, into: .option(index))
        }
    }

    package func validate() throws(Command.Error) {
        try validatePositionalManyArity()
        try validateOptionManyArities()
    }
}
