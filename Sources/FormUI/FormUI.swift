@_exported import SwiftUI
@_exported import FormUICore

@attached(extension, conformances: FormUIProviding, FormUISchemaProviding, Codable, CaseIterable, CaseNameProviding, names: arbitrary)
public macro FormUI() = #externalMacro(
    module: "FormUIMacros",
    type: "FormUIMacro"
)

@attached(peer)
public macro FormUIIgnored(_ index: Int? = nil) = #externalMacro(
    module: "FormUIMacros",
    type: "FormUIIgnoredMacro"
)

@attached(peer)
public macro FormUIConfig(index: Int? = nil, _ config: FormUIConfig...) = #externalMacro(
    module: "FormUIMacros",
    type: "FormUIConfigMacro"
)

@attached(extension, conformances: FormUISchemaProviding, Codable, CaseIterable, CaseNameProviding, names: arbitrary)
public macro ExtEnum() = #externalMacro(
    module: "FormUIMacros",
    type: "ExtEnumMacro"
)
