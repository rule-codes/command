internal import Argument
public import Cardinal
internal import Environment

#if os(Windows)
    internal import Microsoft_Windows_32_Kernel_Terminal
    internal import Terminal
    internal import Terminal_Error
#elseif os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
    internal import Kernel
    internal import Terminal
    internal import Terminal_Error
#endif

extension Command.Layout {

    public static var unattended: Cardinal { Cardinal(80) }

    public init() {
        self.init(columns: Self.variable(), terminal: Self.terminal())
    }

    public init(columns variable: Swift.String?, terminal: Cardinal?) {
        if let variable, let count = Swift.UInt(variable), count > 0 {
            self.init(width: Cardinal(count))
            return
        }
        if let terminal, terminal > .zero {
            self.init(width: terminal)
            return
        }
        self.init(width: Self.unattended)
    }

    private static func variable() -> Swift.String? {
        do throws(Environment.Name.Error) {
            return Environment.task.nonempty(try Environment.Name("COLUMNS"))
        } catch {
            return nil
        }
    }

    private static func terminal() -> Cardinal? {
        #if os(Windows) || os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
            do throws(Terminal.Error) {
                return Cardinal(Swift.UInt(try Terminal.Size.query(stream: .stdout).columns))
            } catch {
                return nil
            }
        #else
            return nil
        #endif
    }
}
