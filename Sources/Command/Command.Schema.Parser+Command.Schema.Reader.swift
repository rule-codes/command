internal import Argument

extension Command.Schema.Parser: Command.Schema.Reader {

    package func option(long name: String) -> Slot? {
        if let index = table.options.firstIndex(where: { $0.name.long?.string == name }) { return .option(table.options[index], index) }
        return table.optionManies.first { $0.name.long?.string == name }.map { .optionMany($0) }
    }

    package func option(short character: Character) -> Slot? {
        if let index = table.options.firstIndex(where: { $0.name.short?.character == character }) {
            return .option(table.options[index], index)
        }
        return table.optionManies.first { $0.name.short?.character == character }.map { .optionMany($0) }
    }

    package func flag(long name: String) -> Switch? {
        if let flag = table.flags.first(where: { $0.name.long?.string == name }) { return .flag(flag) }
        if let count = table.flagCounts.first(where: { $0.name.long?.string == name }) { return .count(count) }
        if let inverted = table.flagInverteds.first(where: { $0.positive == name }) { return .inverted(inverted, true) }
        if let inverted = table.flagInverteds.first(where: { $0.negative == name }) { return .inverted(inverted, false) }
        return table.flagEnumerables.lazy.compactMap { $0.casesByLongName[name] }.first.map { .enumerable($0) }
    }

    package func flag(short character: Character) -> Switch? {
        if let flag = table.flags.first(where: { $0.name.short?.character == character }) { return .flag(flag) }
        return table.flagCounts.first { $0.name.short?.character == character }.map { .count($0) }
    }

    package func positional(at place: Int) -> Slot? {
        if place >= 0, place < table.positionals.count { return .positional(table.positionals[place]) }
        return table.positionalMany.map { .positionalMany($0) }
    }

    package func positional(missingFrom place: Int) -> Slot? {
        for index in table.positionals.indices where index >= place && table.positionals[index].minimum > 0 {
            return .positional(table.positionals[index])
        }
        return nil
    }

    package func name(of slot: Slot) -> String {
        switch slot {
        case .positional(let entry): entry.name
        case .positionalMany(let entry): entry.name
        case .option(let entry, _): entry.name.spelling
        case .optionMany(let entry): entry.name.spelling
        }
    }

    package mutating func store(_ text: String, in slot: Slot) -> Bool {
        switch slot {
        case .positional(let entry):
            return entry.apply(text, &root)

        case .positionalMany(let entry):
            return entry.append(text, &root)

        case .option(let entry, let index):
            guard entry.apply(text, &root) else { return false }
            filledOptionIndices.insert(index)
            return true

        case .optionMany(let entry):
            return entry.append(text, &root)
        }
    }

    package mutating func set(_ flag: Switch) throws(Command.Error) {
        switch flag {
        case .flag(let entry): entry.apply(&root)
        case .inverted(let entry, let value): entry.apply(value, &root)
        case .enumerable(let apply): apply(&root)

        case .count(let entry):
            guard entry.increment(&root) else {
                throw .validationFailed(reason: "Flag '\(entry.name.spelling)' is given more often than its count can hold.")
            }
        }
    }

    package mutating func fill() throws(Command.Error) {
        for index in table.options.indices where !filledOptionIndices.contains(index) {
            try read(environment: table.options[index].environment, into: .option(table.options[index], index))
        }
    }

    package func validate() throws(Command.Error) {
        try validatePositionalManyArity()
        try validateOptionManyArities()
    }
}
