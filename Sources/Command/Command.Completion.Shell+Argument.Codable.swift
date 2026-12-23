public import Argument

extension Command.Completion.Shell: Argument.Codable {

    @inlinable
    public init?(argument: String) {
        self.init(rawValue: argument)
    }

    @inlinable
    public var argument: String { rawValue }
}
