//
//  FormUIRegistry.swift
//  FormUI
//

import SwiftUI
import Foundation

public final class FormUIRegistry: @unchecked Sendable {
    
    public static let shared = FormUIRegistry()
    
    public struct CustomViewEntry {
        public let view: AnyView
        public let wrappedInContainer: Bool
    }
    
    private struct CustomViewRegistration {
        let factory: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView?
        let wrappedInContainer: Bool
    }
    
    private let lock = NSLock()
    private var customViewsByType: [ObjectIdentifier: CustomViewRegistration] = [:]
    private var customViewsByKeyPath: [AnyKeyPath: CustomViewRegistration] = [:]
    private var actionViewsByType: [ObjectIdentifier: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView?] = [:]
    private var actionViewsByKeyPath: [AnyKeyPath: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView?] = [:]
    
    private init() {}
    
    public func registerCustomView<V: CustomFormUIView>(
        _ viewType: V.Type,
        wrappedInContainer: Bool = true
    ) {
        let registration = CustomViewRegistration(
            factory: { anyBinding, _ in
                guard let binding = anyBinding as? Binding<V.Value> else {
                    return nil
                }
                return AnyView(V(binding))
            },
            wrappedInContainer: wrappedInContainer
        )
        lock.lock()
        customViewsByType[ObjectIdentifier(V.Value.self)] = registration
        lock.unlock()
    }
    
