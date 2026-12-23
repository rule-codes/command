extension Command.Error {

    public static func exiting<Value, Failure: Swift.Error>(
        _ body: () async throws(Failure) -> Value
    ) async throws(Command.Error) -> Value {
        do throws(Failure) {
            return try await body()
        } catch {
            throw .exit(code: Command.Exit.failure.code, message: "Error: \(error)")
        }
    }
}
