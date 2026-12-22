extension Command {

    // UNFROZEN: a declaration of an argument that gains settings.
    public struct Option<Root, V>: Sendable
    where Root: Sendable, V: Sendable & Equatable {

        public let keyPath: any WritableKeyPath<Root, V> & Sendable

        public let declaration: Argument.Option<V>

        @usableFromInline
        internal let parse: @Sendable (String) -> V?

        @inlinable
        public init(
            _ keyPath: any WritableKeyPath<Root, V> & Sendable,
            name: Argument.Name,
            placeholder: String? = nil,
            arity: Argument.Arity = .exactly(1),
            visibility: Argument.Visibility = .visible,
            help: Argument.Help = .init(),
            environment: Argument.Environment.Variable.Name...
        ) where V: Argument.Codable {
            self.keyPath = keyPath
            let resolvedValueName = placeholder ?? name.long?.string ?? "value"
            self.declaration = Argument.Option<V>(
                name: name,
                placeholder: resolvedValueName,
                arity: arity,
                visibility: visibility,
                help: help,
                environment: environment
            )
            self.parse = { V(argument: $0) }
        }

        @inlinable
        public init(
            _ keyPath: any WritableKeyPath<Root, V> & Sendable,
            name: Argument.Name,
            placeholder: String? = nil,
            arity: Argument.Arity = .exactly(1),
            visibility: Argument.Visibility = .visible,
            help: Argument.Help = .init(),
            environment: Argument.Environment.Variable.Name...,
            transform: @escaping @Sendable (String) throws(Command.Error) -> V
        ) {
            self.keyPath = keyPath
            let resolvedValueName = placeholder ?? name.long?.string ?? "value"
            self.declaration = Argument.Option<V>(
                name: name,
                placeholder: resolvedValueName,
                arity: arity,
                visibility: visibility,
                help: help,
                environment: environment
            )
            self.parse = { input in
                do throws(Command.Error) {
                    return try transform(input)
                } catch {
                    return nil
                }
            }
        }

        package init(
            _ keyPath: any WritableKeyPath<Root, V> & Sendable,
            name: Argument.Name,
            placeholder: String,
            environments: [Argument.Environment.Variable.Name],
            transform: @escaping @Sendable (String) throws(Command.Error) -> V
        ) {
            self.keyPath = keyPath
            self.declaration = Argument.Option<V>(name: name, placeholder: placeholder, environment: environments)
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
