//
//  SchemaMacroImpl.swift
//  FormUI
//

import Foundation
import SwiftSyntax
import SwiftSyntaxBuilder

private struct ParsedConstraints {
    var labelOverride: String?
    var sliderRange: (Double, Double)?
    var stepperStep: Int?
    var stepperRange: (Int, Int)?
    var stringOptions: [String]?
    var componentLabels: [String]?
    var isUnitPoint: Bool = false
    var isMultilineText: Bool = false

    func renderCode(indent: String) -> String {
        var args: [String] = []
        if let (lo, hi) = sliderRange {
            args.append("sliderRange: \(lo)...\(hi)")
        }
        if let step = stepperStep {
            args.append("stepperStep: \(step)")
        }
        if let (lo, hi) = stepperRange {
            args.append("stepperRange: \(lo)...\(hi)")
        }
        if let options = stringOptions {
            let items = options.map(swiftStringLiteral).joined(separator: ", ")
            args.append("stringOptions: [\(items)]")
        }
        if let labels = componentLabels {
            let items = labels.map(swiftStringLiteral).joined(separator: ", ")
            args.append("componentLabels: [\(items)]")
        }
        if isUnitPoint {
            args.append("isUnitPoint: true")
        }
        if isMultilineText {
            args.append("isMultilineText: true")
        }
        if args.isEmpty {
            return "FormUISchema.Constraints()"
        }
        return "FormUISchema.Constraints(\(args.joined(separator: ", ")))"
    }
}

public extension MemberBlockItemListSyntax {
    var hasFormUISchemaProperty: Bool {
        contains { item in
            guard let varDecl = item.decl.as(VariableDeclSyntax.self) else { return false }
            let isStatic = varDecl.modifiers.contains { $0.name.tokenKind == .keyword(.static) }
            guard isStatic else { return false }
            return varDecl.bindings.contains {
                $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.text.unbackticked == "formUISchema"
            }
        }
    }
}

public func createStructSchemaExtension(
    for type: some TypeSyntaxProtocol,
    structDecl: StructDeclSyntax,
    accessLevel: String,
    properties: [VariableDeclSyntax],
    addConformance: Bool = true
) throws -> ExtensionDeclSyntax {
    var fieldsCode: [String] = []
    for property in properties {
        let isLet = property.bindingSpecifier.tokenKind == .keyword(.let)
        let isIgnored = property.attributes.contains {
            $0.as(AttributeSyntax.self)?.attributeName.as(IdentifierTypeSyntax.self)?.name.text == "FormUIIgnored"
        }
        let configExprs = extractConfigExprs(from: property.attributes)
        let parsed = parseConstraints(from: configExprs)

        for binding in property.bindings {
            if isLet && binding.initializer != nil {
                continue
            }
            guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.trimmed else {
                continue
            }
            guard let propType = (binding.typeAnnotation?.type ?? binding.initializer?.value.inferType())?.trimmed else {
                continue
            }
            let name = identifier.text.unbackticked
            let label = parsed.labelOverride ?? name.camelCaseToWords()
            let typeName = propType.trimmedDescription
            let optionalFlag = isOptionalType(propType)
            let isUUID = typeName == "UUID" || typeName == "Foundation.UUID"
            let omitsWhenDefault = optionalFlag || !isUUID
            let resolvedType = schemaTargetTypeSyntax(propType)

            fieldsCode.append(
                renderFieldCode(
                    name: name,
                    label: label,
                    typeName: typeName,
                    isOptional: optionalFlag,
                    isReadOnlyLet: isLet,
                    isFormUIIgnored: isIgnored,
                    omitsWhenDefault: omitsWhenDefault,
                    constraints: parsed,
                    resolvedType: resolvedType,
                    indent: "                "
                )
            )
        }
    }

    let fieldsList = fieldsCode.isEmpty ? "[]" : "[\n\(fieldsCode.joined(separator: ",\n"))\n            ]"
    let extHeader: SyntaxNodeString = addConformance
        ? "extension \(type.trimmed): FormUISchemaProviding"
        : "extension \(type.trimmed)"

    return try ExtensionDeclSyntax(extHeader) {
        DeclSyntax(
            """
            nonisolated \(raw: accessLevel)static var formUISchema: FormUISchema {
                FormUISchema(
                    typeName: \(raw: swiftStringLiteral(type.trimmedDescription)),
                    kind: .structure(fields: \(raw: fieldsList))
                )
            }
            """
        )
    }
}

