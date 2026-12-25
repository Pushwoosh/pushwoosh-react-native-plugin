import PushwooshCore
import PushwooshInboxKit
import UIKit
import XCTest
import pushwoosh_react_native_plugin

final class PWPluginInboxPresenterTests: XCTestCase {
    let red = UIColor.red
    let green = UIColor.green

    func attributes(_ style: [String: Any]) -> PushwooshInboxKitAttributes {
        PWPluginInboxPresenter.attributes(from: style, color: { $0 as? UIColor }, image: { $0 as? UIImage })
    }

    // Verifies that an empty style leaves every InboxKit default in place.
    func testEmptyStyleKeepsInboxKitDefaults() {
        let a = attributes([:])
        let d = PushwooshInboxKitAttributes()
        XCTAssertEqual(a.enableDarkTheme, d.enableDarkTheme)
        XCTAssertEqual(a.swipeToDeleteEnabled, d.swipeToDeleteEnabled)
        XCTAssertEqual(a.automaticReadOnDisplay, d.automaticReadOnDisplay)
        XCTAssertEqual(a.emptyMessage, d.emptyMessage)
        XCTAssertEqual(a.style.backgroundColor, d.style.backgroundColor)
    }

    // Verifies that dateFormat formats the dates shown on the cards.
    func testDateFormatFormatsCardDates() {
        let a = attributes(["dateFormat": "dd.MM.yyyy"])
        var c = DateComponents()
        c.year = 2026
        c.month = 1
        c.day = 2
        c.hour = 12
        XCTAssertEqual(a.style.dateFormatter(Calendar.current.date(from: c)!), "02.01.2026")
    }

    // Verifies that the list messages become the empty and error texts.
    func testListMessagesMapToEmptyAndErrorTexts() {
        let a = attributes(["listEmptyMessage": "Nothing", "listErrorMessage": "Oops"])
        XCTAssertEqual(a.emptyMessage, "Nothing")
        XCTAssertEqual(a.errorMessage, "Oops")
    }

    // Verifies that accentColor paints the unread mark.
    func testAccentColorPaintsTheUnreadMark() {
        XCTAssertEqual(attributes(["accentColor": red]).style.unreadBadgeColor, red)
    }

    // Verifies that card colors reach both the read and unread variants.
    func testCardColorsMapToReadAndUnreadVariants() {
        let a = attributes(["titleColor": red, "descriptionColor": green,
                            "dateColor": UIColor.blue, "backgroundColor": UIColor.yellow])
        XCTAssertEqual(a.style.titleColorUnread, red)
        XCTAssertEqual(a.style.titleColorRead, red)
        XCTAssertEqual(a.style.bodyColorUnread, green)
        XCTAssertEqual(a.style.bodyColorRead, green)
        XCTAssertEqual(a.style.dateColor, UIColor.blue)
        XCTAssertEqual(a.style.backgroundColor, UIColor.yellow)
    }

    // Verifies that backgroundColor paints the whole Inbox screen, not only the cards, as the legacy Inbox did.
    func testBackgroundColorPaintsTheWholeScreen() {
        let controller = PushwooshInboxKitViewController(
            attributes: attributes(["backgroundColor": UIColor.black, "titleColor": UIColor.white]))
        controller.loadViewIfNeeded()
        XCTAssertEqual(controller.view.backgroundColor, UIColor.black)
    }

    // Verifies that defaultTextColor fills the title and body when they have no own color.
    func testDefaultTextColorFillsTitleAndBodyWithoutOwnColors() {
        let a = attributes(["defaultTextColor": green])
        XCTAssertEqual(a.style.titleColorUnread, green)
        XCTAssertEqual(a.style.titleColorRead, green)
        XCTAssertEqual(a.style.bodyColorUnread, green)
        XCTAssertEqual(a.style.bodyColorRead, green)
    }

    // Verifies that titleColor wins over defaultTextColor for the title only.
    func testOwnTitleColorWinsOverDefaultTextColor() {
        let a = attributes(["titleColor": red, "defaultTextColor": green])
        XCTAssertEqual(a.style.titleColorUnread, red)
        XCTAssertEqual(a.style.bodyColorUnread, green)
    }

    // Verifies that defaultImageIcon becomes the image placeholder.
    func testDefaultImageIconBecomesThePlaceholder() {
        let icon = UIImage()
        XCTAssertTrue(attributes(["defaultImageIcon": icon]).style.imagePlaceholder === icon)
    }

