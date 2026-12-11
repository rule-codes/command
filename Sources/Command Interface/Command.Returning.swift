#if Interface
    public import Command

    extension Command {
        public protocol Returning {
            associatedtype Output

            static func text(of output: Output) -> String
        }
    }
#endif
