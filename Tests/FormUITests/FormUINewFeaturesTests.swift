import Foundation
import SwiftUI
import Testing
import FormUI
#if canImport(AppKit)
import AppKit
#endif

private enum DemoLightKind: String, CaseIterable, Codable, Equatable, Hashable, NameProviding, SystemImageProviding, FormUIProviding {
    case ambient
    case spot

    var displayName: String {
        switch self {
        case .ambient: "Ambient"
        case .spot: "Spot Light"
        }
    }

    var systemImageName: String {
        switch self {
        case .ambient: "sun.max"
        case .spot: "flashlight.on.fill"
        }
    }
}

@FormUI
private nonisolated struct DemoOptionalSlot: Codable, Equatable, DefaultValueProviding {
    var intensity: Float = 1.0
    static let defaultValue = DemoOptionalSlot()
}

@FormUI
private nonisolated struct DemoConditionalModel: Codable, Equatable, DefaultValueProviding {
    var kind: DemoLightKind = .ambient
    var castsShadow: Bool = false

    @FormUIConfig(.dividerBefore, .visibleWhen(\Self.isSpot), .presentation(.slider(1...85)), .label("Cone Angle"))
    var coneAngle: Float = 30.0

    @FormUIConfig(.hiddenWhen(\Self.isAmbient), .visibleWhen(\Self.castsShadow), .presentation(.slider(0...1)))
    var shadowStrength: Float = 0.8

    @FormUIConfig(.dividerBefore, .intOptions([(0, "Circular"), (5, "5 Blades"), (9, "9 Blades")]), .label("Iris"))
    var irisBlades: Int = 0

    @FormUIConfig(.dividerBefore, .disclosureGroup(false), .label("Optional Slot"))
    var optionalSlot: DemoOptionalSlot? = nil

    @FormUIConfig(.label("Map Asset"))
    var mapID: UUID? = nil

    var isSpot: Bool { kind == .spot }
    var isAmbient: Bool { kind == .ambient }

    static let defaultValue = DemoConditionalModel()
}

private struct CapturingUUIDPicker: ConfigurableFormUIView {
    @Binding var id: UUID?
    let configs: [FormUIConfig]

    init(_ value: Binding<UUID?>, configs: [FormUIConfig]) {
        self._id = value
        self.configs = configs
    }

    var body: some View {
        Text(configs.label)
    }
}

private struct SlotHeaderAction: ConfigurableFormUIView {
    @Binding var slot: DemoOptionalSlot
    let configs: [FormUIConfig]

    init(_ value: Binding<DemoOptionalSlot>, configs: [FormUIConfig]) {
        self._slot = value
        self.configs = configs
    }

    var body: some View {
        Text("Action:\(configs.label)")
    }
}

@Suite("FormUI Declarative Primitives")
struct FormUINewFeaturesTests {

    @Test("visibleWhen, hiddenWhen, dividerBefore, and intOptions preserve full FormUISchema and synthesize FormUI views")
    @MainActor
    func testConditionalVisibilityDividerIntOptionsAndSchema() throws {
        var model = DemoConditionalModel()
        let binding = Binding(get: { model }, set: { model = $0 })
        _ = DemoConditionalModel.makeFormUI(binding, level: 0, configList: [])

        // All properties—even conditionally hidden ones—must remain present in FormUISchema
        guard case .structure(let fields) = DemoConditionalModel.formUISchema.kind else {
            Issue.record("Expected structure schema for DemoConditionalModel")
            return
        }
        let fieldNames = fields.map(\.name)
        #expect(fieldNames == ["kind", "castsShadow", "coneAngle", "shadowStrength", "irisBlades", "optionalSlot", "mapID"])
        let coneField = try #require(fields.first { $0.name == "coneAngle" })
        #expect(coneField.label == "Cone Angle")
        #expect(coneField.constraints.sliderRange == 1.0...85.0)
    }

    @Test("ConfigurableFormUIView receives property configs on Optional<UUID> keyPath and ActionView")
    @MainActor
    func testConfigurableFormUIViewReceivesConfigs() {
        FormUIRegisterCustomView(CapturingUUIDPicker.self, for: \DemoConditionalModel.mapID)
        FormUIRegisterActionView(SlotHeaderAction.self)
        defer {
            FormUIUnregisterCustomView(for: \DemoConditionalModel.mapID)
            FormUIUnregisterActionView(for: DemoOptionalSlot.self)
        }

        var mapID: UUID? = nil
        let mapBinding = Binding(get: { mapID }, set: { mapID = $0 })
        let customEntry = FormUIRegistry.shared.customView(
            for: mapBinding,
            keyPath: \DemoConditionalModel.mapID,
            configs: [.label("Normal Map"), .keyPath(\DemoConditionalModel.mapID)]
        )
        #expect(customEntry != nil)
        #expect(customEntry?.wrappedInContainer == false)

        var slot = DemoOptionalSlot()
        let slotBinding = Binding(get: { slot }, set: { slot = $0 })
        let actionView = FormUIRegistry.shared.actionView(
            for: slotBinding,
            configs: [.label("Bevel")]
        )
        #expect(actionView != nil)
    }

    @Test("FormUIConfig.intOptions accessor returns last configured options")
    func testIntOptionsConfigAccessor() {
        let configs: [FormUIConfig] = [
            .label("Iris"),
            .intOptions([(0, "Circular"), (6, "Hexagon")])
        ]
        let opts = configs.intOptions
        #expect(opts?.count == 2)
        #expect(opts?[0].0 == 0 && opts?[0].1 == "Circular")
        #expect(opts?[1].0 == 6 && opts?[1].1 == "Hexagon")
    }

    @Test("GroupContainer suppresses dividers in Form row layout and enables them in stacked containers")
    @MainActor
    func testGroupContainerShowsDividersByLayoutContext() {
        #if canImport(AppKit)
        final class Box { var value: Bool? }
        func renderAndCapture(_ view: some View) -> Bool? {
            let host = NSHostingView(rootView: view)
            host.frame = NSRect(x: 0, y: 0, width: 320, height: 240)
            host.layoutSubtreeIfNeeded()
            return nil
        }

        let sectionBox = Box()
        _ = renderAndCapture(
            Form {
                GroupContainer(configs: [.label("Content")], level: 0) { showsDividers in
                    let _ = { sectionBox.value = showsDividers }()
                    Text("Row")
                }
            }
            .formStyle(.grouped)
        )
        #expect(sectionBox.value == false)

        let inheritedSectionBox = Box()
        _ = renderAndCapture(
            Form {
                GroupContainer(configs: [.label("Content")], level: 0) {
                    GroupContainer(configs: [.label("")], level: 2) { showsDividers in
                        let _ = { inheritedSectionBox.value = showsDividers }()
                        Text("Inherited Row")
                    }
                }
            }
            .formStyle(.grouped)
        )
        #expect(inheritedSectionBox.value == false)

        let nestedStackBox = Box()
        _ = renderAndCapture(
            Form {
                GroupContainer(configs: [.label("Outer")], level: 1) {
                    GroupContainer(configs: [.label("")], level: 2) { showsDividers in
                        let _ = { nestedStackBox.value = showsDividers }()
                        Text("Stacked Row")
                    }
                }
            }
            .formStyle(.grouped)
        )
        #expect(nestedStackBox.value == true)
        #endif
    }
}
