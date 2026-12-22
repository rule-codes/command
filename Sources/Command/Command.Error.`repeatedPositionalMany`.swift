extension Command.Error {

    package static var repeatedPositionalMany: Self {
        .validationFailed(
            reason: "Schema declares more than one Command.Positional.Many; "
                + "at most one array-positional is permitted because "
                + "greedy consumption is otherwise ambiguous."
        )
    }
}
