import Testing
import SwiftUI
import simd
import FormUI

@FormUI
private struct SampleRecursiveNode: Equatable {
    @FormUIIgnored
    var id: UUID = UUID()
    var title: String = "Node"
    @FormUIConfig(.presentation(.slider(0...2)), .label("Gain Level"))
    var gain: Float = 1.0
    @FormUIConfig(.presentation(.stepper(2, range: 2...16)))
    var count: Int = 4
    @FormUIConfig(.label2(("U", "V")))
    var uv: simd_float2 = .zero
    var children: [SampleRecursiveNode]? = nil
}

@FormUI
private enum SampleFilter: Equatable {
    case none
    @FormUIConfig(index: 0, .presentation(.slider(0...50)), .label("Radius"))
    case blur(_ radius: Float = 8)
    @FormUIConfig(index: 0, .label("Preset"))
    @FormUIConfig(index: 1, .presentation(.slider(0...1)))
    case grade(preset: String = "Warm", amount: Float = 0.5)
    @FormUIIgnored
    case internalDebug(_ code: Int = 0)
}

@FormUI
private struct NegativeRangeNode: Equatable {
    var title: String = "Actor"
    @FormUIConfig(.presentation(.slider(-180...180)))
    var angle: Float = 0
}

@FormUI
private struct EdgeCaseStruct: Equatable {
    let fixedConstant: Int = 42
    let readOnlyID: UUID
    let readOnlyTag: String
    var explicitOptional: Optional<String> = nil
    @FormUIConfig(.stringOptions(["Linear", "ACES"]))
    var colorMode: String = "Linear"
    @FormUIConfig(.presentation(.textEditor))
    var notes: String = ""
    @FormUIConfig(.presentation(.unitPoint))
    var anchor: CGPoint = .zero
    @FormUIConfig(.label3(("X", "Y", "Z")))
    var position3D: simd_float3 = .zero
    @FormUIConfig(.label4(("R", "G", "B", "A")))
    var tint4D: simd_float4 = .zero

    init(
        readOnlyID: UUID = UUID(),
        readOnlyTag: String = "tag",
        explicitOptional: Optional<String> = nil,
        colorMode: String = "Linear",
        notes: String = "",
        anchor: CGPoint = .zero,
        position3D: simd_float3 = .zero,
        tint4D: simd_float4 = .zero
    ) {
        self.readOnlyID = readOnlyID
        self.readOnlyTag = readOnlyTag
        self.explicitOptional = explicitOptional
        self.colorMode = colorMode
        self.notes = notes
        self.anchor = anchor
        self.position3D = position3D
        self.tint4D = tint4D
    }
}

@FormUI
private struct SinglePropertyStruct: Equatable {
    var value: Float = 1.0
}

@FormUI
private struct EmptyStruct: Equatable {}

@ExtEnum
private enum BacktickedExtEnum: Equatable {
    case `static`(_ v: Int)
    @FormUIConfig(index: 0, .presentation(.slider(-10...10)))
    @FormUIConfig(index: 1, .label("Enabled"))
    case range(offset: Float = 0, isEnabled: Bool = true)
}

@FormUI
@ExtEnum
private enum CombinedFormUIAndExtEnum: Equatable {
    case alpha
    case beta(_ value: Int = 1)
}

private struct UnannotatedPlainType {}

