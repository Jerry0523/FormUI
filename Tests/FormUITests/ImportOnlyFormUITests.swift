import Testing
import FormUI

@FormUI
struct ImportOnlyModel: Equatable {
    var name: String = "Standalone"
    var enabled: Bool = true
    var accent: Color = .blue
    var mode: ImportOnlyMode = .basic
}

@FormUI
enum ImportOnlyMode: Equatable {
    case basic
    case custom(_ factor: Float = 0.5)
}

@Suite("FormUI Auto-Imported SwiftUI Tests")
struct ImportOnlyFormUITests {

    @Test("Importing only FormUI provides SwiftUI types for @FormUI and @ExtEnum")
    @MainActor
    func importOnlyFormUICompiles() throws {
        var model = ImportOnlyModel()
        _ = ImportOnlyModel.makeFormUI(Binding(get: { model }, set: { model = $0 }), level: 0, configs: .label("Model"))

        let data = try JSONEncoder().encode(model)
        let decoded = try JSONDecoder().decode(ImportOnlyModel.self, from: data)
        #expect(decoded.name == "Standalone")
        #expect(decoded.enabled == true)
        #expect(decoded.mode == .basic)
    }
}
