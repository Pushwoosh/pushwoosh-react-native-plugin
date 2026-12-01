import UIKit
import PushwooshCore
import PushwooshInboxKit

/// Builds and presents the InboxKit inbox from the style dictionary passed to `presentInboxUI`,
/// and reports taps on its messages and buttons.
@objc(PWPluginInboxPresenter)
public final class PWPluginInboxPresenter: NSObject {

    /// The tapped message and, for a tap on one of its buttons, the button as `buttonDictionary` returns it.
    public typealias MessageTap = (PWInboxMessageProtocol, [String: Any]?) -> Void

    private let onMessageTap: MessageTap
    private weak var inboxController: UIViewController?
    private var handleMessageTap = false

    @objc public init(onMessageTap: @escaping MessageTap) {
        self.onMessageTap = onMessageTap
        super.init()
    }

    /// Presents the inbox modally in a navigation controller with a close button. Without a view
    /// controller to present from, or while the inbox it showed is still on screen, it logs and does nothing.
    @objc public func present(style: [String: Any],
                              color: @escaping (Any) -> UIColor?,
                              image: @escaping (Any) -> UIImage?,
                              from presenter: UIViewController?) {
        guard let presenter = presenter else {
            NSLog("[Pushwoosh][presentInboxUI] Error: no view controller to present from")
            return
        }
        guard inboxController?.presentingViewController == nil else {
            NSLog("[Pushwoosh][presentInboxUI] Inbox is already shown")
            return
        }
        handleMessageTap = style["handleMessageTap"] as? Bool ?? false

        let attributes = Self.attributes(from: style, color: color, image: image)
        let controller = PushwooshInboxKitViewController(attributes: attributes)
        controller.delegate = self
        controller.navigationItem.title = style["barTitle"] as? String ?? "Inbox"

        let navigation = UINavigationController(rootViewController: controller)
        controller.navigationItem.rightBarButtonItem =
            Self.closeItem(accent: style["barAccentColor"].flatMap(color), closing: navigation)
        if !attributes.enableDarkTheme {
            navigation.overrideUserInterfaceStyle = .light
        }
        Self.applyBarStyle(style, color: color, to: navigation.navigationBar)
        presenter.present(navigation, animated: true)
        inboxController = navigation
    }

    /// Dismisses the inbox this presenter showed, if it is still on screen.
    @objc public func close() {
        inboxController?.dismiss(animated: true)
    }

    /// The `tappedButton` JS gets: `title`, `action`, and `url` or `payload` where the action has one.
    public static func buttonDictionary(_ button: PushwooshInboxButton) -> [String: Any] {
        var dictionary: [String: Any] = ["title": button.title]
        switch button.action {
        case .openURL(let url):
            dictionary["action"] = "openURL"
            dictionary["url"] = url.absoluteString
        case .dismiss:
            dictionary["action"] = "dismiss"
        case .markRead:
            dictionary["action"] = "markRead"
        case .custom(let payload):
            dictionary["action"] = "custom"
            dictionary["payload"] = payload
        @unknown default:
            break
        }
        return dictionary
    }

    /// Style keys of the legacy inbox that set fixed colors of the message cards, `backgroundColor` also of
    /// the page behind them; they were picked for the always-light inbox, so any of them keeps the InboxKit inbox light.
    public static let legacyCardColorKeys = ["backgroundColor", "titleColor", "descriptionColor", "dateColor", "defaultTextColor"]