    // Verifies that the Android-only read colors do not affect iOS.
    func testReadColorsAreIgnoredOnIOS() {
        let a = attributes(["readTitleColor": red])
        XCTAssertEqual(a.style.titleColorRead, PushwooshInboxKitAttributes().style.titleColorRead)
    }

    // Verifies that keys without an InboxKit analog leave the defaults.
    func testKeysWithoutAnalogLeaveDefaults() {
        let a = attributes(["unreadImage": UIImage(), "highlightColor": red, "dividerColor": red,
                            "listEmptyImage": UIImage(), "listErrorImage": UIImage()])
        let d = PushwooshInboxKitAttributes()
        XCTAssertEqual(a.style.separatorColor, d.style.separatorColor)
        XCTAssertEqual(a.emptyMessage, d.emptyMessage)
        XCTAssertEqual(a.errorMessage, d.errorMessage)
        XCTAssertEqual(a.style.unreadBadgeColor, d.style.unreadBadgeColor)
    }

    // Verifies that every boolean key reaches its attribute.
    func testEveryNewBooleanReachesItsAttribute() {
        let keys = ["swipeToDeleteEnabled", "automaticReadOnDisplay", "automaticReadOnDisappear",
                    "pinningEnabled", "pinIndicatorVisible", "inlineButtonsEnabled"]
        var style: [String: Any] = [:]
        keys.forEach { style[$0] = false }
        let a = attributes(style)
        XCTAssertFalse(a.swipeToDeleteEnabled)
        XCTAssertFalse(a.automaticReadOnDisplay)
        XCTAssertFalse(a.automaticReadOnDisappear)
        XCTAssertFalse(a.pinningEnabled)
        XCTAssertFalse(a.pinIndicatorVisible)
        XCTAssertFalse(a.inlineButtonsEnabled)
    }

    // Verifies that the pin and button style keys reach the style; numbers arrive as NSNumber from the bridge.
    func testPinAndButtonStyleKeysReachTheStyle() {
        let pin = UIImage()
        let a = attributes(["pinIndicatorColor": red, "pinIndicatorImage": pin,
                            "buttonTextColor": green, "buttonBackgroundColor": UIColor.blue,
                            "buttonFontSize": NSNumber(value: 18), "buttonCornerRadius": NSNumber(value: 4)])
        XCTAssertEqual(a.style.pinIndicatorColor, red)
        XCTAssertTrue(a.style.pinIndicatorImage === pin)
        XCTAssertEqual(a.style.buttonTextColor, green)
        XCTAssertEqual(a.style.buttonBackgroundColor, UIColor.blue)
        XCTAssertEqual(a.style.buttonFont.pointSize, 18)
        XCTAssertEqual(a.style.buttonCornerRadius, 4)
    }

    // Verifies that without a style the inbox follows the system theme.
    func testNoStyleFollowsTheSystemTheme() {
        XCTAssertTrue(attributes([:]).enableDarkTheme)
    }

    // Verifies that each legacy card color alone keeps the inbox light.
    func testALegacyCardColorKeepsTheInboxLight() {
        XCTAssertEqual(Set(PWPluginInboxPresenter.legacyCardColorKeys),
                       ["backgroundColor", "titleColor", "descriptionColor", "dateColor", "defaultTextColor"])
        for key in PWPluginInboxPresenter.legacyCardColorKeys {
            XCTAssertFalse(attributes([key: red]).enableDarkTheme, key)
        }
    }

    // Verifies that accentColor alone does not change the theme.
    func testAccentColorAloneDoesNotChangeTheTheme() {
        XCTAssertTrue(attributes(["accentColor": red]).enableDarkTheme)
    }

    // Verifies that an explicit enableDarkTheme wins over the legacy colors.
    func testExplicitDarkThemeWinsOverLegacyColors() {
        XCTAssertTrue(attributes(["backgroundColor": red, "enableDarkTheme": true]).enableDarkTheme)
        XCTAssertFalse(attributes(["enableDarkTheme": false]).enableDarkTheme)
    }

    // Verifies that values of the wrong type are treated as unset and do not crash.
    func testValuesOfTheWrongTypeAreTreatedAsUnset() {
        let a = PWPluginInboxPresenter.attributes(
            from: ["backgroundColor": "red", "swipeToDeleteEnabled": "yes", "buttonFontSize": "big",
                   "dateFormat": 5, "listEmptyMessage": NSNull()],
            color: { _ in nil }, image: { _ in nil })
        let d = PushwooshInboxKitAttributes()
        XCTAssertEqual(a.swipeToDeleteEnabled, d.swipeToDeleteEnabled)
        XCTAssertEqual(a.style.buttonFont, d.style.buttonFont)
        XCTAssertEqual(a.emptyMessage, d.emptyMessage)
        XCTAssertEqual(a.enableDarkTheme, d.enableDarkTheme)
    }

