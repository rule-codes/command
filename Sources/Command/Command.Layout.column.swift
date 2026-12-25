internal import Cardinal
internal import Console

extension Command.Layout {

    package static var column: Swift.Int { 24 }

    private static var narrowest: Swift.Int { 20 }

    private var limit: Swift.Int {
        Swift.Int(clamping: width)
    }

    private static func columns(of text: some Swift.StringProtocol) -> Swift.Int {
        Swift.Int(clamping: text.columns())
    }

    private func write(
        _ line: Swift.Substring,
        after label: Swift.String,
        hanging: Swift.Int,
        into buffer: inout Swift.String
    ) {
        let isBlank = label.allSatisfy { $0 == " " }
        let text = isBlank ? label + line : Swift.String(line)
        var lines = Swift.ArraySlice(
            text.wrapped(
                columns: width,
                after: isBlank ? .zero : Cardinal(Swift.UInt(Self.columns(of: label))),
                indent: Cardinal(Swift.UInt(hanging))
            )
        )
        if !isBlank {
            var first = label + (lines.popFirst() ?? "")
            if !lines.isEmpty {
                while first.last == " " { first.removeLast() }
            }
            buffer += first
            buffer += "\n"
        }
        for wrapped in lines {
            buffer += wrapped
            buffer += "\n"
        }
    }

    package func paragraph(
        _ text: Swift.String,
        after label: Swift.String = "",
        indent: Swift.String = "",
        into buffer: inout Swift.String
    ) {
        let labelled = Self.columns(of: label)
        var prefix = label.isEmpty ? indent : label
        var hanging = label.isEmpty ? Self.columns(of: indent) : 2
        if !label.isEmpty, limit - labelled >= Self.narrowest {
            hanging = labelled
        }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let leading = line.prefix { $0 == " " || $0 == "\t" }
            write(line, after: prefix, hanging: hanging + leading.count, into: &buffer)
            prefix = indent
            hanging = Self.columns(of: indent)
        }
    }

    package func table(
        _ rows: [(left: Swift.String, right: Swift.String)],
        column requested: Swift.Int? = nil,
        into buffer: inout Swift.String
    ) {
        let column =
            requested
            ?? rows.reduce(0) { Swift.max($0, Swift.min(Self.columns(of: $1.left), Self.column)) }
        let start = column + 4
        let isStacked =
            limit - start < Self.narrowest
            && rows.contains { row in
                !row.right.isEmpty
                    && (Self.columns(of: row.left) > column
                        || start + Self.columns(of: row.right) > limit)
            }
        let under = isStacked ? 6 : start
        let indent = Swift.String(repeating: " ", count: under)
        for row in rows {
            let size = Self.columns(of: row.left)
            var lines = Swift.ArraySlice(row.right.split(separator: "\n", omittingEmptySubsequences: false))
            if row.right.isEmpty || isStacked || size > column {
                if !row.left.isEmpty {
                    write(Swift.Substring(row.left), after: "  ", hanging: 4, into: &buffer)
                }
                if row.right.isEmpty { continue }
            } else if let first = lines.popFirst() {
                var label = "  "
                label += row.left
                label += Swift.String(repeating: " ", count: column - size + 2)
                write(first, after: label, hanging: start, into: &buffer)
            }
            for line in lines {
                write(line, after: indent, hanging: under, into: &buffer)
            }
        }
    }

    package func usage(
        _ name: Swift.String,
        _ parts: [Swift.String],
        into buffer: inout Swift.String
    ) {
        let named = "USAGE: " + name
        let isNamed = Self.columns(of: named) <= limit
        var line = isNamed ? named : "USAGE:"
        var used = Self.columns(of: line)
        let pieces = (isNamed ? parts : [name] + parts).flatMap { part -> [Swift.String] in
            guard Self.columns(of: part) > limit else { return [part] }
            return part.split(separator: " ").map { Swift.String($0) }
        }
        let longest = pieces.reduce(0) { Swift.max($0, Self.columns(of: $1)) }
        let indent = [used + 1, 7].first { $0 + longest <= limit } ?? 2
        for part in pieces {
            let size = Self.columns(of: part)
            if used + 1 + size > limit {
                buffer += line
                buffer += "\n"
                used = Swift.max(0, Swift.min(indent, limit - size))
                line = Swift.String(repeating: " ", count: used)
            } else {
                line += " "
                used += 1
            }
            line += part
            used += size
        }
        buffer += line
        buffer += "\n"
    }
}
