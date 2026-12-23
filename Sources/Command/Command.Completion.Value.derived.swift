internal import Argument

extension Command.Completion.Value {

    static func derived<V>(from type: V.Type) -> Self {
        if let wrapping = type as? any Command.Completion.Wrapping.Type {
            return wrapping.completion
        }
        if let cases = type as? any (CaseIterable & Argument.Serializable).Type {
            return listing(cases)
        }
        return .none
    }

    private static func listing<E: CaseIterable & Argument.Serializable>(_ type: E.Type) -> Self {
        .values(type.allCases.map(\.argument))
    }
}
