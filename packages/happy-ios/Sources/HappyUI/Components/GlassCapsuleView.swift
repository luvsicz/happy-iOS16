#if canImport(UIKit)
import UIKit
import HappyDrawing

/// The system's Liquid Glass (`UIGlassEffect`) as a capsule, its ends round
/// at any size: what a chat's title sits on, as Telegram's does on iOS 26
/// (its `GlassBackgroundView` with the `.panel` tint): the regular glass,
/// a faint white over it, fainter in the dark. What it carries goes in
/// `contentView`. Interactive, it answers a finger as the bar's own
/// buttons do. Untinted, it is the bar's own buttons' glass. Reduce
/// Transparency and the like are the system's to apply.
final class GlassCapsuleView: UIVisualEffectView {
    private let interactive: Bool
    private let tinted: Bool
    private var fixedCornerRadius: CGFloat?

    init(interactive: Bool = false, tinted: Bool = true) {
        self.interactive = interactive
        self.tinted = tinted
        super.init(effect: nil)
        CompatibleVisualEffect.setCapsule(on: self)
        applyGlass()
        observeTraitCollectionChanges { (self: Self, _) in
            self.applyGlass()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let fixedCornerRadius {
            CompatibleVisualEffect.setCornerRadius(fixedCornerRadius, on: self)
        } else {
            CompatibleVisualEffect.setCapsule(on: self)
        }
    }

    func setCornerRadius(_ radius: CGFloat) {
        fixedCornerRadius = radius
        CompatibleVisualEffect.setCornerRadius(radius, on: self)
    }

    /// Telegram's panel tint: white at 10% in the light, 2.5% in the dark.
    private func applyGlass() {
        let tint = tinted ? UIColor(white: 1, alpha: traitCollection.userInterfaceStyle == .dark ? 0.025 : 0.1) : nil
        effect = CompatibleVisualEffect.glass(tintColor: tint, isInteractive: interactive)
    }
}
#endif
