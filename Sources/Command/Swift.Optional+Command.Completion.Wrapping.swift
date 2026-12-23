extension Swift.Optional: Command.Completion.Wrapping {

    static var completion: Command.Completion.Value {
        Command.Completion.Value.derived(from: Wrapped.self)
    }
}