    // MARK: - Taps

    final class FakeInboxMessage: NSObject, PWInboxMessageProtocol {
        let code: String!
        let type: PWInboxMessageType
        let title: String! = "Title"
        let imageUrl: String! = nil
        let message: String! = "Body"
        let sendDate: Date! = Date(timeIntervalSince1970: 1_789_000_000)
        let isRead = false
        let isActionPerformed = false
        let actionParams: [AnyHashable: Any]! = [:]
        let attachmentUrl: String! = nil
        let tabId: String? = nil

        init(code: String, type: PWInboxMessageType = .URL) {
            self.code = code
            self.type = type
        }
    }

    var taps: [(code: String?, button: [String: Any]?)] = []
    let inbox = PushwooshInboxKitViewController(attributes: PushwooshInboxKitAttributes())

    func makePresenter() -> PWPluginInboxPresenter {
        PWPluginInboxPresenter(onMessageTap: { [unowned self] message, button in
            self.taps.append((message.code, button))
        })
    }

    func present(_ presenter: PWPluginInboxPresenter, style: [String: Any]) {
        _ = presentOnScreen(presenter, style: style)
    }

    // Verifies that a card tap reaches JS and lets the SDK perform the message action by default.
    func testCardTapReachesJSAndLetsTheSDKActByDefault() {
        let presenter = makePresenter()
        XCTAssertTrue(presenter.inboxKit(inbox, didSelect: FakeInboxMessage(code: "m-1")))
        XCTAssertEqual(taps.count, 1)
        XCTAssertEqual(taps.first?.code, "m-1")
        XCTAssertNil(taps.first?.button)
    }

    // Verifies that handleMessageTap leaves the card action to the app while JS still gets the tap.
    func testHandleMessageTapStopsTheSDKActionForCards() {
        let presenter = makePresenter()
        present(presenter, style: ["handleMessageTap": true])
        XCTAssertFalse(presenter.inboxKit(inbox, didSelect: FakeInboxMessage(code: "m-1")))
        XCTAssertEqual(taps.map(\.code), ["m-1"])
    }

    // Verifies that a button tap carries the button to JS and follows handleMessageTap.
    func testButtonTapCarriesTheButtonAndFollowsTheFlag() {
        let presenter = makePresenter()
        let button = PushwooshInboxButton(title: "Close", action: .dismiss)
        XCTAssertTrue(presenter.inboxKit(inbox, didTapButton: button, onMessage: FakeInboxMessage(code: "m-1")))
        XCTAssertEqual(taps.first?.button?["action"] as? String, "dismiss")
        XCTAssertEqual(taps.first?.button?["title"] as? String, "Close")

        present(presenter, style: ["handleMessageTap": true])
        XCTAssertFalse(presenter.inboxKit(inbox, didTapButton: button, onMessage: FakeInboxMessage(code: "m-2")))
        XCTAssertEqual(taps.count, 2)
    }

    // Verifies that the flag is read again on every presentation, so a later show without it restores the SDK action.
    func testHandleMessageTapIsReadOnEveryPresentation() {
        let presenter = makePresenter()
        let root = presentOnScreen(presenter, style: ["handleMessageTap": true])
        presenter.close()
        wait(until: root.presentedViewController == nil)
        present(presenter, style: [:])
        XCTAssertTrue(presenter.inboxKit(inbox, didSelect: FakeInboxMessage(code: "m-1")))
    }

    // Verifies that handleMessageTap of the wrong type is treated as unset.
    func testHandleMessageTapOfTheWrongTypeIsUnset() {
        let presenter = makePresenter()
        present(presenter, style: ["handleMessageTap": "true"])
        XCTAssertTrue(presenter.inboxKit(inbox, didSelect: FakeInboxMessage(code: "m-1")))
    }

    // Verifies the tappedButton shape JS gets for every button action.
    func testButtonDictionaryForEveryAction() {
        XCTAssertEqual(PWPluginInboxPresenter.buttonDictionary(.init(title: "Go", action: .openURL(URL(string: "https://e.com")!))) as NSDictionary,
                       ["title": "Go", "action": "openURL", "url": "https://e.com"])
        XCTAssertEqual(PWPluginInboxPresenter.buttonDictionary(.init(title: "Go", action: .dismiss)) as NSDictionary,
                       ["title": "Go", "action": "dismiss"])
        XCTAssertEqual(PWPluginInboxPresenter.buttonDictionary(.init(title: "Go", action: .markRead)) as NSDictionary,
                       ["title": "Go", "action": "markRead"])
        XCTAssertEqual(PWPluginInboxPresenter.buttonDictionary(.init(title: "Go", action: .custom(["k": "v"]))) as NSDictionary,
                       ["title": "Go", "action": "custom", "payload": ["k": "v"]])
    }