@Suite("FormUISchema Macro Synthesis")
struct FormUISchemaTests {
    @Test("Struct schema captures fields, ignored flags, labels, ranges, and recursive arrays")
    func testStructSchema() throws {
        let schema = SampleRecursiveNode.formUISchema
        #expect(schema.typeName == "SampleRecursiveNode")
        guard case .structure(let fields) = schema.kind else {
            Issue.record("Expected structure schema")
            return
        }
        #expect(fields.map(\.name) == ["id", "title", "gain", "count", "uv", "children"])
        let idField = try #require(fields.first { $0.name == "id" })
        #expect(idField.isFormUIIgnored == true)
        #expect(idField.omitsWhenDefault == false)

        let gainField = try #require(fields.first { $0.name == "gain" })
        #expect(gainField.label == "Gain Level")
        #expect(gainField.constraints.sliderRange == 0.0...2.0)

        let countField = try #require(fields.first { $0.name == "count" })
        #expect(countField.constraints.stepperStep == 2)
        #expect(countField.constraints.stepperRange == 2...16)

        let uvField = try #require(fields.first { $0.name == "uv" })
        #expect(uvField.constraints.componentLabels == ["U", "V"])

        let childrenField = try #require(fields.first { $0.name == "children" })
        #expect(childrenField.isOptional == true)
        let optSchema = try #require(childrenField.resolveSchema())
        if case .optional(_, let wrapped) = optSchema.kind,
           let arrSchema = wrapped(),
           case .array(_, let elem) = arrSchema.kind {
            #expect(elem()?.typeName == "SampleRecursiveNode")
        } else {
            Issue.record("Expected optional array of SampleRecursiveNode")
        }
    }

    @Test("Enum schema captures firstCaseName, 0/1/2+ payload rules, and constraints")
    func testEnumSchema() throws {
        let schema = SampleFilter.formUISchema
        guard case .enumeration(let firstCase, let cases) = schema.kind else {
            Issue.record("Expected enumeration schema")
            return
        }
        #expect(firstCase == "none")
        #expect(cases.map(\.name) == ["none", "blur", "grade", "internalDebug"])

        let noneCase = try #require(cases.first { $0.name == "none" })
        #expect(noneCase.payloadEncoding == .none)

        let blurCase = try #require(cases.first { $0.name == "blur" })
        #expect(blurCase.payloadEncoding == .directValue)
        #expect(blurCase.parameters.first?.label == "Radius")
        #expect(blurCase.parameters.first?.constraints.sliderRange == 0.0...50.0)

        let gradeCase = try #require(cases.first { $0.name == "grade" })
        #expect(gradeCase.payloadEncoding == .keyedObject)
        #expect(gradeCase.parameters.map(\.name) == ["preset", "amount"])
        #expect(gradeCase.parameters[1].constraints.sliderRange == 0.0...1.0)

        let debugCase = try #require(cases.first { $0.name == "internalDebug" })
        #expect(debugCase.isFormUIIgnored == true)
    }

    @Test("formUISchema is nonisolated and Sendable across @MainActor and detached tasks")
    @MainActor
    func testMainActorAndNonisolatedCompatibility() async throws {
        let structSchema = NegativeRangeNode.formUISchema
        guard case .structure(let fields) = structSchema.kind else {
            Issue.record("Expected structure schema")
            return
        }
        let angleField = try #require(fields.first { $0.name == "angle" })
        #expect(angleField.constraints.sliderRange == -180.0...180.0)

        let detachedResult = await Task.detached {
            (SampleRecursiveNode.formUISchema.typeName, SampleFilter.formUISchema.typeName)
        }.value
        #expect(detachedResult.0 == "SampleRecursiveNode")
        #expect(detachedResult.1 == "SampleFilter")
    }

    @Test("Edge cases: let properties, Optional<T>, constraints, single-prop, empty struct, and @ExtEnum backticked cases")
    func testEdgeCases() throws {
        guard case .structure(let fields) = EdgeCaseStruct.formUISchema.kind else {
            Issue.record("Expected structure schema")
            return
        }
        #expect(!fields.contains { $0.name == "fixedConstant" })

        let readOnlyID = try #require(fields.first { $0.name == "readOnlyID" })
        #expect(readOnlyID.isReadOnlyLet == true)
        #expect(readOnlyID.omitsWhenDefault == false)

        let readOnlyTag = try #require(fields.first { $0.name == "readOnlyTag" })
        #expect(readOnlyTag.isReadOnlyLet == true)
        #expect(readOnlyTag.omitsWhenDefault == true)

        let optField = try #require(fields.first { $0.name == "explicitOptional" })
        #expect(optField.isOptional == true)
        if case .optional(let wrappedName, let wrapped) = try #require(optField.resolveSchema()).kind {
            #expect(wrappedName == "String")
            if case .primitive(.string) = wrapped()?.kind {} else {
                Issue.record("Expected wrapped String primitive")
            }
        } else {
            Issue.record("Expected optional schema")
        }

