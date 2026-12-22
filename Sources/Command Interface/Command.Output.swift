#if Interface
    public import Command
    public import JSON

    extension Command {
        // UNFROZEN: a list of ways to write a result that grows.
        public enum Output: Sendable {
            case json
            case lines
            case text(@Sendable (JSON) -> String)
        }
    }

    extension Command.Output {
        public func string(for value: JSON) -> String {
            switch self {
            case .json: value.serialize()
            case .lines: (value.array ?? [value]).map { String(Optional($0)) ?? $0.serialize() }.joined(separator: "\n")
            case .text(let render): render(value)
            }
        }
    }
#endif
