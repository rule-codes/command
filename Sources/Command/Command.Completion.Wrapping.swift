extension Command.Completion {

    protocol Wrapping {

        static var completion: Command.Completion.Value { get }
    }
}
