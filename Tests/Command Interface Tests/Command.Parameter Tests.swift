#if Interface
    import Cardinal
    import JSON
    import JSON_Macros
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Command
    @testable import Command_Interface

    @Suite
    struct `Command.Parameter Tests` {
        static let shapes: [(JSON.Shape, String)] = [
            (.string, "string"), (.boolean, "boolean"), (.integer, "integer"), (.number, "number"),
            (.any, "json"), (.array(.string), "json"), (.dictionary(.string), "json"), (.object([]), "json"),
            (.union([.choice(["a"]), .object([])]), "json"), (.named("A", .string), "json"), (.reference("A"), "json"),
            (.optional(.integer), "integer"), (.optional(.choice(["a", "b"])), "a|b"),
        ]

        @Test(arguments: shapes)
        func `a placeholder names what is written`(shape: JSON.Shape, placeholder: String) {
            #expect(Command.Parameter.placeholder(of: shape) == placeholder)
        }

        @Test
        func `a text is read as its shape`() throws(Command.Error) {
            #expect(try Command.Parameter.value("1.5", as: .number) == JSON.number(1.5))
            #expect(try Command.Parameter.value("true", as: .boolean) == .bool(true))
            #expect(try Command.Parameter.value("2", as: .optional(.integer)) == .number(2))
            #expect(try Command.Parameter.value("[2]", as: .any) == .array([.number(2)]))
            #expect(try Command.Parameter.value("a", as: .union([.object([]), .choice(["a"])])) == .string("a"))
            #expect(try Command.Parameter.value("{}", as: .union([.choice(["a"]), .object([])])) == .object([]))
        }

        @Test(arguments: [
            ("x", JSON.Shape.integer, "not an integer: x"), ("x", .number, "not a number: x"), ("yes", .boolean, "not a boolean: yes"),
            ("{", .any, "not JSON: {"), ("c", .choice(["a", "b"]), "not one of a, b: c"),
        ])
        func `a text of another shape is refused with what was expected`(text: String, shape: JSON.Shape, reason: String) {
            #expect(throws: Command.Error.validationFailed(reason: reason)) { try Command.Parameter.value(text, as: shape) }
        }

        @Test
        func `an optional boolean is a flag, and an optional list a list`() {
            #expect(Command.Parameter(.optional(.boolean)) == .flag)
            #expect(Command.Parameter(.optional(.array(.string))) == .list(.string))
            #expect(Command.Parameter(.optional(.string)) == .option)
        }

        static let members = [
            JSON.Shape.Member(key: "sourceFile", shape: .string, isRequired: true),
            JSON.Shape.Member(key: "extraFiles", shape: .array(.string), isRequired: false),
            JSON.Shape.Member(key: "sizes", shape: .array(.choice(["s", "m"])), isRequired: true),
            JSON.Shape.Member(key: "tags", shape: .optional(.array(.string)), isRequired: false),
            JSON.Shape.Member(key: "dry_run", shape: .boolean, isRequired: true),
            JSON.Shape.Member(key: "count", shape: .integer, isRequired: false),
        ]
        static let fields = [
            Command.Field("sourceFile", "Read first.", placeholder: "path", isArgument: true),
            Command.Field("extraFiles", isArgument: true),
            Command.Field("tags", placeholder: "tag"),
            Command.Field("count", environment: ["COUNT", "NUMBER"]),
        ]

        @Test
        func `the help writes every kind of member`() {
            var buffer = ""
            Command.Values.render(
                Self.members,
                fields: Self.fields,
                titled: "copy",
                abstract: "",
                into: &buffer,
                layout: .init(width: Cardinal(120))
            )
            #expect(
                buffer == """
                    USAGE: copy --sizes <s|m> ... [--tags <tag> ...] --dry-run [--count <integer>] <path> [<extra-files> ...]

                    ARGUMENTS:
                      <path>             Read first.
                      <extra-files> ...

                    OPTIONS:
                      --sizes <s|m> ...
                      --tags <tag> ...
                      --dry-run
                      --count <integer>  [env: COUNT, NUMBER]

                    """
            )
        }

        @Test
        func `what is required and not given is written where it has an empty form`() throws(Command.Error) {
            let none = try Command.Values(options: ["sourceFile": .string("a")]).json(Self.members)
            #expect(none.serialize() == #"{"sourceFile":"a","sizes":[],"dry_run":false}"#)
        }

        @Test
        func `a list of lists keeps each list whole`() throws(Command.Error) {
            let members = [JSON.Shape.Member(key: "rows", shape: .array(.array(.integer)), isRequired: true)]
            let values = try Command.Values.parse(["--rows", "[1,2]", "--rows", "[3]"], members: members)
            #expect(try values.json(members).serialize() == #"{"rows":[[1,2],[3]]}"#)
        }

        @Test
        func `a list and an option of one name are read as the option, and the first of two lists`() throws(Command.Error) {
            let list = JSON.Shape.Member(key: "a_b", shape: .array(.integer), isRequired: false)
            let other = JSON.Shape.Member(key: "a-b", shape: .array(.string), isRequired: false)
            let option = JSON.Shape.Member(key: "aB", shape: .integer, isRequired: false)
            #expect(try Command.Values.parse(["--a-b", "1"], members: [list, option]).options == ["aB": .number(1)])
            #expect(try Command.Values.parse(["--a-b", "1"], members: [list, other]).lists == ["a_b": [.number(1)]])
        }

        @Test
        func `a missing argument is named, one that is not required is not asked for`() {
            #expect(
                throws: Command.Error.missingPositional(name: "source-file", position: .init(argvIndex: 0, byteOffset: 0))
            ) { try Command.Values.parse([], members: Self.members, fields: Self.fields) }
            let members = [
                JSON.Shape.Member(key: "a", shape: .string, isRequired: false),
                JSON.Shape.Member(key: "b", shape: .string, isRequired: true),
            ]
            let fields = [Command.Field("a", isArgument: true), Command.Field("b", isArgument: true)]
            #expect(
                throws: Command.Error.missingPositional(name: "b", position: .init(argvIndex: 1, byteOffset: 1))
            ) { try Command.Values.parse(["x"], members: members, fields: fields) }
            #expect(throws: Never.self) { try Command.Values.parse(["x", "y"], members: members, fields: fields) }
        }

        @Test(arguments: [("size", "sizes"), ("tagz", "tags"), ("dry-rum", "dry-run"), ("coun", "count"), ("helpp", "help")])
        func `an unknown option suggests the nearest name`(written: String, nearest: String) {
            #expect(
                throws: Command.Error.unknownLongOption(
                    name: "--" + written,
                    position: .init(argvIndex: 1, byteOffset: 1),
                    suggestion: nearest
                )
            ) { try Command.Values.parse(["x", "--" + written], members: Self.members, fields: Self.fields) }
        }

        @Test
        func `the name of an argument is no option, and is not suggested`() {
            #expect(
                throws: Command.Error.unknownLongOption(
                    name: "--source-file",
                    position: .init(argvIndex: 0, byteOffset: 0),
                    suggestion: nil
                )
            ) { try Command.Values.parse(["--source-file", "x"], members: Self.members, fields: Self.fields) }
        }

        @Test
        func `the completion of members offers their choices`() {
            let node = Command.Completion.Node(
                name: "copy",
                members: Self.members + [JSON.Shape.Member(key: "mode", shape: .optional(.union([.object([]), .choice(["x"])])), isRequired: false)],
                fields: Self.fields
            )
            #expect(node.operands == [.init(), .init(arity: .many)])
            #expect(
                node.options == [
                    .init(spellings: ["--sizes"], value: .values(["s", "m"])),
                    .init(spellings: ["--tags"], value: Command.Completion.Value.none),
                    .init(spellings: ["--dry-run"]),
                    .init(spellings: ["--count"], value: Command.Completion.Value.none),
                    .init(spellings: ["--mode"], value: .values(["x"])),
                    .init(spellings: ["-h", "--help"], abstract: "Show help information."),
                ]
            )
        }

        @Test
        func `a subcommand that states no completion offers its name and abstract`() {
            let derived = Command.Subcommand.Derived<Int>(name: "a", help: .init(abstract: "An a."), parsing: { _ in 1 }, rendering: { _, _ in })
            #expect(derived.completion() == .init(name: "a", abstract: "An a."))
            #expect(derived.aliases.isEmpty && !derived.isDefault && derived.visibility == .visible)
        }

        @Test
        func `a result is written by the function the output gives`() {
            #expect(Command.Output.text { "<\($0.serialize())>" }.string(for: .number(1)) == "<1>")
        }

        @Test
        func `the subcommand starts after the options and their values`() {
            let argv = ["--count", "3", "--dry-run", "--sizes=s", "run", "--count"]
            #expect(Array(Command.Values.subcommand(in: argv, after: Self.members)) == ["run", "--count"])
            #expect(Command.Values.subcommand(in: ["--count"], after: Self.members).isEmpty)
            #expect(Array(Command.Values.subcommand(in: ["--dry-run", "--", "-x"], after: Self.members)) == ["--", "-x"])
        }

        @Test
        func `options that are no object have no members`() {
            #expect(Command.Values.members(of: .string).isEmpty)
            #expect(Command.Values.members(of: .named("A", .object(Self.members))) == Self.members)
        }

        @Test(.hang)
        func `an option of the whole command that does not decode is refused when the command runs`() async throws {
            let invocation = try Command.Invocation.parse(
                ["--label", "a", "--items", #"{"other":1}"#, "ping"],
                name: "outline",
                options: Outline.Options.self
            ) { (_: Outline.Options) in Depot.API.fake(log: Depot.Log()) }
            do throws(Command.Error) {
                _ = try await invocation.run()
                Issue.record("expected a refusal")
            } catch {
                guard case .validationFailed(let reason) = error else {
                    Issue.record("got \(error)")
                    return
                }
                #expect(reason.contains("label"), "\(reason)")
            }
        }

        @Test(.hang)
        func `joined tables give the subcommands of both`() async throws {
            #expect(Command.Invocation.subcommands(of: Joined.API.fake).map(\.name) == ["count", "unlock", "left", "right"])
            let invocation = try Command.Invocation.parse(["right", "open"], of: Joined.API.fake, name: "joined")
            #expect(try await invocation.run() == "2")
        }
    }
#endif
