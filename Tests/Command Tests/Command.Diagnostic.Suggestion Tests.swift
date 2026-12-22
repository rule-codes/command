import Command
import Testing

@Suite
struct `Command.Diagnostic.Suggestion Tests` {
    @Test
    func `the distance counts insertions, deletions and substitutions of characters`() {
        #expect(Command.Diagnostic.Suggestion.distance("kitten", "sitting") == 3)
        #expect(Command.Diagnostic.Suggestion.distance("sitting", "kitten") == 3)
        #expect(Command.Diagnostic.Suggestion.distance("", "abc") == 3)
        #expect(Command.Diagnostic.Suggestion.distance("é", "e\u{301}") == 0)
    }
}
