import Testing

@testable import Command

@Suite
struct `Command.Flag.Inverted Tests` {

    @Test
    func `No occurrence → initial value preserved`() throws(Command.Error) {
        let parsed = try Command.parse(Toggle.Feature.self, from: [], initial: Toggle.Feature())
        #expect(parsed.feature == false)
    }

    @Test
    func `--feature writes true`() throws(Command.Error) {
        let parsed = try Command.parse(
            Toggle.Feature.self,
            from: ["--feature"],
            initial: Toggle.Feature()
        )
        #expect(parsed.feature == true)
    }

    @Test
    func `--no-feature writes false`() throws(Command.Error) {
        let parsed = try Command.parse(
            Toggle.Feature.self,
            from: ["--no-feature"],
            initial: Toggle.Feature(feature: true)
        )
        #expect(parsed.feature == false)
    }

    @Test
    func `Last occurrence wins (--feature then --no-feature)`() throws(Command.Error) {
        let parsed = try Command.parse(
            Toggle.Feature.self,
            from: ["--feature", "--no-feature"],
            initial: Toggle.Feature()
        )
        #expect(parsed.feature == false)
    }

    @Test
    func `Last occurrence wins (--no-feature then --feature)`() throws(Command.Error) {
        let parsed = try Command.parse(
            Toggle.Feature.self,
            from: ["--no-feature", "--feature"],
            initial: Toggle.Feature()
        )
        #expect(parsed.feature == true)
    }

    @Test
    func `--enable-service writes true`() throws(Command.Error) {
        let parsed = try Command.parse(
            Toggle.Service.self,
            from: ["--enable-service"],
            initial: Toggle.Service()
        )
        #expect(parsed.service == true)
    }

    @Test
    func `--disable-service writes false`() throws(Command.Error) {
        let parsed = try Command.parse(
            Toggle.Service.self,
            from: ["--disable-service"],
            initial: Toggle.Service(service: true)
        )
        #expect(parsed.service == false)
    }
}