    func presentOnScreen(_ presenter: PWPluginInboxPresenter, style: [String: Any]) -> UIViewController {
        let window = UIWindow(frame: UIScreen.main.bounds)
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        addTeardownBlock { window.isHidden = true }
        presenter.present(style: style, color: { $0 as? UIColor }, image: { _ in nil }, from: root)
        wait(until: root.presentedViewController != nil)
        return root
    }

    func shownNavigation(_ root: UIViewController) -> UINavigationController? {
        root.presentedViewController as? UINavigationController
    }

    func closeItem(_ root: UIViewController) -> UIBarButtonItem? {
        shownNavigation(root)?.viewControllers.first?.navigationItem.rightBarButtonItem
    }

    /// Runs the item's primary action the way a tap does; UIAction keeps its handler private.
    func tap(_ item: UIBarButtonItem?) {
        typealias Handler = @convention(block) (UIAction) -> Void
        guard let action = item?.primaryAction, let handler = action.value(forKey: "handler") else {
            return XCTFail("the close item has no primary action")
        }
        unsafeBitCast(handler as AnyObject, to: Handler.self)(action)
    }

    /// Presenting and dismissing the inbox take seconds on a cold simulator, as on CI runners.
    static let transitionTimeout: TimeInterval = 20
    static let settleTimeout: TimeInterval = 1

    func wait(until condition: @autoclosure @escaping () -> Bool) {
        let done = expectation(for: NSPredicate { _, _ in condition() }, evaluatedWith: nil)
        wait(for: [done], timeout: Self.transitionTimeout)
    }

    /// Lets a tap that must not move the inbox run its course before the inbox is checked.
    func settle(_ description: String) {
        let settled = expectation(description: description)
        settled.isInverted = true
        wait(for: [settled], timeout: Self.settleTimeout)
    }

    // Verifies that a deep link card closes the inbox so the linked screen is visible, as the legacy inbox did.
    func testDeepLinkTapClosesTheInbox() {
        let presenter = makePresenter()
        let root = presentOnScreen(presenter, style: [:])
        XCTAssertTrue(presenter.inboxKit(inbox, didSelect: FakeInboxMessage(code: "m-1", type: .deeplink)))
        wait(until: root.presentedViewController == nil)
    }

    // Verifies that with handleMessageTap the inbox stays open on a deep link card: the app decides.
    func testDeepLinkTapKeepsTheInboxWhenTheAppHandlesTaps() {
        let presenter = makePresenter()
        let root = presentOnScreen(presenter, style: ["handleMessageTap": true])
        XCTAssertFalse(presenter.inboxKit(inbox, didSelect: FakeInboxMessage(code: "m-1", type: .deeplink)))
        settle("deep link tap settles")
        XCTAssertNotNil(root.presentedViewController)
        presenter.close()
        wait(until: root.presentedViewController == nil)
    }

    // Verifies that a link button on a deep link card closes the inbox: InboxKit runs the card's deep link instead of the button URL.
    func testLinkButtonOnADeepLinkCardClosesTheInbox() {
        let presenter = makePresenter()
        let root = presentOnScreen(presenter, style: [:])
        let button = PushwooshInboxButton(title: "Open", action: .openURL(URL(string: "https://e.com")!))
        XCTAssertTrue(presenter.inboxKit(inbox, didTapButton: button, onMessage: FakeInboxMessage(code: "m-1", type: .deeplink)))
        wait(until: root.presentedViewController == nil)
    }

    // Verifies that with handleMessageTap a link button on a deep link card leaves the inbox open: the app decides.
    func testLinkButtonOnADeepLinkCardKeepsTheInboxWhenTheAppHandlesTaps() {
        let presenter = makePresenter()
        let root = presentOnScreen(presenter, style: ["handleMessageTap": true])
        let button = PushwooshInboxButton(title: "Open", action: .openURL(URL(string: "https://e.com")!))
        XCTAssertFalse(presenter.inboxKit(inbox, didTapButton: button, onMessage: FakeInboxMessage(code: "m-1", type: .deeplink)))
        settle("link button tap settles")
        XCTAssertNotNil(root.presentedViewController)
        presenter.close()
        wait(until: root.presentedViewController == nil)
    }

