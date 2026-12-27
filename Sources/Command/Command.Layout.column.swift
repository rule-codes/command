internal import Cardinal
internal import Console

extension Command.Layout {

    package static var column: Cardinal { 24 }

    private static var narrowest: Cardinal { 20 }

    private static func spaces(_ count: Cardinal) -> Swift.String {
        Swift.String(repeating: " ", count: Swift.max(0, Swift.Int(clamping: count)))
    }

    private func write(
        _ line: Swift.Substring,
        after label: Swift.String,
        hanging: Cardinal,
        into buffer: inout Swift.String
    ) {
        let isBlank = label.allSatisfy { $0 == " " }
        let text = isBlank ? label + line : Swift.String(line)
        var lines = Swift.ArraySlice(
            text.wrapped(
                columns: width,
                after: isBlank ? .zero : label.columns(),
                indent: hanging
            )
        )
        if !isBlank {
            var first = label
            if let start = lines.popFirst() { first += start }
            if !lines.isEmpty {
                while first.last == " " { _ = first.popLast() }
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
        let labelled = label.columns()
        var prefix = label.isEmpty ? indent : label
        var hanging = label.isEmpty ? indent.columns() : 2
        if !label.isEmpty, width.subtract.saturating(labelled) >= Self.narrowest {
            hanging = labelled
        }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let leading = Cardinal(Swift.UInt(line.prefix { $0 == " " || $0 == "\t" }.count))
            write(line, after: prefix, hanging: hanging.add.saturating(leading), into: &buffer)
            prefix = indent
            hanging = indent.columns()
        }
    }

    package func table(
        _ rows: [(left: Swift.String, right: Swift.String)],
        column requested: Cardinal? = nil,
        into buffer: inout Swift.String
    ) {
        let column =
            requested
            ?? rows.reduce(.zero) { Swift.max($0, Swift.min($1.left.columns(), Self.column)) }
        let start = column.add.saturating(4)
        let isStacked =
            width.subtract.saturating(start) < Self.narrowest
            && rows.contains { row in
                !row.right.isEmpty
                    && (row.left.columns() > column
                        || start.add.saturating(row.right.columns()) > width)
            }
        let under = isStacked ? 6 : start
        let indent = Self.spaces(under)
        for row in rows {
            let size = row.left.columns()
            var lines = Swift.ArraySlice(row.right.split(separator: "\n", omittingEmptySubsequences: false))
            if row.right.isEmpty || isStacked || size > column {
                if !row.left.isEmpty {
                    write(Swift.Substring(row.left), after: "  ", hanging: 4, into: &buffer)
                }
                if row.right.isEmpty { continue }
            } else if let first = lines.popFirst() {
                var label = "  "
                label += row.left
                label += Self.spaces(column.subtract.saturating(size).add.saturating(2))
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
        let isNamed = named.columns() <= width
        var line = isNamed ? named : "USAGE:"
        var used = line.columns()
        let pieces = (isNamed ? parts : [name] + parts).flatMap { part -> [Swift.String] in
            guard part.columns() > width else { return [part] }
            return part.split(separator: " ").map { Swift.String($0) }
        }
        let longest = pieces.reduce(.zero) { Swift.max($0, $1.columns()) }
        let beside = used.add.saturating(1)
        let room = width.subtract.saturating(longest)
        let indent: Cardinal = beside <= room ? beside : 7 <= room ? 7 : 2
        for part in pieces {
            let size = part.columns()
            let next = used.add.saturating(1)
            if next.add.saturating(size) > width {
                buffer += line
                buffer += "\n"
                used = Swift.min(indent, width.subtract.saturating(size))
                line = Self.spaces(used)
            } else {
                line += " "
                used = next
            }
            line += part
            used = used.add.saturating(size)
        }
        buffer += line
        buffer += "\n"
    }
}
