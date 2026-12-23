#if Interface
    import Command

    extension Command.Completion.Option {
        static var help: Self {
            Self(spellings: ["-h", "--help"], abstract: "Show help information.")
        }
    }
#endif