public func createEnumSchemaExtension(
    for type: some TypeSyntaxProtocol,
    enumDecl: EnumDeclSyntax,
    accessLevel: String,
    branches: [CaseBranch],
    addConformance: Bool = true
) throws -> ExtensionDeclSyntax {
    let firstCaseLiteral = branches.first.map { swiftStringLiteral($0.caseName.text.unbackticked) } ?? "nil"
    let casesCode = branches.map { branch -> String in
        let caseName = branch.caseName.text.unbackticked
        let displayName = caseName.camelCaseToWords()
        let ignoredArgs = branch.extraArguments.attribute(named: "FormUIIgnored")
        let caseIgnored = ignoredArgs.contains { $0.indexValue() == nil }
        let ignoredIndices = Set(ignoredArgs.compactMap { $0.indexValue() })
        let configArgs = branch.extraArguments.attribute(named: "FormUIConfig")

        let payloadEncoding: String
        var paramCodes: [String] = []

        switch branch.parameter {
        case .empty:
            payloadEncoding = ".none"

        case .single(let label, let paramType, _):
            payloadEncoding = ".directValue"
            let matchingExprs = configArgs
                .filter { $0.indexValue() == nil || $0.indexValue() == 0 }
                .flatMap { $0.exprs.filter { !$0.is(IntegerLiteralExprSyntax.self) && !$0.isLiftToHeader } }
            let parsed = parseConstraints(from: matchingExprs)
            let paramName = (branch.singleParamName ?? label)?.text.unbackticked ?? "value"
            let paramLabel = parsed.labelOverride ?? paramName.camelCaseToWords()
            let paramTypeName = paramType.trimmedDescription
            let optionalFlag = isOptionalType(paramType)
            let isParamIgnored = caseIgnored || ignoredIndices.contains(0)
            let omitsWhenDefault = optionalFlag || !(paramTypeName == "UUID" || paramTypeName == "Foundation.UUID")
            paramCodes.append(
                renderFieldCode(
                    name: paramName,
                    label: paramLabel,
                    typeName: paramTypeName,
                    isOptional: optionalFlag,
                    isReadOnlyLet: false,
                    isFormUIIgnored: isParamIgnored,
                    omitsWhenDefault: omitsWhenDefault,
                    constraints: parsed,
                    resolvedType: schemaTargetTypeSyntax(paramType),
                    indent: "                        "
                )
            )

        case .multi(let params):
            payloadEncoding = ".keyedObject"
            for (offset, param) in params.enumerated() {
                let matchingExprs = configArgs
                    .filter { $0.indexValue() == offset }
                    .flatMap { $0.exprs.filter { !$0.is(IntegerLiteralExprSyntax.self) && !$0.isLiftToHeader } }
                let parsed = parseConstraints(from: matchingExprs)
                let paramName = param.name.text.unbackticked
                let paramLabel = parsed.labelOverride ?? paramName.camelCaseToWords()
                let paramTypeName = param.type.trimmedDescription
                let optionalFlag = isOptionalType(param.type)
                let isParamIgnored = caseIgnored || ignoredIndices.contains(offset)
                let omitsWhenDefault = optionalFlag || !(paramTypeName == "UUID" || paramTypeName == "Foundation.UUID")
                paramCodes.append(
                    renderFieldCode(
                        name: paramName,
                        label: paramLabel,
                        typeName: paramTypeName,
                        isOptional: optionalFlag,
                        isReadOnlyLet: false,
                        isFormUIIgnored: isParamIgnored,
                        omitsWhenDefault: omitsWhenDefault,
                        constraints: parsed,
                        resolvedType: schemaTargetTypeSyntax(param.type),
                        indent: "                        "
                    )
                )
            }
        }

        let paramsList = paramCodes.isEmpty ? "[]" : "[\n\(paramCodes.joined(separator: ",\n"))\n                    ]"
        return """
                    FormUISchema.EnumCase(
                        name: \(swiftStringLiteral(caseName)),
                        displayName: \(swiftStringLiteral(displayName)),
                        isFormUIIgnored: \(caseIgnored),
                        payloadEncoding: \(payloadEncoding),
                        parameters: \(paramsList)
                    )
        """
    }

    let casesList = casesCode.isEmpty ? "[]" : "[\n\(casesCode.joined(separator: ",\n"))\n            ]"
    let extHeader: SyntaxNodeString = addConformance
        ? "extension \(type.trimmed): FormUISchemaProviding"
        : "extension \(type.trimmed)"

    return try ExtensionDeclSyntax(extHeader) {
        DeclSyntax(
            """
            nonisolated \(raw: accessLevel)static var formUISchema: FormUISchema {
                FormUISchema(
                    typeName: \(raw: swiftStringLiteral(type.trimmedDescription)),
                    kind: .enumeration(firstCaseName: \(raw: firstCaseLiteral), cases: \(raw: casesList))
                )
            }
            """
        )
    }
}

