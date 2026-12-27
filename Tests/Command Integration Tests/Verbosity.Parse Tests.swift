import Testing

@testable import Command

@Suite
struct `Command.Flag.Count Tests` {

    @Test
    func `No flag occurrence → 0`() throws(Command.Error) {
        let parsed = try Command.parse(Verbosity.self, from: [], initial: Verbosity())
        #expect(parsed.level == 0)
    }

    @Test
    func `Single long occurrence → 1`() throws(Command.Error) {
        let parsed = try Command.parse(
            Verbosity.self,
            from: ["--verbose"],
            initial: Verbosity()
        )
        #expect(parsed.level == 1)
    }

    @Test
    func `Multiple long occurrences → count`() throws(Command.Error) {
        let parsed = try Command.parse(
            Verbosity.self,
            from: ["--verbose", "--verbose", "--verbose"],
            initial: Verbosity()
        )
        #expect(parsed.level == 3)
    }

    @Test
    func `Single short occurrence → 1`() throws(Command.Error) {
        let parsed = try Command.parse(Verbosity.self, from: ["-v"], initial: Verbosity())
        #expect(parsed.level == 1)
    }

    @Test
    func `Multiple short occurrences as separate flags → count`() throws(Command.Error) {
        let parsed = try Command.parse(
            Verbosity.self,
            from: ["-v", "-v", "-v"],
            initial: Verbosity()
        )
        #expect(parsed.level == 3)
    }

    @Test
    func `Short cluster -vvv → 3`() throws(Command.Error) {
        let parsed = try Command.parse(Verbosity.self, from: ["-vvv"], initial: Verbosity())
        #expect(parsed.level == 3)
    }

    @Test
    func `Initial value preserved on no-flag-occurrence`() throws(Command.Error) {
        let parsed = try Command.parse(Verbosity.self, from: [], initial: Verbosity(level: 5))
        #expect(parsed.level == 5)
    }

    @Test
    func `A count at the largest number is refused one more, and one below it takes one`() throws(Command.Error) {
        #expect(
            throws: Command.Error.validationFailed(reason: "Flag '-v, --verbose' is given more often than its count can hold.")
        ) {
            try Command.parse(Verbosity.self, from: ["-v"], initial: Verbosity(level: .max))
        }
        let parsed = try Command.parse(Verbosity.self, from: ["-v"], initial: Verbosity(level: .max - 1))
        #expect(parsed.level == .max)
    }
}
