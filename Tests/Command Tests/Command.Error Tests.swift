import Standard_Library_Extensions_Test_Support
import Testing

@testable import Command

enum `Command.Error Tests` {}

extension `Command.Error Tests` {
    @Suite
    struct Test {

        @Test
        func `Cases are distinct`() {
            let position = Argument.Position(argvIndex: 0, byteOffset: 0)
            let helpRequested: Command.Error = .helpRequested
            let unknownLong: Command.Error = .unknownLongOption(
                name: "--x",
                position: position,
                suggestion: nil
            )
            let missingPos: Command.Error = .missingPositional(name: "phrase", position: position)
            let validation: Command.Error = .validationFailed(reason: "bad")
            #expect(helpRequested != unknownLong)
            #expect(missingPos != validation)
        }

        @Test(.hang)
        func `A failed step of a run exits with code 1 and the failure, and a step that succeeds gives its value`() async throws {
            enum Refusal: Swift.Error { case refused }
            await #expect(throws: Command.Error.exit(code: 1, message: "Error: refused")) {
                try await Command.Error.exiting { () throws(Refusal) in throw .refused }
            }
            #expect(try await Command.Error.exiting { () throws(Refusal) in 7 } == 7)
        }

        @Test
        func `Equatable conformance`() {
            let position = Argument.Position(argvIndex: 1, byteOffset: 2)
            let a: Command.Error = .invalidValue(name: "--count", value: "x", position: position)
            let b: Command.Error = .invalidValue(name: "--count", value: "x", position: position)
            let c: Command.Error = .invalidValue(name: "--count", value: "y", position: position)
            #expect(a == b)
            #expect(a != c)
        }

        @Test
        func `exit case carries code without message`() {
            let error: Command.Error = .exit(code: 2)
            switch error {
            case .exit(let code, let message):
                #expect(code == 2)
                #expect(message == nil)

            default:
                Issue.record("Expected .exit case, got \(error)")
            }
        }

        @Test
        func `exit case carries code and optional message`() {
            let error: Command.Error = .exit(code: 3, message: "Custom diagnostic")
            switch error {
            case .exit(let code, let message):
                #expect(code == 3)
                #expect(message == "Custom diagnostic")

            default:
                Issue.record("Expected .exit case, got \(error)")
            }
        }

        @Test
        func `exit case is throwable and Equatable`() {
            let a: Command.Error = .exit(code: 1, message: "msg")
            let b: Command.Error = .exit(code: 1, message: "msg")
            let c: Command.Error = .exit(code: 2, message: "msg")
            let d: Command.Error = .exit(code: 1, message: "different")
            #expect(a == b)
            #expect(a != c)
            #expect(a != d)
        }

        @Test
        func `exit case usable from run() bodies via typed throws`() {

            func runBody() throws(Command.Error) {
                throw .exit(code: 64, message: "EX_USAGE")
            }

            do throws(Command.Error) {
                try runBody()
                Issue.record("Expected exit, runBody returned normally")
            } catch {
                switch error {
                case .exit(let code, let message):
                    #expect(code == 64)
                    #expect(message == "EX_USAGE")

                default:
                    Issue.record("Expected .exit case, got \(error)")
                }
            }
        }
    }
}
