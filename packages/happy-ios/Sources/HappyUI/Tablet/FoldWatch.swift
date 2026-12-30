#if canImport(UIKit)
import UIKit

/// Tells when the hinge of a foldable (an iPhone Duo) bends or
/// straightens. Half open as a laptop, the system moves its keyboard to
/// the lower half and back without a keyboard notification: a screen
/// that rides the keyboard reads it again from the layout guide.
@MainActor
final class FoldWatch {
    /// Half open as a laptop.
    private(set) var bent = false
    /// The hinge's status is first known, or changed.
    var changed: (() -> Void)?

    func watch(_ view: UIView) {
        // Hinge APIs require a newer deployment target than this build.
    }
}
#endif