// MARK: - Helpers

private func renderFieldCode(
    name: String,
    label: String,
    typeName: String,
    isOptional: Bool,
    isReadOnlyLet: Bool,
    isFormUIIgnored: Bool,
    omitsWhenDefault: Bool,
    constraints: ParsedConstraints,
    resolvedType: String,
    indent: String
) -> String {
    """
    \(indent)FormUISchema.Field(
    \(indent)    name: \(swiftStringLiteral(name)),
    \(indent)    label: \(swiftStringLiteral(label)),
    \(indent)    typeName: \(swiftStringLiteral(typeName)),
    \(indent)    isOptional: \(isOptional),
    \(indent)    isReadOnlyLet: \(isReadOnlyLet),
    \(indent)    isFormUIIgnored: \(isFormUIIgnored),
    \(indent)    omitsWhenDefault: \(omitsWhenDefault),
    \(indent)    constraints: \(constraints.renderCode(indent: indent)),
    \(indent)    resolveSchema: makeFormUISchemaResolver((\(resolvedType)).self)
    \(indent))
    """
}

private func extractConfigExprs(from attributes: AttributeListSyntax) -> [ExprSyntax] {
    attributes
        .compactMap { $0.as(AttributeSyntax.self) }
        .filter { $0.attributeName.as(IdentifierTypeSyntax.self)?.name.text == "FormUIConfig" }
        .flatMap { attr -> [ExprSyntax] in
            attr.arguments?.as(LabeledExprListSyntax.self)?.map { $0.expression } ?? []
        }
}

private func parseConstraints(from exprs: [ExprSyntax]) -> ParsedConstraints {
    var result = ParsedConstraints()
    for expr in exprs {
        guard let call = expr.as(FunctionCallExprSyntax.self),
              let memberName = call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text else {
            continue
        }
        switch memberName {
        case "label":
            if let arg = call.arguments.first?.expression, let text = extractStringLiteral(arg) {
                result.labelOverride = text
            }
        case "label2", "label3", "label4":
            if let tuple = call.arguments.first?.expression.as(TupleExprSyntax.self) {
                let labels = tuple.elements.compactMap { extractStringLiteral($0.expression) }
                if !labels.isEmpty {
                    result.componentLabels = labels
                }
            }
        case "stringOptions":
            if let arrayExpr = call.arguments.first?.expression.as(ArrayExprSyntax.self) {
                let options = arrayExpr.elements.compactMap { extractStringLiteral($0.expression) }
                if options.count == arrayExpr.elements.count {
                    result.stringOptions = options
                }
            }
        case "presentation":
            if let arg = call.arguments.first?.expression {
                applyPresentation(arg, to: &result)
            }
        default:
            break
        }
    }
    return result
}

private func applyPresentation(_ expr: ExprSyntax, to result: inout ParsedConstraints) {
    if let member = expr.as(MemberAccessExprSyntax.self) {
        switch member.declName.baseName.text {
        case "unitPoint":
            result.isUnitPoint = true
        case "textEditor":
            result.isMultilineText = true
        case "stepper":
            result.stepperStep = 1
        default:
            break
        }
        return
    }
    guard let call = expr.as(FunctionCallExprSyntax.self),
          let name = call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text else {
        return
    }
    switch name {
    case "slider":
        if let rangeExpr = call.arguments.first?.expression,
           let bounds = extractDoubleClosedRange(rangeExpr) {
            result.sliderRange = bounds
        }
    case "stepper":
        var step = 1
        for arg in call.arguments {
            if arg.label == nil, let intVal = extractIntLiteral(arg.expression) {
                step = intVal
            } else if arg.label?.text == "range", let rangeBounds = extractIntClosedRange(arg.expression) {
                result.stepperRange = rangeBounds
            }
        }
        result.stepperStep = step
    case "unitPoint":
        result.isUnitPoint = true
    case "textEditor":
        result.isMultilineText = true
    default:
        break
    }
}

