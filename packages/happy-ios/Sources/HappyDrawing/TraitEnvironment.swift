#if canImport(UIKit)
import HappyLayout
import ObjectiveC
import UIKit

@MainActor
private final class HappyViewTraitState: NSObject {
    var followsTextSize: Bool?
    var preferredContentSizeCategory: UIContentSizeCategory?
    var hasThemeOverride = false
    var theme: CustomTheme?
    var sidebarColumn: Bool?
}

@MainActor
private enum HappyViewTraitStates {
    private static var key: UInt8 = 0

    static func get(_ object: NSObject, create: Bool) -> HappyViewTraitState? {
        if let state = objc_getAssociatedObject(object, &key) as? HappyViewTraitState {
            return state
        }
        guard create else { return nil }
        let state = HappyViewTraitState()
        objc_setAssociatedObject(object, &key, state, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return state
    }
}

@MainActor
public extension UIView {
    /// Whether this view's text follows the system's content size category.
    /// An unset value inherits from its parent view.
    var happyFollowsTextSize: Bool {
        get { HappyViewTraitStates.get(self, create: false)?.followsTextSize ?? superview?.happyFollowsTextSize ?? false }
        set {
            let old = happyFollowsTextSize
            HappyViewTraitStates.get(self, create: true)?.followsTextSize = newValue
            if old != newValue { TraitCollectionObserver.notifyTree(from: self) }
        }
    }

    /// A content size override for custom labels in this view subtree.
    var happyPreferredContentSizeCategory: UIContentSizeCategory {
        get {
            HappyViewTraitStates.get(self, create: false)?.preferredContentSizeCategory
                ?? superview?.happyPreferredContentSizeCategory
                ?? traitCollection.preferredContentSizeCategory
        }
        set {
            let old = happyPreferredContentSizeCategory
            HappyViewTraitStates.get(self, create: true)?.preferredContentSizeCategory = newValue
            if old != newValue { TraitCollectionObserver.notifyTree(from: self) }
        }
    }

    /// The app's theme, inherited through the view tree.
    var happyTheme: CustomTheme? {
        get {
            if let state = HappyViewTraitStates.get(self, create: false), state.hasThemeOverride { return state.theme }
            if let superview { return superview.happyTheme }
            return ActiveTheme.current
        }
        set {
            let state = HappyViewTraitStates.get(self, create: true)
            state?.hasThemeOverride = true
            state?.theme = newValue
            TraitCollectionObserver.notifyTree(from: self)
        }
    }

    /// True when this view is inside the tablet shell's home sidebar.
    var happyIsSidebarColumn: Bool {
        get { HappyViewTraitStates.get(self, create: false)?.sidebarColumn ?? superview?.happyIsSidebarColumn ?? false }
        set {
            let old = happyIsSidebarColumn
            HappyViewTraitStates.get(self, create: true)?.sidebarColumn = newValue
            if old != newValue { TraitCollectionObserver.notifyTree(from: self) }
        }
    }

    /// Text sizing for custom layout and drawing in this view.
    var happyTextEnvironment: TextEnvironment? {
        guard happyFollowsTextSize else { return nil }
        return TextEnvironment(category: happyPreferredContentSizeCategory, displayScale: traitCollection.displayScale)
    }

    /// Text sizing used by off-main measurement, with the designed size on
    /// views that do not opt in to Dynamic Type.
    var measuredTextEnvironment: TextEnvironment {
        var environment = TextEnvironment(traitCollection)
        if happyFollowsTextSize {
            environment.scale = TextScale(TextSizeCategory(happyPreferredContentSizeCategory))
        } else {
            environment.scale = .standard
        }
        return environment
    }
}

@MainActor
public extension UIViewController {
    /// Enables system text scaling for this screen and its view subtree.
    func followsTextSize() {
        view.happyFollowsTextSize = true
        TraitCollectionObserver.changed(self, previous: traitCollection)
    }

    var happyFollowsTextSize: Bool {
        get { viewIfLoaded?.happyFollowsTextSize ?? false }
        set {
            view.happyFollowsTextSize = newValue
            TraitCollectionObserver.changed(self, previous: traitCollection)
        }
    }

    var happyPreferredContentSizeCategory: UIContentSizeCategory {
        get { viewIfLoaded?.happyPreferredContentSizeCategory ?? traitCollection.preferredContentSizeCategory }
        set {
            view.happyPreferredContentSizeCategory = newValue
            TraitCollectionObserver.changed(self, previous: traitCollection)
        }
    }

    var happyTheme: CustomTheme? {
        get {
            if let view = viewIfLoaded { return view.happyTheme }
            return ActiveTheme.current
        }
        set {
            view.happyTheme = newValue
            TraitCollectionObserver.changed(self, previous: traitCollection)
        }
    }

    var happyIsSidebarColumn: Bool {
        get { viewIfLoaded?.happyIsSidebarColumn ?? false }
        set {
            view.happyIsSidebarColumn = newValue
            TraitCollectionObserver.changed(self, previous: traitCollection)
        }
    }

    var happyTextEnvironment: TextEnvironment? { viewIfLoaded?.happyTextEnvironment }

    var measuredTextEnvironment: TextEnvironment {
        viewIfLoaded?.measuredTextEnvironment ?? TextEnvironment(traitCollection)
    }
}
#endif
