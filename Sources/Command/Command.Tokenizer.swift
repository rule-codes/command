public import Argument
public import ISO_9945_Utility_Syntax

extension Command {

    // UNFROZEN: a tokenizer that may gain settings.
    public struct Tokenizer: Sendable {

        @inlinable
        public init() {}
    }
}

extension Command.Tokenizer {

    public func tokenize(_ argv: [String]) throws(Command.Error) -> [Argument.Token] {
        var result: [Argument.Token] = []
        result.reserveCapacity(argv.count)
        var tokens = Tokens(argv)
        while let token = try tokens.next() {
            result.append(token)
        }
        return result
    }

    package func check(_ argv: [String]) throws(Command.Error) {
        var tokens = Tokens(argv)
        while try tokens.next() != nil {}
    }

    @inlinable
    package static func map(
        l2Kind: ISO.`9945`.UtilitySyntax.Token.Kind
    ) -> Argument.Token.Kind {
        switch l2Kind {
        case .shortFlag(let character):
            return .shortCluster(Swift.String(character))

        case .shortValue(let string):
            return .value(string)

        case .shortCluster(let string):
            return .shortCluster(string)

        case .operand(let string):
            return .positional(string)

        case .endOfOptions:
            return .endOfOptions
        }
    }
}

extension Command.Tokenizer: Swift.Equatable {}
extension Command.Tokenizer: Swift.Hashable {}
