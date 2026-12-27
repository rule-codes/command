package import Argument
internal import Cardinal
internal import ISO_9945_Utility_Syntax
internal import Index
internal import Ordinal
internal import Tagged
internal import Text

extension Command.Tokenizer {

    // UNFROZEN: a place in a command line, which may remember more of what it passed.
    package struct Tokens: Sendable {

        let argv: [String]

        var argvIndex = 0

        var byteOffset = 0

        var isAfterEndOfOptions = false

        var attached: Argument.Token?

        private(set) var position = Argument.Position(argvIndex: .zero, byteOffset: .zero)

        package init(_ argv: [String]) {
            self.argv = argv
        }
    }
}

extension Command.Tokenizer.Tokens {

    package mutating func next() throws(Command.Error) -> Argument.Token? {
        if let token = attached {
            attached = nil
            return token
        }
        let start = Text.Position(_unchecked: Ordinal(UInt(byteOffset)))
        position = Argument.Position(
            argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
            byteOffset: .init(fromZero: start.retag(Byte.self))
        )
        guard argvIndex < argv.count else { return nil }
        let element = argv[argvIndex]
        let range: Text.Range
        do throws(Text.Range.Error) {
            range = try Text.Range(start: start, count: Text.Count(_unchecked: Cardinal(UInt(element.utf8.count))))
        } catch {
            throw .tokenizer(reason: "\(error)", argvIndex: argvIndex)
        }
        defer {
            argvIndex += 1
            byteOffset += element.utf8.count
        }

        if isAfterEndOfOptions {
            return Argument.Token(kind: .positional(element), range: range)
        }

        if element == "--" {
            isAfterEndOfOptions = true
            return Argument.Token(kind: .endOfOptions, range: range)
        }

        if element.hasPrefix("--"), element.count > 2 {
            let body = element.dropFirst(2)
            guard let equals = body.firstIndex(of: "=") else {
                return Argument.Token(kind: .long(String(body)), range: range)
            }
            attached = Argument.Token(kind: .value(String(body[body.index(after: equals)...])), range: range)
            return Argument.Token(kind: .long(String(body[..<equals])), range: range)
        }

        guard element.hasPrefix("-") else {
            return Argument.Token(kind: .positional(element), range: range)
        }

        var single = [element]
        let parts: [ISO.`9945`.UtilitySyntax.Token]
        do throws(ISO.`9945`.UtilitySyntax.Error) {
            parts = try ISO.`9945`.UtilitySyntax.Tokenizer().parse(&single)
        } catch {
            throw .tokenizer(reason: "\(error)", argvIndex: argvIndex)
        }
        attached = parts.dropFirst().first.map { Argument.Token(kind: Command.Tokenizer.map(l2Kind: $0.kind), range: range) }
        return parts.first.map { Argument.Token(kind: Command.Tokenizer.map(l2Kind: $0.kind), range: range) }
    }

    mutating func takeAttached() -> String? {
        guard case .value(let text)? = attached?.kind else { return nil }
        attached = nil
        return text
    }
}
