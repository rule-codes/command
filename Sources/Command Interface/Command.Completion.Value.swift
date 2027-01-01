#if Interface
    import Command
    import JSON

    extension Command.Completion.Value {
        init(choices shape: JSON.Shape) {
            switch shape {
            case .choice(let values):
                self = .values(values)

            case .optional(let wrapped):
                self.init(choices: wrapped)

            case .union(let shapes):
                self = shapes.lazy.map(Self.init(choices:)).first { $0 != .none } ?? .none

            case .string, .boolean, .integer, .number, .any, .array, .dictionary, .object, .named, .reference:
                self = .none
            }
        }
    }
#endif