    // Verifies that a button without a link on a deep link card does not close the inbox.
    func testDismissButtonOnADeepLinkCardKeepsTheInbox() {
        let presenter = makePresenter()
        let root = presentOnScreen(presenter, style: [:])
        let button = PushwooshInboxButton(title: "Close", action: .dismiss)
        XCTAssertTrue(presenter.inboxKit(inbox, didTapButton: button, onMessage: FakeInboxMessage(code: "m-1", type: .deeplink)))
        settle("dismiss button tap settles")
        XCTAssertNotNil(root.presentedViewController)
        presenter.close()
        wait(until: root.presentedViewController == nil)
    }

    // Verifies that presentInboxUI while the inbox is up keeps the one on screen, so its close button still works.
    func testPresentWhileTheInboxIsShownKeepsTheShownOne() {
        let presenter = makePresenter()
        let root = presentOnScreen(presenter, style: [:])
        let shown = root.presentedViewController
        presenter.present(style: ["handleMessageTap": true], color: { _ in nil }, image: { _ in nil }, from: shown)
        settle("second presentation settles")
        XCTAssertNil(shown?.presentedViewController)
        XCTAssertTrue(presenter.inboxKit(inbox, didSelect: FakeInboxMessage(code: "m-1")))
        presenter.close()
        wait(until: root.presentedViewController == nil)
    }

    // MARK: - Navigation bar

    // Verifies that barAccentColor turns the close button into a cross painted with that color: the system close glyph ignores tint.
    func testBarAccentColorPaintsACrossCloseButton() {
        let root = presentOnScreen(makePresenter(), style: ["barAccentColor": red])
        let item = closeItem(root)
        XCTAssertEqual(item?.image, UIImage(systemName: "xmark"))
        XCTAssertEqual(item?.tintColor, red)
        tap(item)
        wait(until: root.presentedViewController == nil)
    }

    // Verifies that without barAccentColor the close button stays the system close item.
    func testNoBarAccentColorKeepsTheSystemCloseButton() {
        let root = presentOnScreen(makePresenter(), style: ["barAccentColor": "orange"])
        let item = closeItem(root)
        XCTAssertEqual(item?.value(forKey: "systemItem") as? Int, UIBarButtonItem.SystemItem.close.rawValue)
        XCTAssertNil(item?.image)
        tap(item)
        wait(until: root.presentedViewController == nil)
    }

    // Verifies that an inbox kept light also keeps its navigation bar light, so the title stays readable in dark mode.
    func testALightInboxForcesALightNavigationBar() {
        for style: [String: Any] in [["enableDarkTheme": false], ["backgroundColor": red]] {
            let root = presentOnScreen(makePresenter(), style: style)
            XCTAssertEqual(shownNavigation(root)?.overrideUserInterfaceStyle, .light, "\(style)")
            root.dismiss(animated: false)
        }
    }

    // Verifies that an inbox following the system theme leaves the navigation bar to the system too.
    func testAThemedInboxLeavesTheNavigationBarToTheSystem() {
        for style: [String: Any] in [[:], ["enableDarkTheme": true], ["backgroundColor": red, "enableDarkTheme": true]] {
            let root = presentOnScreen(makePresenter(), style: style)
            XCTAssertEqual(shownNavigation(root)?.overrideUserInterfaceStyle, .unspecified, "\(style)")
            root.dismiss(animated: false)
        }
    }

    // Verifies that the close button still closes the inbox after its presenter is gone, as after a JS bundle reload.
    func testCloseButtonWorksAfterThePresenterIsReleased() {
        for style: [String: Any] in [[:], ["barAccentColor": red]] {
            var presenter: PWPluginInboxPresenter? = makePresenter()
            weak var released = presenter
            var root: UIViewController!
            autoreleasepool {
                root = presentOnScreen(presenter!, style: style)
                presenter = nil
            }
            XCTAssertNil(released, "\(style)")
            tap(closeItem(root))
            wait(until: root.presentedViewController == nil)
        }
    }

    // Verifies that presentInboxUI before the app has a view controller to present from does not crash.
    func testPresentWithoutAViewControllerDoesNotCrash() {
        let presenter = PWPluginInboxPresenter(onMessageTap: { _, _ in })
        presenter.present(style: [:], color: { _ in nil }, image: { _ in nil }, from: nil)
        presenter.close()
    }
}
