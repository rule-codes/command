extension Command.Option {

    // UNFROZEN: a declaration of an argument that gains settings.
    public struct Many: Sendable
    where Root: Sendable, V: Sendable & Equatable {

        public let keyPath: any WritableKeyPath<Root, [V]> & Sendable

        public let declaration: Argument.Option<V>

        public let completion: Command.Completion.Value?

        @usableFromInline
        internal let parse: @Sendable (String) -> V?

        @inlinable
        public init(
            _ keyPath: any WritableKeyPath<Root, [V]> & Sendable,
            name: Argument.Name,
            placeholder: String? = nil,
            arity: Argument.Arity = .atLeast(0),
            visibility: Argument.Visibility = .visible,
            help: Argument.Help = .init(),
            completion: Command.Completion.Value? = nil
        ) where V: Argument.Codable {
            self.keyPath = keyPath
            self.completion = completion
            let resolvedValueName = placeholder ?? name.long?.string ?? "value"
            self.declaration = Argument.Option<V>(
                name: name,
                placeholder: resolvedValueName,
                arity: arity,
                visibility: visibility,
                help: help
            )
            self.parse = { V(argument: $0) }
        }

        @inlinable
        public init(
            _ keyPath: any WritableKeyPath<Root, [V]> & Sendable,
            name: Argument.Name,
            placeholder: String? = nil,
            arity: Argument.Arity = .atLeast(0),
            visibility: Argument.Visibility = .visible,
            help: Argument.Help = .init(),
            completion: Command.Completion.Value? = nil,
            transform: @escaping @Sendable (String) throws(Command.Error) -> V
        ) {
            self.keyPath = keyPath
            self.completion = completion
            let resolvedValueName = placeholder ?? name.long?.string ?? "value"
            self.declaration = Argument.Option<V>(
                name: name,
                placeholder: resolvedValueName,
                arity: arity,
                visibility: visibility,
                help: help
            )
            self.parse = { input in
                do throws(Command.Error) {
                    return try transform(input)
                } catch {
                    return nil
                }
            }
        }
    }
}
