public import Cardinal

extension Command {

    public struct Layout: Sendable, Hashable {

        public let width: Cardinal

        @inlinable
        public init(width: Cardinal) {
            self.width = width
        }
    }
}