    public func registerCustomView<Root, V: CustomFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value>,
        wrappedInContainer: Bool = false
    ) {
        let registration = CustomViewRegistration(
            factory: { anyBinding, _ in
                guard let binding = anyBinding as? Binding<V.Value> else {
                    return nil
                }
                return AnyView(V(binding))
            },
            wrappedInContainer: wrappedInContainer
        )
        lock.lock()
        customViewsByKeyPath[keyPath] = registration
        lock.unlock()
    }
    
    public func registerCustomView<Root, V: CustomFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value?>,
        wrappedInContainer: Bool = false
    ) {
        let registration = CustomViewRegistration(
            factory: { anyBinding, _ in
                guard let binding = anyBinding as? Binding<V.Value> else {
                    return nil
                }
                return AnyView(V(binding))
            },
            wrappedInContainer: wrappedInContainer
        )
        lock.lock()
        customViewsByKeyPath[keyPath] = registration
        lock.unlock()
    }
    
    public func registerCustomView<V: ConfigurableFormUIView>(
        _ viewType: V.Type,
        wrappedInContainer: Bool = true
    ) {
        let registration = CustomViewRegistration(
            factory: { anyBinding, configs in
                guard let binding = anyBinding as? Binding<V.Value> else {
                    return nil
                }
                return AnyView(V(binding, configs: configs))
            },
            wrappedInContainer: wrappedInContainer
        )
        lock.lock()
        customViewsByType[ObjectIdentifier(V.Value.self)] = registration
        lock.unlock()
    }
    
    public func registerCustomView<Root, V: ConfigurableFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value>,
        wrappedInContainer: Bool = false
    ) {
        let registration = CustomViewRegistration(
            factory: { anyBinding, configs in
                guard let binding = anyBinding as? Binding<V.Value> else {
                    return nil
                }
                return AnyView(V(binding, configs: configs))
            },
            wrappedInContainer: wrappedInContainer
        )
        lock.lock()
        customViewsByKeyPath[keyPath] = registration
        lock.unlock()
    }
    
    public func registerCustomView<Root, V: ConfigurableFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value?>,
        wrappedInContainer: Bool = false
    ) {
        let registration = CustomViewRegistration(
            factory: { anyBinding, configs in
                guard let binding = anyBinding as? Binding<V.Value> else {
                    return nil
                }
                return AnyView(V(binding, configs: configs))
            },
            wrappedInContainer: wrappedInContainer
        )
        lock.lock()
        customViewsByKeyPath[keyPath] = registration
        lock.unlock()
    }
    
    public func registerActionView<V: CustomFormUIView>(_ viewType: V.Type) {
        let factory: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView? = { anyBinding, _ in
            guard let binding = anyBinding as? Binding<V.Value> else {
                return nil
            }
            return AnyView(V(binding))
        }
        lock.lock()
        actionViewsByType[ObjectIdentifier(V.Value.self)] = factory
        lock.unlock()
    }
    
    public func registerActionView<Root, V: CustomFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value>
    ) {
        let factory: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView? = { anyBinding, _ in
            guard let binding = anyBinding as? Binding<V.Value> else {
                return nil
            }
            return AnyView(V(binding))
        }
        lock.lock()
        actionViewsByKeyPath[keyPath] = factory
        lock.unlock()
    }
    
    public func registerActionView<Root, V: CustomFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value?>
    ) {
        let factory: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView? = { anyBinding, _ in
            guard let binding = anyBinding as? Binding<V.Value> else {
                return nil
            }
            return AnyView(V(binding))
        }
        lock.lock()
        actionViewsByKeyPath[keyPath] = factory
        lock.unlock()
    }
    
    public func registerActionView<V: ConfigurableFormUIView>(_ viewType: V.Type) {
        let factory: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView? = { anyBinding, configs in
            guard let binding = anyBinding as? Binding<V.Value> else {
                return nil
            }
            return AnyView(V(binding, configs: configs))
        }
        lock.lock()
        actionViewsByType[ObjectIdentifier(V.Value.self)] = factory
        lock.unlock()
    }
    
    public func registerActionView<Root, V: ConfigurableFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value>
    ) {
        let factory: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView? = { anyBinding, configs in
            guard let binding = anyBinding as? Binding<V.Value> else {
                return nil
            }
            return AnyView(V(binding, configs: configs))
        }
        lock.lock()
        actionViewsByKeyPath[keyPath] = factory
        lock.unlock()
    }
    
    public func registerActionView<Root, V: ConfigurableFormUIView>(
        _ viewType: V.Type,
        for keyPath: KeyPath<Root, V.Value?>
    ) {
        let factory: @MainActor @Sendable (Any, [FormUIConfig]) -> AnyView? = { anyBinding, configs in
            guard let binding = anyBinding as? Binding<V.Value> else {
                return nil
            }
            return AnyView(V(binding, configs: configs))
        }
        lock.lock()
        actionViewsByKeyPath[keyPath] = factory
        lock.unlock()
    }
    
    public func unregisterCustomView<Value>(for valueType: Value.Type) {
        lock.lock()
        customViewsByType.removeValue(forKey: ObjectIdentifier(valueType))
        lock.unlock()
    }
    
    public func unregisterCustomView<Root, Value>(for keyPath: KeyPath<Root, Value>) {
        lock.lock()
        customViewsByKeyPath.removeValue(forKey: keyPath)
        lock.unlock()
    }
    
    public func unregisterActionView<Value>(for valueType: Value.Type) {
        lock.lock()
        actionViewsByType.removeValue(forKey: ObjectIdentifier(valueType))
        lock.unlock()
    }
    
    public func unregisterActionView<Root, Value>(for keyPath: KeyPath<Root, Value>) {
        lock.lock()
        actionViewsByKeyPath.removeValue(forKey: keyPath)
        lock.unlock()
    }
    
    public func unregisterAll() {
        lock.lock()
        customViewsByType.removeAll()
        customViewsByKeyPath.removeAll()
        actionViewsByType.removeAll()
        actionViewsByKeyPath.removeAll()
        lock.unlock()
    }
    
    @MainActor
    public func customView<T>(for value: Binding<T>, keyPath: AnyKeyPath? = nil, configs: [FormUIConfig] = []) -> CustomViewEntry? {
        lock.lock()
        let keyPathReg = keyPath.flatMap { customViewsByKeyPath[$0] }
        let typeReg = customViewsByType[ObjectIdentifier(T.self)]
        lock.unlock()
        
        if let reg = keyPathReg, let view = reg.factory(value, configs) {
            return CustomViewEntry(view: view, wrappedInContainer: reg.wrappedInContainer)
        }
        if let reg = typeReg, let view = reg.factory(value, configs) {
            return CustomViewEntry(view: view, wrappedInContainer: reg.wrappedInContainer)
        }
        return nil
    }
    
    public func hasCustomView<T>(for valueType: T.Type, keyPath: AnyKeyPath? = nil) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if let keyPath, customViewsByKeyPath[keyPath] != nil {
            return true
        }
        return customViewsByType[ObjectIdentifier(valueType)] != nil
    }
    
    @MainActor
    public func actionView<T>(for value: Binding<T>, keyPath: AnyKeyPath? = nil, configs: [FormUIConfig] = []) -> AnyView? {
        lock.lock()
        let keyPathFactory = keyPath.flatMap { actionViewsByKeyPath[$0] }
        let typeFactory = actionViewsByType[ObjectIdentifier(T.self)]
        lock.unlock()
        
        if let factory = keyPathFactory, let view = factory(value, configs) {
            return view
        }
        if let factory = typeFactory, let view = factory(value, configs) {
            return view
        }
        return nil
    }
    
    public func hasActionView<T>(for valueType: T.Type, keyPath: AnyKeyPath? = nil) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if let keyPath, actionViewsByKeyPath[keyPath] != nil {
            return true
        }
        return actionViewsByType[ObjectIdentifier(valueType)] != nil
    }
}

