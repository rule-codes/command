extension Command.Diagnostic {
    public enum Suggestion: Sendable {}
}

extension Command.Diagnostic.Suggestion {
    public static func closest<S: Swift.Sequence>(
        to query: String,
        among candidates: S
    ) -> String? where S.Element == String {
        let threshold = Cardinal(UInt(Swift.max(2, query.count / 3)))
        var bestMatch: String?
        var bestDistance = Cardinal.max
        for candidate in candidates {
            let distance = Self.distance(query, candidate)
            if distance < bestDistance && distance <= threshold {
                bestDistance = distance
                bestMatch = candidate
            }
        }
        return bestMatch
    }

    @inlinable
    public static func distance(_ lhs: String, _ rhs: String) -> Cardinal {
        Cardinal(UInt(Self.levenshtein(lhs, rhs)))
    }

    @usableFromInline
    internal static func levenshtein(_ lhs: String, _ rhs: String) -> Int {
        let lhsCount = lhs.count
        let rhsCount = rhs.count
        if lhsCount == 0 { return rhsCount }
        if rhsCount == 0 { return lhsCount }

        let (short, long) = lhsCount <= rhsCount ? (lhs, rhs) : (rhs, lhs)
        let shortCount = Swift.min(lhsCount, rhsCount)

        return withTemporaryAllocation(of: Int.self, capacity: shortCount + 1) { (row: inout OutputSpan<Int>) -> Int in
            for column in 0...shortCount {
                row.append(column)
            }
            var cells = row.mutableSpan
            var rowNumber = 0
            for longCharacter in long {
                rowNumber += 1
                var diagonal = cells[0]
                cells[0] = rowNumber
                var column = 0
                for shortCharacter in short {
                    column += 1
                    let above = cells[column]
                    let substitution = diagonal + (longCharacter == shortCharacter ? 0 : 1)
                    cells[column] = Swift.min(above + 1, Swift.min(cells[column - 1] + 1, substitution))
                    diagonal = above
                }
            }
            return cells[shortCount]
        }
    }
}
