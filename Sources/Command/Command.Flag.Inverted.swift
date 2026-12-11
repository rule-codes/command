extension Command.Flag {

    // UNFROZEN: a declaration of an argument that gains settings.
    public struct Inverted: Sendable where Root: Sendable {

        public let keyPath: any WritableKeyPath<Root, Bool> & Sendable

        public let base: Argument.Name.Long

        public let inversion: Inversion

        public let visibility: Argument.Visibility

        public let help: Argument.Help

        @inlinable
        public init(
            _ keyPath: any WritableKeyPath<Root, Bool> & Sendable,
            base: Argument.Name.Long,
            inversion: Inversion = .prefixedNo,
            visibility: Argument.Visibility = .visible,
            help: Argument.Help = .init()
        ) {
            self.keyPath = keyPath
            self.base = base
            self.inversion = inversion
            self.visibility = visibility
            self.help = help
        }
    }
}

extension Command.Flag.Inverted {

    @inlinable
    public var positive: String {
        switch inversion {
        case .prefixedNo:
            return base.string

        case .prefixedEnableDisable:
            return "enable-" + base.string
        }
    }

    @inlinable
    public var negative: String {
        switch inversion {
        case .prefixedNo:
            return "no-" + base.string

        case .prefixedEnableDisable:
            return "disable-" + base.string
        }
    }
}

extension Command.Flag.Inverted {

    @available(*, deprecated, renamed: "positive")
    @inlinable
    public var trueName: String { positive }

    @available(*, deprecated, renamed: "negative")
    @inlinable
    public var falseName: String { negative }
}
