import Testing

@testable import Command

extension `Command Tests` {
    @Suite
    struct `Transformed Values` {

        @Test
        func `Command.Positional + transform: parses non-Codable value`() throws(Command.Error) {
            let parsed = try Command.parse(
                Transform.Positional.self,
                from: ["https://example.com"],
                initial: Transform.Positional()
            )
            #expect(parsed.endpoint == Transform.Host(scheme: "https", host: "example.com"))
        }

        @Test
        func `Command.Positional + transform: throws .invalidValue on malformed input`() {
            #expect(throws: Command.Error.self) {
                _ = try Command.parse(
                    Transform.Positional.self,
                    from: ["malformed-no-separator"],
                    initial: Transform.Positional()
                )
            }
        }

        @Test
        func `Command.Option + transform: parses non-Codable value`() throws(Command.Error) {
            let parsed = try Command.parse(
                Transform.Option.self,
                from: ["--endpoint", "https://example.com"],
                initial: Transform.Option()
            )
            #expect(parsed.endpoint == Transform.Host(scheme: "https", host: "example.com"))
        }

        @Test
        func `Command.Option + transform: throws .invalidValue on malformed input`() {
            #expect(throws: Command.Error.self) {
                _ = try Command.parse(
                    Transform.Option.self,
                    from: ["--endpoint", "no-scheme-separator"],
                    initial: Transform.Option()
                )
            }
        }

        @Test
        func `Command.Positional.Many + transform: parses multiple non-Codable values`()
            throws(Command.Error)
        {
            let parsed = try Command.parse(
                Transform.Positional.Many.self,
                from: ["https://a.com", "http://b.org", "ftp://c.net"],
                initial: Transform.Positional.Many()
            )
            #expect(
                parsed.endpoints == [
                    Transform.Host(scheme: "https", host: "a.com"),
                    Transform.Host(scheme: "http", host: "b.org"),
                    Transform.Host(scheme: "ftp", host: "c.net"),
                ]
            )
        }

        @Test
        func `Command.Positional.Many + transform: empty argv → empty array`() throws(Command.Error) {
            let parsed = try Command.parse(
                Transform.Positional.Many.self,
                from: [],
                initial: Transform.Positional.Many()
            )
            #expect(parsed.endpoints == [])
        }

        @Test
        func `Command.Option.Many + transform: parses multiple non-Codable values`() throws(Command
            .Error)
        {
            let parsed = try Command.parse(
                Transform.Option.Many.self,
                from: [
                    "--endpoint", "https://a.com",
                    "--endpoint", "http://b.org",
                    "--endpoint", "ftp://c.net",
                ],
                initial: Transform.Option.Many()
            )
            #expect(
                parsed.endpoints == [
                    Transform.Host(scheme: "https", host: "a.com"),
                    Transform.Host(scheme: "http", host: "b.org"),
                    Transform.Host(scheme: "ftp", host: "c.net"),
                ]
            )
        }

        @Test
        func `Command.Option.Many + transform: zero occurrences → empty array`() throws(Command
            .Error)
        {
            let parsed = try Command.parse(
                Transform.Option.Many.self,
                from: [],
                initial: Transform.Option.Many()
            )
            #expect(parsed.endpoints == [])
        }

        @Test
        func `a list refuses the value its transform refuses`() {
            #expect(
                throws: Command.Error.invalidValue(name: "endpoints", value: "x", position: .init(argvIndex: 0, byteOffset: 0))
            ) {
                try Command.parse(Transform.Positional.Many.self, from: ["x"], initial: Transform.Positional.Many())
            }
            #expect(
                throws: Command.Error.invalidValue(name: "--endpoint", value: "x", position: .init(argvIndex: 0, byteOffset: 0))
            ) {
                try Command.parse(Transform.Option.Many.self, from: ["--endpoint", "x"], initial: Transform.Option.Many())
            }
        }
    }
}