private func extractStringLiteral(_ expr: ExprSyntax) -> String? {
    guard let literal = expr.as(StringLiteralExprSyntax.self),
          literal.openingQuote.tokenKind == .stringQuote else {
        return nil
    }
    var output = ""
    for segment in literal.segments {
        guard let stringSeg = segment.as(StringSegmentSyntax.self) else {
            return nil
        }
        output += stringSeg.content.text
    }
    return output
}

private func unwrapParens(_ expr: ExprSyntax) -> ExprSyntax {
    var current = expr
    while let tuple = current.as(TupleExprSyntax.self),
          tuple.elements.count == 1,
          let inner = tuple.elements.first,
          inner.label == nil {
        current = inner.expression
    }
    return current
}

private func extractDoubleLiteral(_ expr: ExprSyntax) -> Double? {
    let target = unwrapParens(expr)
    if let prefix = target.as(PrefixOperatorExprSyntax.self) {
        guard let inner = extractDoubleLiteral(prefix.expression) else { return nil }
        switch prefix.operator.text {
        case "-": return -inner
        case "+": return inner
        default: return nil
        }
    }
    if let intLit = target.as(IntegerLiteralExprSyntax.self) {
        return Double(intLit.literal.text.replacingOccurrences(of: "_", with: ""))
    }
    if let floatLit = target.as(FloatLiteralExprSyntax.self) {
        return Double(floatLit.literal.text.replacingOccurrences(of: "_", with: ""))
    }
    return nil
}

private func extractIntLiteral(_ expr: ExprSyntax) -> Int? {
    let target = unwrapParens(expr)
    if let prefix = target.as(PrefixOperatorExprSyntax.self) {
        guard let inner = extractIntLiteral(prefix.expression) else { return nil }
        switch prefix.operator.text {
        case "-": return -inner
        case "+": return inner
        default: return nil
        }
    }
    if let intLit = target.as(IntegerLiteralExprSyntax.self) {
        return Int(intLit.literal.text.replacingOccurrences(of: "_", with: ""))
    }
    return nil
}

private func splitClosedRange(_ expr: ExprSyntax) -> (ExprSyntax, ExprSyntax)? {
    if let infix = expr.as(InfixOperatorExprSyntax.self),
       infix.operator.as(BinaryOperatorExprSyntax.self)?.operator.text == "..." {
        return (infix.leftOperand, infix.rightOperand)
    }
    if let seq = expr.as(SequenceExprSyntax.self) {
        let elements = Array(seq.elements)
        if elements.count == 3,
           elements[1].as(BinaryOperatorExprSyntax.self)?.operator.text == "..." {
            return (elements[0], elements[2])
        }
    }
    return nil
}

private func extractDoubleClosedRange(_ expr: ExprSyntax) -> (Double, Double)? {
    guard let (lhs, rhs) = splitClosedRange(expr),
          let lo = extractDoubleLiteral(lhs),
          let hi = extractDoubleLiteral(rhs) else {
        return nil
    }
    return (lo, hi)
}

private func extractIntClosedRange(_ expr: ExprSyntax) -> (Int, Int)? {
    guard let (lhs, rhs) = splitClosedRange(expr),
          let lo = extractIntLiteral(lhs),
          let hi = extractIntLiteral(rhs) else {
        return nil
    }
    return (lo, hi)
}

private func isOptionalType(_ type: TypeSyntax) -> Bool {
    if type.is(OptionalTypeSyntax.self) || type.is(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
        return true
    }
    if let ident = type.as(IdentifierTypeSyntax.self), ident.name.text == "Optional" {
        return true
    }
    if let member = type.as(MemberTypeSyntax.self), member.name.text == "Optional" {
        return true
    }
    return false
}

private func schemaTargetTypeSyntax(_ type: TypeSyntax) -> String {
    if let iuo = type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
        return "\(iuo.wrappedType.trimmed)?"
    }
    return type.trimmedDescription
}

private func swiftStringLiteral(_ value: String) -> String {
    let escaped = value
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
        .replacingOccurrences(of: "\n", with: "\\n")
        .replacingOccurrences(of: "\r", with: "\\r")
        .replacingOccurrences(of: "\t", with: "\\t")
    return "\"\(escaped)\""
}
