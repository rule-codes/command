extension Command.Flag.Inverted {

    @frozen public enum Inversion: Sendable, Hashable, Equatable {

        case prefixedNo

        case prefixedEnableDisable
    }
}
