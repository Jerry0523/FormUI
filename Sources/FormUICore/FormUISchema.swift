//
//  FormUISchema.swift
//  FormUI
//

import Foundation
import SwiftUI
import simd

public protocol FormUISchemaProviding {
    nonisolated static var formUISchema: FormUISchema { get }
}

public struct FormUISchema: Sendable {

    public enum PrimitiveKind: String, Sendable, Codable, Equatable {
        case int
        case float
        case bool
        case string
        case uuid
        case url
        case colorLinearRec2020
        case vector2
        case vector3
        case vector4
        case rect
        case edgeInsets
    }

    public enum Kind: Sendable {
        case primitive(PrimitiveKind)
        case array(elementTypeName: String, elementSchema: @Sendable () -> FormUISchema?)
        case optional(wrappedTypeName: String, wrappedSchema: @Sendable () -> FormUISchema?)
        case dynamicValue(valueTypeName: String, valueSchema: @Sendable () -> FormUISchema?)
        case structure(fields: [Field])
        case enumeration(firstCaseName: String?, cases: [EnumCase])
    }

    public struct Constraints: Sendable, Equatable, Codable {
        public var sliderRange: ClosedRange<Double>?
        public var stepperStep: Int?
        public var stepperRange: ClosedRange<Int>?
        public var stringOptions: [String]?
        public var componentLabels: [String]?
        public var isUnitPoint: Bool
        public var isMultilineText: Bool

        public nonisolated init(
            sliderRange: ClosedRange<Double>? = nil,
            stepperStep: Int? = nil,
            stepperRange: ClosedRange<Int>? = nil,
            stringOptions: [String]? = nil,
            componentLabels: [String]? = nil,
            isUnitPoint: Bool = false,
            isMultilineText: Bool = false
        ) {
            self.sliderRange = sliderRange
            self.stepperStep = stepperStep
            self.stepperRange = stepperRange
            self.stringOptions = stringOptions
            self.componentLabels = componentLabels
            self.isUnitPoint = isUnitPoint
            self.isMultilineText = isMultilineText
        }
    }

    public struct Field: Sendable {
        public let name: String
        public let label: String
        public let typeName: String
        public let isOptional: Bool
        public let isReadOnlyLet: Bool
        public let isFormUIIgnored: Bool
        public let omitsWhenDefault: Bool
        public let constraints: Constraints
        public let resolveSchema: @Sendable () -> FormUISchema?

        public nonisolated init(
            name: String,
            label: String,
            typeName: String,
            isOptional: Bool = false,
            isReadOnlyLet: Bool = false,
            isFormUIIgnored: Bool = false,
            omitsWhenDefault: Bool = true,
            constraints: Constraints = Constraints(),
            resolveSchema: @escaping @Sendable () -> FormUISchema? = { nil }
        ) {
            self.name = name
            self.label = label
            self.typeName = typeName
            self.isOptional = isOptional
            self.isReadOnlyLet = isReadOnlyLet
            self.isFormUIIgnored = isFormUIIgnored
            self.omitsWhenDefault = omitsWhenDefault
            self.constraints = constraints
            self.resolveSchema = resolveSchema
        }
    }

    public enum PayloadEncoding: String, Sendable, Codable, Equatable {
        case none
        case directValue
        case keyedObject
    }

    public struct EnumCase: Sendable {
        public let name: String
        public let displayName: String
        public let isFormUIIgnored: Bool
        public let payloadEncoding: PayloadEncoding
        public let parameters: [Field]

        public nonisolated init(
            name: String,
            displayName: String,
            isFormUIIgnored: Bool = false,
            payloadEncoding: PayloadEncoding,
            parameters: [Field] = []
        ) {
            self.name = name
            self.displayName = displayName
            self.isFormUIIgnored = isFormUIIgnored
            self.payloadEncoding = payloadEncoding
            self.parameters = parameters
        }
    }

    public let typeName: String
    public let kind: Kind

    public nonisolated init(typeName: String, kind: Kind) {
        self.typeName = typeName
        self.kind = kind
    }
}

@inlinable
public nonisolated func formUISchemaOf<T>(_ type: T.Type) -> FormUISchema? {
    (type as? any FormUISchemaProviding.Type)?.formUISchema
}

@usableFromInline
nonisolated struct _FormUISendableMetatypeBox: @unchecked Sendable {
    @usableFromInline let type: Any.Type

    @usableFromInline
    nonisolated init(_ type: Any.Type) {
        self.type = type
    }
}

@inlinable
public nonisolated func makeFormUISchemaResolver<T>(_ type: T.Type) -> @Sendable () -> FormUISchema? {
    let box = _FormUISendableMetatypeBox(type)
    return { (box.type as? any FormUISchemaProviding.Type)?.formUISchema }
}

// MARK: - Built-in Conformances

extension Int: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "Int", kind: .primitive(.int))
    }
}

extension Int32: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "Int32", kind: .primitive(.int))
    }
}

extension Int64: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "Int64", kind: .primitive(.int))
    }
}

extension UInt64: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "UInt64", kind: .primitive(.int))
    }
}

extension Float: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "Float", kind: .primitive(.float))
    }
}

extension Double: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "Double", kind: .primitive(.float))
    }
}

extension CGFloat: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "CGFloat", kind: .primitive(.float))
    }
}

extension Bool: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "Bool", kind: .primitive(.bool))
    }
}

extension String: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "String", kind: .primitive(.string))
    }
}

extension UUID: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "UUID", kind: .primitive(.uuid))
    }
}

extension URL: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "URL", kind: .primitive(.url))
    }
}

extension Color: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "Color", kind: .primitive(.colorLinearRec2020))
    }
}

extension simd_float2: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "simd_float2", kind: .primitive(.vector2))
    }
}

extension CGPoint: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "CGPoint", kind: .primitive(.vector2))
    }
}

extension UnitPoint: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "UnitPoint", kind: .primitive(.vector2))
    }
}

extension CGSize: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "CGSize", kind: .primitive(.vector2))
    }
}

extension simd_float3: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "simd_float3", kind: .primitive(.vector3))
    }
}

extension simd_float4: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "simd_float4", kind: .primitive(.vector4))
    }
}

extension CGRect: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "CGRect", kind: .primitive(.rect))
    }
}

extension EdgeInsets: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(typeName: "EdgeInsets", kind: .primitive(.edgeInsets))
    }
}

extension Array: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(
            typeName: "[\(Element.self)]",
            kind: .array(
                elementTypeName: "\(Element.self)",
                elementSchema: makeFormUISchemaResolver(Element.self)
            )
        )
    }
}

extension Optional: FormUISchemaProviding {
    public nonisolated static var formUISchema: FormUISchema {
        FormUISchema(
            typeName: "\(Wrapped.self)?",
            kind: .optional(
                wrappedTypeName: "\(Wrapped.self)",
                wrappedSchema: makeFormUISchemaResolver(Wrapped.self)
            )
        )
    }
}