        let colorMode = try #require(fields.first { $0.name == "colorMode" })
        #expect(colorMode.constraints.stringOptions == ["Linear", "ACES"])

        let notes = try #require(fields.first { $0.name == "notes" })
        #expect(notes.constraints.isMultilineText == true)

        let anchor = try #require(fields.first { $0.name == "anchor" })
        #expect(anchor.constraints.isUnitPoint == true)

        let pos3D = try #require(fields.first { $0.name == "position3D" })
        #expect(pos3D.constraints.componentLabels == ["X", "Y", "Z"])

        let tint4D = try #require(fields.first { $0.name == "tint4D" })
        #expect(tint4D.constraints.componentLabels == ["R", "G", "B", "A"])

        if case .structure(let singleFields) = SinglePropertyStruct.formUISchema.kind {
            #expect(singleFields.map(\.name) == ["value"])
        } else {
            Issue.record("Expected SinglePropertyStruct schema")
        }

        if case .structure(let emptyFields) = EmptyStruct.formUISchema.kind {
            #expect(emptyFields.isEmpty)
        } else {
            Issue.record("Expected EmptyStruct schema")
        }

        guard case .enumeration(let firstExt, let extCases) = BacktickedExtEnum.formUISchema.kind else {
            Issue.record("Expected BacktickedExtEnum schema")
            return
        }
        #expect(firstExt == "static")
        #expect(extCases.first?.name == "static")
        #expect(extCases.first?.displayName == "Static")
        #expect(extCases.first?.payloadEncoding == .directValue)
        #expect(extCases[1].parameters[0].constraints.sliderRange == -10.0...10.0)
        #expect(extCases[1].parameters[1].label == "Enabled")
    }

    @Test("Builtin primitive schemas and formUISchemaOf lookup")
    func testBuiltinPrimitiveSchemas() throws {
        #expect(formUISchemaOf(UnannotatedPlainType.self) == nil)
        let checks: [(Any.Type, FormUISchema.PrimitiveKind)] = [
            (Int.self, .int),
            (Int32.self, .int),
            (Int64.self, .int),
            (UInt64.self, .int),
            (Float.self, .float),
            (Double.self, .float),
            (CGFloat.self, .float),
            (Bool.self, .bool),
            (String.self, .string),
            (UUID.self, .uuid),
            (URL.self, .url),
            (Color.self, .colorLinearRec2020),
            (simd_float2.self, .vector2),
            (CGPoint.self, .vector2),
            (UnitPoint.self, .vector2),
            (CGSize.self, .vector2),
            (simd_float3.self, .vector3),
            (simd_float4.self, .vector4),
            (CGRect.self, .rect),
            (EdgeInsets.self, .edgeInsets)
        ]
        for (type, expectedKind) in checks {
            let schema = (type as? any FormUISchemaProviding.Type)?.formUISchema
            if case .primitive(let actualKind) = schema?.kind {
                #expect(actualKind == expectedKind)
            } else {
                Issue.record("Expected primitive \(expectedKind) for \(type)")
            }
        }
        if case .primitive(.int) = formUISchemaOf(Int.self)?.kind {} else {
            Issue.record("Expected Int primitive from formUISchemaOf")
        }

        let combinedSchema = CombinedFormUIAndExtEnum.formUISchema
        if case .enumeration(let firstCombined, let combinedCases) = combinedSchema.kind {
            #expect(firstCombined == "alpha")
            #expect(combinedCases.map(\.name) == ["alpha", "beta"])
        } else {
            Issue.record("Expected CombinedFormUIAndExtEnum schema")
        }

        let dynSchema = DynamicValue<Int>.formUISchema
        if case .enumeration(let dynFirst, let dynCases) = dynSchema.kind {
            #expect(dynFirst == "static")
            #expect(dynCases.first?.name == "static")
            if case .primitive(.int) = dynCases.first?.parameters.first?.resolveSchema()?.kind {} else {
                Issue.record("Expected resolved Int schema for DynamicValue<Int>")
            }
        } else {
            Issue.record("Expected DynamicValue<Int> schema")
        }
    }
}
