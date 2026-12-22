internal import Argument

extension Command.Schema.Parser: Command.Schema.Reader {

    package func option(long name: String) -> Command.Schema.Binding? {
        if let index = options.firstIndex(where: { $0.name.long?.string == name }) { return .option(index) }
        if let index = optionManies.firstIndex(where: { $0.name.long?.string == name }) { return .optionMany(index) }
        return nil
    }

    package func option(short character: Character) -> Command.Schema.Binding? {
        if let index = options.firstIndex(where: { $0.name.short?.character == character }) { return .option(index) }
        if let index = optionManies.firstIndex(where: { $0.name.short?.character == character }) { return .optionMany(index) }
        return nil
    }

    package func flag(long name: String) -> Command.Schema.Binding? {
        if let index = flags.firstIndex(where: { $0.name.long?.string == name }) { return .flag(index) }
        if let index = flagCounts.firstIndex(where: { $0.name.long?.string == name }) { return .flagCount(index) }
        if let index = flagInverteds.firstIndex(where: { $0.positive == name }) { return .flagInverted(index, true) }
        if let index = flagInverteds.firstIndex(where: { $0.negative == name }) { return .flagInverted(index, false) }
        if let index = flagEnumerables.firstIndex(where: { $0.casesByLongName[name] != nil }) {
            return .flagEnumerable(index, name: name)
        }
        return nil
    }

    package func flag(short character: Character) -> Command.Schema.Binding? {
        if let index = flags.firstIndex(where: { $0.name.short?.character == character }) { return .flag(index) }
        if let index = flagCounts.firstIndex(where: { $0.name.short?.character == character }) { return .flagCount(index) }
        return nil
    }

    package func positional(at place: Int) -> Command.Schema.Binding? {
        if place < positionals.count { return .positional(place) }
        return positionalMany == nil ? nil : .positionalMany(0)
    }

    package func positional(missingFrom place: Int) -> Command.Schema.Binding? {
        positionals.indices.dropFirst(place).first { positionals[$0].minimum > 0 }.map { .positional($0) }
    }

    package func name(of binding: Command.Schema.Binding) -> String {
        switch binding {
        case .positional(let index): positionals[index].name
        case .positionalMany: positionalMany?.name ?? ""
        case .option(let index): Self.publicName(for: options[index].name)
        case .optionMany(let index): Self.publicName(for: optionManies[index].name)
        case .flag(let index): Self.publicName(for: flags[index].name)
        case .flagCount(let index): Self.publicName(for: flagCounts[index].name)
        case .flagInverted(let index, let value): "--" + (value ? flagInverteds[index].positive : flagInverteds[index].negative)
        case .flagEnumerable(_, let name): "--" + name
        }
    }

    package mutating func store(_ text: String, in binding: Command.Schema.Binding) -> Bool {
        switch binding {
        case .positional(let index):
            return positionals[index].apply(text, &root)

        case .positionalMany:
            return positionalMany?.append(text, &root) ?? false

        case .option(let index):
            guard options[index].apply(text, &root) else { return false }
            filledOptionIndices.insert(index)
            return true

        case .optionMany(let index):
            return optionManies[index].append(text, &root)

        case .flag, .flagCount, .flagInverted, .flagEnumerable:
            return false
        }
    }

    package mutating func set(_ binding: Command.Schema.Binding) {
        switch binding {
        case .flag(let index): flags[index].apply(&root)
        case .flagCount(let index): flagCounts[index].increment(&root)
        case .flagInverted(let index, let value): flagInverteds[index].apply(value, &root)
        case .flagEnumerable(let index, let name): flagEnumerables[index].casesByLongName[name]?(&root)
        case .positional, .positionalMany, .option, .optionMany: break
        }
    }

    package mutating func fill() throws(Command.Error) {
        for index in options.indices where !filledOptionIndices.contains(index) {
            try read(environment: options[index].environment, into: .option(index))
        }
    }

    package func validate() throws(Command.Error) {
        try validatePositionalManyArity()
        try validateOptionManyArities()
    }
}