    /// Maps the JavaScript inbox style to InboxKit attributes. `color` and `image` convert the
    /// bridged values (`processColor` numbers, `Image.resolveAssetSource` objects); a value they
    /// cannot convert, or one of the wrong type, leaves the InboxKit default in place.
    public static func attributes(from style: [String: Any],
                                  color: (Any) -> UIColor?,
                                  image: (Any) -> UIImage?) -> PushwooshInboxKitAttributes {
        var attributes = PushwooshInboxKitAttributes()
        func colorValue(_ key: String) -> UIColor? { style[key].flatMap(color) }
        func imageValue(_ key: String) -> UIImage? { style[key].flatMap(image) }
        func flag(_ key: String) -> Bool? { style[key] as? Bool }

        if let format = style["dateFormat"] as? String {
            let formatter = DateFormatter()
            formatter.dateFormat = format
            attributes.style.dateFormatter = { formatter.string(from: $0) }
        }
        if let text = style["listEmptyMessage"] as? String { attributes.emptyMessage = text }
        if let text = style["listErrorMessage"] as? String { attributes.errorMessage = text }
        if let icon = imageValue("defaultImageIcon") { attributes.style.imagePlaceholder = icon }
        if let c = colorValue("accentColor") { attributes.style.unreadBadgeColor = c }
        if let c = colorValue("backgroundColor") {
            attributes.style.backgroundColor = c
            attributes.style.pageBackgroundColor = c
        }

        let defaultText = colorValue("defaultTextColor")
        if let c = colorValue("titleColor") ?? defaultText {
            attributes.style.titleColorUnread = c
            attributes.style.titleColorRead = c
        }
        if let c = colorValue("descriptionColor") ?? defaultText {
            attributes.style.bodyColorUnread = c
            attributes.style.bodyColorRead = c
        }
        if let c = colorValue("dateColor") { attributes.style.dateColor = c }

        if let v = flag("swipeToDeleteEnabled") { attributes.swipeToDeleteEnabled = v }
        if let v = flag("automaticReadOnDisplay") { attributes.automaticReadOnDisplay = v }
        if let v = flag("automaticReadOnDisappear") { attributes.automaticReadOnDisappear = v }
        if let v = flag("pinningEnabled") { attributes.pinningEnabled = v }
        if let v = flag("pinIndicatorVisible") { attributes.pinIndicatorVisible = v }
        if let v = flag("inlineButtonsEnabled") { attributes.inlineButtonsEnabled = v }

        if let explicit = flag("enableDarkTheme") {
            attributes.enableDarkTheme = explicit
        } else if legacyCardColorKeys.contains(where: { colorValue($0) != nil }) {
            attributes.enableDarkTheme = false
        }

        if let c = colorValue("pinIndicatorColor") { attributes.style.pinIndicatorColor = c }
        if let icon = imageValue("pinIndicatorImage") { attributes.style.pinIndicatorImage = icon }
        if let c = colorValue("buttonTextColor") { attributes.style.buttonTextColor = c }
        if let c = colorValue("buttonBackgroundColor") { attributes.style.buttonBackgroundColor = c }
        if let size = style["buttonFontSize"] as? Double {
            attributes.style.buttonFont = attributes.style.buttonFont.withSize(CGFloat(size))
        }
        if let radius = style["buttonCornerRadius"] as? Double {
            attributes.style.buttonCornerRadius = CGFloat(radius)
        }
        return attributes
    }

    /// The close button: a cross in the accent color when there is one, since the system close glyph
    /// ignores tint, and the system close item otherwise. It holds the navigation controller rather than
    /// the presenter, which a JS bundle reload releases while the inbox stays on screen.
    private static func closeItem(accent: UIColor?, closing navigation: UINavigationController) -> UIBarButtonItem {
        let dismiss = UIAction { [weak navigation] _ in navigation?.dismiss(animated: true) }
        guard let accent = accent else {
            return UIBarButtonItem(systemItem: .close, primaryAction: dismiss)
        }
        let item = UIBarButtonItem(image: UIImage(systemName: "xmark"), primaryAction: dismiss)
        item.tintColor = accent
        return item
    }

    private static func applyBarStyle(_ style: [String: Any], color: (Any) -> UIColor?, to bar: UINavigationBar) {
        if let accent = style["barAccentColor"].flatMap(color) {
            bar.tintColor = accent
        }
        let background = style["barBackgroundColor"].flatMap(color)
        let text = style["barTextColor"].flatMap(color)
        guard background != nil || text != nil else { return }

        let standard = UINavigationBarAppearance()
        let scrollEdge = UINavigationBarAppearance()
        if let background = background {
            standard.configureWithOpaqueBackground()
            standard.backgroundColor = background
            scrollEdge.configureWithOpaqueBackground()
            scrollEdge.backgroundColor = background
        } else {
            standard.configureWithDefaultBackground()
            scrollEdge.configureWithTransparentBackground()
        }
        if let text = text {
            standard.titleTextAttributes = [.foregroundColor: text]
            scrollEdge.titleTextAttributes = [.foregroundColor: text]
        }
        bar.standardAppearance = standard
        bar.compactAppearance = standard
        bar.scrollEdgeAppearance = scrollEdge
    }
}

extension PWPluginInboxPresenter: PushwooshInboxKitDelegate {
    public func inboxKit(_ vc: PushwooshInboxKitViewController, didSelect message: PWInboxMessageProtocol) -> Bool {
        onMessageTap(message, nil)
        if !handleMessageTap && message.type == .deeplink {
            close()
        }
        return !handleMessageTap
    }

    public func inboxKit(_ vc: PushwooshInboxKitViewController,
                         didTapButton button: PushwooshInboxButton,
                         onMessage message: PWInboxMessageProtocol) -> Bool {
        onMessageTap(message, Self.buttonDictionary(button))
        if !handleMessageTap && message.type == .deeplink, case .openURL = button.action {
            // InboxKit runs the message's deep link instead of the button URL here.
            close()
        }
        return !handleMessageTap
    }
}
