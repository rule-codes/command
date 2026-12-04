import Testing

@testable import Command

extension `Command Tests` {
    @Suite
    struct `Many Arguments` {

        @Test
        func `Empty argv → empty array (default atLeast(0))`() throws(Command.Error) {
            let parsed = try Command.parse(Many.Positional.self, from: [], initial: Many.Positional())
            #expect(parsed.files == [])
        }

        @Test
        func `Single value → single-element array`() throws(Command.Error) {
            let parsed = try Command.parse(
                Many.Positional.self,
                from: ["foo.txt"],
                initial: Many.Positional()
            )
            #expect(parsed.files == ["foo.txt"])
        }

        @Test
        func `Multiple values → multi-element array in argv order`() throws(Command.Error) {
            let parsed = try Command.parse(
                Many.Positional.self,
                from: ["a", "b", "c", "d"],
                initial: Many.Positional()
            )
            #expect(parsed.files == ["a", "b", "c", "d"])
        }

        @Test
        func `Zero occurrences → empty array (default atLeast(0))`() throws(Command.Error) {
            let parsed = try Command.parse(Many.Option.self, from: [], initial: Many.Option())
            #expect(parsed.tags == [])
        }

        @Test
        func `Single occurrence`() throws(Command.Error) {
            let parsed = try Command.parse(
                Many.Option.self,
                from: ["--tag", "alpha"],
                initial: Many.Option()
            )
            #expect(parsed.tags == ["alpha"])
        }

        @Test
        func `Multiple occurrences in argv order`() throws(Command.Error) {
            let parsed = try Command.parse(
                Many.Option.self,
                from: ["--tag", "alpha", "--tag", "beta", "--tag", "gamma"],
                initial: Many.Option()
            )
            #expect(parsed.tags == ["alpha", "beta", "gamma"])
        }

        @Test
        func `Fixed positional consumed first, rest stream into array`() throws(Command.Error) {
            let parsed = try Command.parse(
                Many.Mixed.self,
                from: ["build", "src", "tests", "docs"],
                initial: Many.Mixed()
            )
            #expect(parsed.command == "build")
            #expect(parsed.arguments == ["src", "tests", "docs"])
        }

        @Test
        func `Fixed positional alone — rest is empty`() throws(Command.Error) {
            let parsed = try Command.parse(
                Many.Mixed.self,
                from: ["run"],
                initial: Many.Mixed()
            )
            #expect(parsed.command == "run")
            #expect(parsed.arguments == [])
        }
    }
}
