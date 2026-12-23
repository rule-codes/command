#if Interface && (os(macOS) || os(Linux) || os(Windows))
    import Command
    import Command_Interface
    import Environment
    import Interface
    import JSON
    import JSON_Macros
    import Kernel
    import Testing

    enum Shelf {
        enum Failure: Swift.Error, Sendable {
            case missing(Swift.String)
        }

        @Coded(nulls: .omitted)
        struct Options: Sendable {
            var database: Swift.String?
        }

        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded")
        struct API: API.Interface, Sendable {
            protocol Interface {
                func list(prefix: Swift.String) async throws(Shelf.Failure) -> [Swift.String]
            }
        }

        struct Version: Command.`Protocol` {
            static var configuration: Command.Configuration { Command.Configuration(name: "version") }

            static var schema: Command.Schema.Definition<Self> { Command.Schema.Definition<Self> {} }

            mutating func run() async throws(Command.Error) {
                print("shelf 1")
            }
        }

        static func main(_ arguments: [Swift.String], database: Swift.String? = "memory") async -> Never {
            do throws(Kernel.Environment.Error) {
                if let database {
                    try Environment.write("SHELF_DATABASE", to: database)
                }
            } catch {
                preconditionFailure("cannot set the environment: \(error)")
            }
            await Command.main(
                name: "shelf",
                options: Options.self,
                fields: [Command.Field("database", "The shelf to read.", placeholder: "url", environment: ["SHELF_DATABASE"])],
                descriptions: [
                    Command.Description(
                        API.List.self,
                        "Lists the books.",
                        discussion: "One title per line.",
                        fields: [Command.Field("prefix", "The start of a title.", isArgument: true)],
                        output: .lines
                    )
                ],
                beside: .init {
                    Command.Subcommand.Case(
                        "version",
                        initial: { Version() },
                        map: { version in
                            Command.Invocation { () async throws(Command.Error) -> Swift.String in
                                var version = version
                                try await version.run()
                                return ""
                            }
                        }
                    )
                },
                failure: { _ in 2 },
                arguments: arguments,
                of: { (options: Options) throws(Command.Error) -> API in
                    guard let database = options.database else {
                        throw .exit(code: 2, message: "Error: no database was given")
                    }
                    return API(list: { input async throws(Failure) -> [Swift.String] in
                        guard input.prefix != "none" else { throw .missing(input.prefix) }
                        Command.write(error: "reading \(database)")
                        return ["\(input.prefix)-one", "\(input.prefix)-two"]
                    })
                }
            )
        }
    }

    @Suite
    struct `Command.Main Tests` {
        static func text(_ bytes: [UInt8]) -> Swift.String {
            Swift.String(decoding: bytes, as: UTF8.self).replacing("\r\n", with: "\n")
        }

        @Test
        func `A list is one line per element, the argument has no name and the database comes from the environment`() async throws {
            let result = try await #require(
                processExitsWith: .success,
                observing: [\.standardOutputContent, \.standardErrorContent]
            ) {
                await Shelf.main(["list", "dune"])
            }
            #expect(Self.text(result.standardOutputContent) == "dune-one\ndune-two\n")
            #expect(Self.text(result.standardErrorContent) == "reading memory\n")
        }

        @Test
        func `An option of the whole command stands before the subcommand and wins over the environment`() async throws {
            let result = try await #require(processExitsWith: .success, observing: [\.standardErrorContent]) {
                await Shelf.main(["--database", "disk", "list", "dune"])
            }
            #expect(Self.text(result.standardErrorContent) == "reading disk\n")
        }

        @Test
        func `A failure of the operation exits with the chosen code and says so on standard error`() async throws {
            let result = try await #require(
                processExitsWith: .exitCode(2),
                observing: [\.standardOutputContent, \.standardErrorContent]
            ) {
                await Shelf.main(["list", "none"])
            }
            #expect(Self.text(result.standardOutputContent).isEmpty)
            #expect(Self.text(result.standardErrorContent) == "Error: missing(\"none\")\n")
        }

        @Test
        func `A failure to make the implementation exits with its code`() async throws {
            let result = try await #require(processExitsWith: .exitCode(2), observing: [\.standardErrorContent]) {
                await Shelf.main(["list", "dune"], database: nil)
            }
            #expect(Self.text(result.standardErrorContent) == "Error: no database was given\n")
        }

        @Test
        func `A hand-written subcommand stands beside the derived one and needs no database`() async throws {
            let result = try await #require(processExitsWith: .success, observing: [\.standardOutputContent]) {
                await Shelf.main(["version"], database: nil)
            }
            #expect(Self.text(result.standardOutputContent) == "shelf 1\n")
        }

        @Test
        func `Help names the options of the whole command and the subcommands without making the implementation`() async throws {
            let result = try await #require(processExitsWith: .success, observing: [\.standardOutputContent]) {
                await Shelf.main(["--help"], database: nil)
            }
            #expect(
                Self.text(result.standardOutputContent) == """
                    USAGE: shelf [--database <url>] <subcommand>

                    OPTIONS:
                      --database <url>  The shelf to read. [env: SHELF_DATABASE]

                    SUBCOMMANDS:
                      list     Lists the books.
                      version


                    """
            )
        }

        @Test
        func `Help of a derived subcommand gives its longer text and each field`() async throws {
            let result = try await #require(processExitsWith: .success, observing: [\.standardOutputContent]) {
                await Shelf.main(["list", "--help"], database: nil)
            }
            #expect(
                Self.text(result.standardOutputContent) == """
                    USAGE: shelf list <prefix>

                    Lists the books.

                    One title per line.

                    ARGUMENTS:
                      <prefix>  The start of a title.


                    """
            )
        }
    }
#endif
