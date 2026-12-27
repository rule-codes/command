internal import Environment

extension Command {

    static func variable(_ name: Swift.String) -> Swift.String? {
        do throws(Environment.Name.Error) {
            return Environment.task.nonempty(try Environment.Name(name))
        } catch {
            return nil
        }
    }
}
