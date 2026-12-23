extension Command.Completion {

    // UNFROZEN: a list of kinds of value that grows.
    public enum Value: Sendable, Hashable, Equatable {

        case none

        case values([String])

        case files(extensions: [String] = [])

        case directories

        case lines(of: String)
    }
}
