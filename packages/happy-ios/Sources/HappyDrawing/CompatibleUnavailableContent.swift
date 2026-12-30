#if canImport(UIKit)
import ObjectiveC
import UIKit

/// Content for a screen that has nothing available to show. On iOS 17 and
/// later this uses UIKit's native unavailable-content presentation. iOS 16
/// gets the same image and text in a centered overlay.
@MainActor
public struct CompatibleUnavailableContent {
    public var image: UIImage?
    public var text: String?
    public var secondaryText: String?
    public var backgroundColor: UIColor?

    public init(image: UIImage? = nil, text: String? = nil, secondaryText: String? = nil, backgroundColor: UIColor? = nil) {
        self.image = image
        self.text = text
        self.secondaryText = secondaryText
        self.backgroundColor = backgroundColor
    }
}

@MainActor
public extension UIViewController {
    var compatibleUnavailableContent: CompatibleUnavailableContent? {
        if #available(iOS 17.0, *) {
            guard let configuration = contentUnavailableConfiguration as? UIContentUnavailableConfiguration else { return nil }
            return CompatibleUnavailableContent(
                image: configuration.image,
                text: configuration.text,
                secondaryText: configuration.secondaryText,
                backgroundColor: configuration.background.backgroundColor
            )
        }
        return (objc_getAssociatedObject(self, &CompatibleUnavailableAssociation.key) as? CompatibleUnavailableContentBox)?.content
    }

    /// Presents unavailable content while keeping its call sites usable on
    /// the app's iOS 16 deployment target.
    func setCompatibleUnavailableContent(_ content: CompatibleUnavailableContent?) {
        if #available(iOS 17.0, *) {
            if let content {
                var configuration = UIContentUnavailableConfiguration.empty()
                configuration.image = content.image
                configuration.text = content.text
                configuration.secondaryText = content.secondaryText
                configuration.background.backgroundColor = content.backgroundColor
                contentUnavailableConfiguration = configuration
            } else {
                contentUnavailableConfiguration = nil
            }
            return
        }

        if let content {
            objc_setAssociatedObject(self, &CompatibleUnavailableAssociation.key, CompatibleUnavailableContentBox(content), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            let overlay: CompatibleUnavailableContentView
            if let existing = objc_getAssociatedObject(self, &CompatibleUnavailableAssociation.overlayKey) as? CompatibleUnavailableContentView {
                overlay = existing
                overlay.apply(content)
            } else {
                overlay = CompatibleUnavailableContentView(content: content)
                objc_setAssociatedObject(self, &CompatibleUnavailableAssociation.overlayKey, overlay, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                view.addSubview(overlay)
            }
            overlay.frame = view.bounds
            overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        } else if let overlay = objc_getAssociatedObject(self, &CompatibleUnavailableAssociation.overlayKey) as? UIView {
            overlay.removeFromSuperview()
            objc_setAssociatedObject(self, &CompatibleUnavailableAssociation.overlayKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            objc_setAssociatedObject(self, &CompatibleUnavailableAssociation.key, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        } else {
            objc_setAssociatedObject(self, &CompatibleUnavailableAssociation.key, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }
}

@MainActor
private final class CompatibleUnavailableContentBox: NSObject {
    let content: CompatibleUnavailableContent
    init(_ content: CompatibleUnavailableContent) { self.content = content }
}

@MainActor
private final class CompatibleUnavailableContentView: UIView {
    private let imageView = UIImageView()
    private let textLabel = UILabel()
    private let secondaryLabel = UILabel()

    private(set) var content: CompatibleUnavailableContent

    init(content: CompatibleUnavailableContent) {
        self.content = content
        super.init(frame: .zero)
        isOpaque = false
        isUserInteractionEnabled = false
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .secondaryLabel
        textLabel.font = .preferredFont(forTextStyle: .headline)
        textLabel.textColor = .label
        textLabel.textAlignment = .center
        textLabel.numberOfLines = 0
        textLabel.adjustsFontForContentSizeCategory = true
        secondaryLabel.font = .preferredFont(forTextStyle: .subheadline)
        secondaryLabel.textColor = .secondaryLabel
        secondaryLabel.textAlignment = .center
        secondaryLabel.numberOfLines = 0
        secondaryLabel.adjustsFontForContentSizeCategory = true
        addSubview(imageView)
        addSubview(textLabel)
        addSubview(secondaryLabel)
        apply(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func apply(_ content: CompatibleUnavailableContent) {
        self.content = content
        accessibilityIdentifier = "happy-unavailable-content"
        imageView.image = content.image
        imageView.isHidden = content.image == nil
        textLabel.text = content.text
        textLabel.isHidden = content.text == nil
        secondaryLabel.text = content.secondaryText
        secondaryLabel.isHidden = content.secondaryText == nil
        backgroundColor = content.backgroundColor
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let contentWidth = max(0, bounds.width - 48)
        let imageSize: CGFloat = imageView.isHidden ? 0 : 40
        let textSize = textLabel.isHidden ? CGSize.zero : textLabel.sizeThatFits(CGSize(width: contentWidth, height: .greatestFiniteMagnitude))
        let secondarySize = secondaryLabel.isHidden ? CGSize.zero : secondaryLabel.sizeThatFits(CGSize(width: contentWidth, height: .greatestFiniteMagnitude))
        let spacingAfterImage: CGFloat = imageSize > 0 && (textSize.height > 0 || secondarySize.height > 0) ? 20 : 0
        let spacingBetweenText: CGFloat = textSize.height > 0 && secondarySize.height > 0 ? 8 : 0
        let totalHeight = imageSize + spacingAfterImage + textSize.height + spacingBetweenText + secondarySize.height
        var y = max(24, (bounds.height - totalHeight) / 2)

        if imageSize > 0 {
            imageView.frame = CGRect(x: (bounds.width - imageSize) / 2, y: y, width: imageSize, height: imageSize)
            y += imageSize + spacingAfterImage
        } else {
            imageView.frame = .zero
        }

        textLabel.frame = CGRect(x: 24, y: y, width: contentWidth, height: textSize.height)
        y += textSize.height + spacingBetweenText
        secondaryLabel.frame = CGRect(x: 24, y: y, width: contentWidth, height: secondarySize.height)
    }
}

private enum CompatibleUnavailableAssociation {
    nonisolated(unsafe) static var key: UInt8 = 0
    nonisolated(unsafe) static var overlayKey: UInt8 = 0
}
#endif