public func FormUIRegisterCustomView<V: CustomFormUIView>(
    _ viewType: V.Type,
    wrappedInContainer: Bool = true
) {
    FormUIRegistry.shared.registerCustomView(viewType, wrappedInContainer: wrappedInContainer)
}

public func FormUIRegisterCustomView<Root, V: CustomFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value>,
    wrappedInContainer: Bool = false
) {
    FormUIRegistry.shared.registerCustomView(viewType, for: keyPath, wrappedInContainer: wrappedInContainer)
}

public func FormUIRegisterCustomView<Root, V: CustomFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value?>,
    wrappedInContainer: Bool = false
) {
    FormUIRegistry.shared.registerCustomView(viewType, for: keyPath, wrappedInContainer: wrappedInContainer)
}

public func FormUIRegisterCustomView<V: ConfigurableFormUIView>(
    _ viewType: V.Type,
    wrappedInContainer: Bool = true
) {
    FormUIRegistry.shared.registerCustomView(viewType, wrappedInContainer: wrappedInContainer)
}

public func FormUIRegisterCustomView<Root, V: ConfigurableFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value>,
    wrappedInContainer: Bool = false
) {
    FormUIRegistry.shared.registerCustomView(viewType, for: keyPath, wrappedInContainer: wrappedInContainer)
}

public func FormUIRegisterCustomView<Root, V: ConfigurableFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value?>,
    wrappedInContainer: Bool = false
) {
    FormUIRegistry.shared.registerCustomView(viewType, for: keyPath, wrappedInContainer: wrappedInContainer)
}

public func FormUIRegisterActionView<V: CustomFormUIView>(
    _ viewType: V.Type
) {
    FormUIRegistry.shared.registerActionView(viewType)
}

public func FormUIRegisterActionView<Root, V: CustomFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value>
) {
    FormUIRegistry.shared.registerActionView(viewType, for: keyPath)
}

public func FormUIRegisterActionView<Root, V: CustomFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value?>
) {
    FormUIRegistry.shared.registerActionView(viewType, for: keyPath)
}

public func FormUIRegisterActionView<V: ConfigurableFormUIView>(
    _ viewType: V.Type
) {
    FormUIRegistry.shared.registerActionView(viewType)
}

public func FormUIRegisterActionView<Root, V: ConfigurableFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value>
) {
    FormUIRegistry.shared.registerActionView(viewType, for: keyPath)
}

public func FormUIRegisterActionView<Root, V: ConfigurableFormUIView>(
    _ viewType: V.Type,
    for keyPath: KeyPath<Root, V.Value?>
) {
    FormUIRegistry.shared.registerActionView(viewType, for: keyPath)
}

public func FormUIUnregisterCustomView<Value>(for valueType: Value.Type) {
    FormUIRegistry.shared.unregisterCustomView(for: valueType)
}

public func FormUIUnregisterCustomView<Root, Value>(for keyPath: KeyPath<Root, Value>) {
    FormUIRegistry.shared.unregisterCustomView(for: keyPath)
}

public func FormUIUnregisterActionView<Value>(for valueType: Value.Type) {
    FormUIRegistry.shared.unregisterActionView(for: valueType)
}

public func FormUIUnregisterActionView<Root, Value>(for keyPath: KeyPath<Root, Value>) {
    FormUIRegistry.shared.unregisterActionView(for: keyPath)
}

public func FormUIUnregisterAllCustomViews() {
    FormUIRegistry.shared.unregisterAll()
}

public struct FormUICustomViewContainer<T: FormUIProviding, DefaultContent: View>: View {
    
    private let value: Binding<T>
    private let level: Int
    private let configs: [FormUIConfig]
    private let defaultContent: () -> DefaultContent
    
    public init(
        _ value: Binding<T>,
        level: Int,
        configs: [FormUIConfig],
        @ContentBuilder defaultContent: @escaping () -> DefaultContent
    ) {
        self.value = value
        self.level = level
        self.configs = configs
        self.defaultContent = defaultContent
    }
    
    public var body: some View {
        if let entry = FormUIRegistry.shared.customView(for: value, keyPath: configs.keyPath, configs: configs) {
            if entry.wrappedInContainer {
                GroupContainer(value, configs: configs, level: level) {
                    entry.view
                }
            } else {
                entry.view
            }
        } else {
            defaultContent()
        }
    }
}
