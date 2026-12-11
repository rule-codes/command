extension Command.Flag.Inverted {

    // UNFROZEN: a list of spellings of an inverted flag that may grow.
    public enum Inversion: Sendable, Hashable, Equatable {

        case prefixedNo

        case prefixedEnableDisable
    }
}
