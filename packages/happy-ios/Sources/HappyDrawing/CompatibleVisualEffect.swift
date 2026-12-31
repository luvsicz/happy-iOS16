#if canImport(UIKit)
import UIKit

/// Effects used by the UI that have a usable appearance before Liquid Glass.
@MainActor
public enum CompatibleVisualEffect {
    public enum GlassStyle: Equatable {
        case regular
        case clear
    }

    public static func glass(
        style: GlassStyle = .regular,
        tintColor: UIColor? = nil,
        isInteractive: Bool = false
    ) -> UIVisualEffect {
        if #available(iOS 26.0, *) {
            let effect = UIGlassEffect(style: style == .regular ? .regular : .clear)
            effect.tintColor = tintColor
            effect.isInteractive = isInteractive
            return effect
        }
        return UIBlurEffect(style: style == .regular ? .systemMaterial : .systemUltraThinMaterial)
    }

    public static func glassButtonConfiguration(prominent: Bool = false) -> UIButton.Configuration {
        if #available(iOS 26.0, *) {
            return prominent ? .prominentGlass() : .glass()
        }
        var configuration = UIButton.Configuration.filled()
        configuration.cornerStyle = .capsule
        configuration.baseBackgroundColor = prominent ? .tintColor : .secondarySystemFill
        return configuration
    }

    /// Applies the same rounded silhouette on old systems and on Liquid Glass.
    public static func setCornerRadius(_ radius: CGFloat, on view: UIView) {
        setCornerRadii(on: view, topLeft: radius, topRight: radius, bottomLeft: radius, bottomRight: radius)
    }

    public static func setCapsule(on view: UIView, maximumRadius: CGFloat? = nil) {
        if #available(iOS 26.0, *) {
            view.cornerConfiguration = maximumRadius.map { .capsule(maximumRadius: $0) } ?? .capsule()
            return
        }
        // A large layer radius is clamped to half the current bounds, which
        // also keeps capsules correct when UIKit lays the view out later.
        let radius = maximumRadius ?? max(view.bounds.height / 2, 1000)
        setCornerRadius(radius, on: view)
    }

    public static func setTopAndBottomCorners(on view: UIView, topRadius: CGFloat, bottomRadius: CGFloat) {
        if #available(iOS 26.0, *) {
            view.cornerConfiguration = .uniformEdges(
                topRadius: .fixed(Double(topRadius)),
                bottomRadius: .fixed(Double(bottomRadius))
            )
            return
        }
        setCornerRadii(on: view, topLeft: topRadius, topRight: topRadius, bottomLeft: bottomRadius, bottomRight: bottomRadius)
    }

    /// Applies independent corner radii on all supported iOS versions.
    public static func setCornerRadii(on view: UIView, topLeft: CGFloat, topRight: CGFloat, bottomLeft: CGFloat, bottomRight: CGFloat) {
        if #available(iOS 26.0, *) {
            if topLeft == topRight, topLeft == bottomLeft, topLeft == bottomRight {
                view.cornerConfiguration = .corners(radius: .fixed(Double(topLeft)))
                return
            }
            view.cornerConfiguration = .corners(
                topLeftRadius: .fixed(Double(topLeft)),
                topRightRadius: .fixed(Double(topRight)),
                bottomLeftRadius: .fixed(Double(bottomLeft)),
                bottomRightRadius: .fixed(Double(bottomRight))
            )
            return
        }
        view.layer.masksToBounds = true
        let width = max(0, view.bounds.width)
        let height = max(0, view.bounds.height)
        guard width > 0, height > 0 else { return }
        let tl = min(max(0, topLeft), min(width, height) / 2)
        let tr = min(max(0, topRight), min(width, height) / 2)
        let bl = min(max(0, bottomLeft), min(width, height) / 2)
        let br = min(max(0, bottomRight), min(width, height) / 2)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: tl, y: 0))
        path.addLine(to: CGPoint(x: width - tr, y: 0))
        path.addArc(withCenter: CGPoint(x: width - tr, y: tr), radius: tr, startAngle: -.pi / 2, endAngle: 0, clockwise: true)
        path.addLine(to: CGPoint(x: width, y: height - br))
        path.addArc(withCenter: CGPoint(x: width - br, y: height - br), radius: br, startAngle: 0, endAngle: .pi / 2, clockwise: true)
        path.addLine(to: CGPoint(x: bl, y: height))
        path.addArc(withCenter: CGPoint(x: bl, y: height - bl), radius: bl, startAngle: .pi / 2, endAngle: .pi, clockwise: true)
        path.addLine(to: CGPoint(x: 0, y: tl))
        path.addArc(withCenter: CGPoint(x: tl, y: tl), radius: tl, startAngle: .pi, endAngle: .pi * 1.5, clockwise: true)
        path.close()
        let mask = view.layer.mask as? CAShapeLayer ?? CAShapeLayer()
        mask.frame = view.bounds
        mask.path = path.cgPath
        view.layer.mask = mask
    }
}
#endif
