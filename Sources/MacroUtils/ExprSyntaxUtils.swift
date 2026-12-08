//
//  ExprSyntaxUtils.swift
//  FormUI
//
//  Created by Jerry on 2025/8/13.
//

import SwiftSyntax
import SwiftSyntaxBuilder

extension ExprSyntax {
    
    public func intValue() -> Int? {
        if let syntax = self.as(IntegerLiteralExprSyntax.self) {
            return Int(syntax.literal.text)
        }
        return nil
    }
    
    public func inferType() -> TypeSyntax? {
        if let functionCall = self.as(FunctionCallExprSyntax.self) {
            if let calledExpr = functionCall.calledExpression.as(DeclReferenceExprSyntax.self) {
                return TypeSyntax(IdentifierTypeSyntax(name: .identifier(calledExpr.baseName.text)))
            }
            if let memberAccess = functionCall.calledExpression.as(MemberAccessExprSyntax.self),
               let base = memberAccess.base?.as(DeclReferenceExprSyntax.self) {
                return TypeSyntax(IdentifierTypeSyntax(name: .identifier(base.baseName.text)))
            }
        } else if let memberAccess = self.as(MemberAccessExprSyntax.self),
                  let base = memberAccess.base?.as(DeclReferenceExprSyntax.self) {
            return TypeSyntax(IdentifierTypeSyntax(name: .identifier(base.baseName.text)))
        } else if self.is(StringLiteralExprSyntax.self) {
            return TypeSyntax("String")
        } else if self.is(IntegerLiteralExprSyntax.self) {
            return TypeSyntax("Int")
        } else if self.is(FloatLiteralExprSyntax.self) {
            return TypeSyntax("Double")
        } else if self.is(BooleanLiteralExprSyntax.self) {
            return TypeSyntax("Bool")
        } else if let arrayExpr = self.as(ArrayExprSyntax.self),
                  let firstElement = arrayExpr.elements.first?.expression.inferType() {
            return TypeSyntax("[\(firstElement)]")
        }
        return nil
    }
    
    public var isLiftToHeader: Bool {
        if let memberAccess = self.as(MemberAccessExprSyntax.self) {
            return memberAccess.declName.baseName.text == "liftToHeader"
        }
        return false
    }
    
    public var isDividerBefore: Bool {
        if let memberAccess = self.as(MemberAccessExprSyntax.self) {
            return memberAccess.declName.baseName.text == "dividerBefore"
        }
        return false
    }
    
    public var visibilityPredicate: (keyPathExpr: String, negated: Bool)? {
        guard let call = self.as(FunctionCallExprSyntax.self),
              let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              let firstArg = call.arguments.first?.expression.trimmedDescription else {
            return nil
        }
        let name = member.declName.baseName.text
        let negated: Bool
        switch name {
        case "visibleWhen", "visibleWhenKeyPath":
            negated = false
        case "hiddenWhen", "hiddenWhenKeyPath":
            negated = true
        default:
            return nil
        }
        let normalizedKeyPath = firstArg.hasPrefix("\\.")
            ? "\\Self" + String(firstArg.dropFirst())
            : firstArg
        return (keyPathExpr: normalizedKeyPath, negated: negated)
    }
    
}
