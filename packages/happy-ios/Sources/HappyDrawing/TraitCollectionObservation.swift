#if canImport(UIKit)
import ObjectiveC
import UIKit

/// A cancellable observation of changes to a view's inherited traits.
///
/// UIKit's trait registration API was introduced in iOS 17. This small
/// observation layer keeps the same call-site shape on earlier releases by
/// forwarding `traitCollectionDidChange(_:)` to registered closures.
@MainActor
public final class TraitCollectionObservation {
    private weak var object: NSObject?
    fileprivate let identifier: UUID

    fileprivate init(object: NSObject, identifier: UUID) {
        self.object = object
        self.identifier = identifier
    }

    public func cancel() {
        guard let object else { return }
        self.object = nil
        TraitCollectionObserver.remove(identifier, from: object)
    }
}

@MainActor
public extension UIView {
    /// Calls `changed` when any inherited trait changes. UIKit 17's typed
    /// registration can filter individual traits; UIKit 16 calls the same
    /// lightweight refresh handlers for any trait collection change.
    @discardableResult
    func observeTraitCollectionChanges<Observed: UIView>(
        _ changed: @escaping @MainActor (Observed, UITraitCollection) -> Void
    ) -> TraitCollectionObservation {
        TraitCollectionObserver.observe(self) { [weak self] previous in
            guard let self, let observed = self as? Observed else { return }
            changed(observed, previous)
        }
    }
}

@MainActor
public extension UIViewController {
    /// Calls `changed` when the controller's inherited traits change.
    @discardableResult
    func observeTraitCollectionChanges<Observed: UIViewController>(
        _ changed: @escaping @MainActor (Observed, UITraitCollection) -> Void
    ) -> TraitCollectionObservation {
        TraitCollectionObserver.observe(self) { [weak self] previous in
            guard let self, let observed = self as? Observed else { return }
            changed(observed, previous)
        }
    }
}

@MainActor
private final class TraitCollectionObserverStore: NSObject {
    var handlers: [UUID: @MainActor (UITraitCollection) -> Void] = [:]
}

@MainActor
enum TraitCollectionObserver {
    private static var installed = false
    private static var storeKey: UInt8 = 0

    static func observe(
        _ object: NSObject,
        changed: @escaping @MainActor (UITraitCollection) -> Void
    ) -> TraitCollectionObservation {
        installIfNeeded()
        let identifier = UUID()
        store(for: object, create: true)?.handlers[identifier] = changed
        return TraitCollectionObservation(object: object, identifier: identifier)
    }

    static func remove(_ identifier: UUID, from object: NSObject) {
        guard let store = store(for: object, create: false) else { return }
        store.handlers[identifier] = nil
        if store.handlers.isEmpty {
            objc_setAssociatedObject(object, &storeKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }

    static func changed(_ object: NSObject, previous: UITraitCollection?) {
        guard let store = store(for: object, create: false) else { return }
        let current = previous ?? traits(of: object)
        for handler in Array(store.handlers.values) {
            handler(current)
        }
    }

    static func notifyTree(from object: NSObject) {
        var visited = Set<ObjectIdentifier>()
        notifyTree(from: object, visited: &visited)
    }

    private static func notifyTree(from object: NSObject, visited: inout Set<ObjectIdentifier>) {
        guard visited.insert(ObjectIdentifier(object)).inserted else { return }
        changed(object, previous: traits(of: object))
        if let controller = object as? UIViewController {
            if controller.isViewLoaded { notifyTree(from: controller.view, visited: &visited) }
            for child in controller.children { notifyTree(from: child, visited: &visited) }
        } else if let view = object as? UIView {
            if let window = view as? UIWindow, let root = window.rootViewController {
                notifyTree(from: root, visited: &visited)
            }
            for child in view.subviews { notifyTree(from: child, visited: &visited) }
        }
    }

    private static func store(for object: NSObject, create: Bool) -> TraitCollectionObserverStore? {
        if let store = objc_getAssociatedObject(object, &storeKey) as? TraitCollectionObserverStore {
            return store
        }
        guard create else { return nil }
        let store = TraitCollectionObserverStore()
        objc_setAssociatedObject(object, &storeKey, store, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return store
    }

    private static func traits(of object: NSObject) -> UITraitCollection {
        if let view = object as? UIView { return view.traitCollection }
        if let controller = object as? UIViewController { return controller.traitCollection }
        return .current
    }

    private static func installIfNeeded() {
        guard !installed else { return }
        installed = true
        exchange(UIView.self,
                 original: #selector(UIView.traitCollectionDidChange(_:)),
                 replacement: #selector(UIView.happyTraitCollectionDidChange(_:)))
        exchange(UIViewController.self,
                 original: #selector(UIViewController.traitCollectionDidChange(_:)),
                 replacement: #selector(UIViewController.happyTraitCollectionDidChange(_:)))
    }

    private static func exchange(_ type: AnyClass, original: Selector, replacement: Selector) {
        guard let originalMethod = class_getInstanceMethod(type, original),
              let replacementMethod = class_getInstanceMethod(type, replacement) else { return }
        let added = class_addMethod(type, original,
                                    method_getImplementation(replacementMethod),
                                    method_getTypeEncoding(replacementMethod))
        if added {
            class_replaceMethod(type, replacement,
                                method_getImplementation(originalMethod),
                                method_getTypeEncoding(originalMethod))
        } else {
            method_exchangeImplementations(originalMethod, replacementMethod)
        }
    }
}

@MainActor
private extension UIView {
    @objc dynamic func happyTraitCollectionDidChange(_ previous: UITraitCollection?) {
        happyTraitCollectionDidChange(previous)
        TraitCollectionObserver.changed(self, previous: previous)
    }
}

@MainActor
private extension UIViewController {
    @objc dynamic func happyTraitCollectionDidChange(_ previous: UITraitCollection?) {
        happyTraitCollectionDidChange(previous)
        TraitCollectionObserver.changed(self, previous: previous)
    }
}
#endif
