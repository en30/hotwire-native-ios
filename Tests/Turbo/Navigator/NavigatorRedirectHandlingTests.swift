@testable import HotwireNative
import XCTest

final class NavigatorRedirectHandlingTests: XCTestCase {
    override func setUp() {
        navigationController = TestableNavigationController()
        modalNavigationController = TestableNavigationController()

        navigator = Navigator(
            session: session,
            modalSession: modalSession,
            configuration: .init(name: "Test", startLocation: baseURL)
        )
        hierarchyController = NavigationHierarchyController(
            delegate: navigator,
            navigationController: navigationController,
            modalNavigationController: modalNavigationController
        )
        navigator.hierarchyController = hierarchyController

        window.rootViewController = navigationController
        window.makeKeyAndVisible()
        navigationController.loadViewIfNeeded()
    }

    func test_mainSessionRedirectToModal_keepsCurrentMainStack() {
        navigator.route(VisitProposal(path: "/"))
        navigator.route(VisitProposal(path: "/users/recipients"))
        navigator.route(VisitProposal(path: "/compose"))

        navigator.session(session, didProposeVisit: redirectedProposal(path: "/messages/confirmation", context: .modal))

        XCTAssertEqual(mainStackPaths(), ["/", "/users/recipients", "/compose"])
        XCTAssertEqual(modalStackPaths(), ["/messages/confirmation"])
        XCTAssertIdentical(navigationController.presentedViewController, modalNavigationController)
        XCTAssertEqual(navigator.modalSession.activeVisitable?.initialVisitableURL.path, "/messages/confirmation")
    }

    func test_mainSessionRedirectToDefault_replacesCurrentMainScreen() {
        navigator.route(VisitProposal(path: "/"))
        navigator.route(VisitProposal(path: "/users/recipients"))
        navigator.route(VisitProposal(path: "/compose"))

        navigator.session(session, didProposeVisit: redirectedProposal(path: "/messages", context: .default))

        XCTAssertEqual(mainStackPaths(), ["/", "/users/recipients", "/messages"])
        XCTAssertTrue(modalStackPaths().isEmpty)
        XCTAssertNil(navigationController.presentedViewController)
        XCTAssertEqual(navigator.session.activeVisitable?.initialVisitableURL.path, "/messages")
    }

    func test_modalSessionRedirectToModal_replacesCurrentModalScreen() {
        navigator.route(VisitProposal(path: "/"))
        navigator.route(VisitProposal(path: "/modal/one", context: .modal))
        navigator.route(VisitProposal(path: "/modal/two", context: .modal))

        navigator.session(modalSession, didProposeVisit: redirectedProposal(path: "/modal/three", context: .modal))

        XCTAssertEqual(mainStackPaths(), ["/"])
        XCTAssertEqual(modalStackPaths(), ["/modal/one", "/modal/three"])
        XCTAssertEqual(modalNavigationController.popViewControllerCallCount, 0)
        XCTAssertIdentical(navigationController.presentedViewController, modalNavigationController)
        XCTAssertEqual(navigator.modalSession.activeVisitable?.initialVisitableURL.path, "/modal/three")
    }

    private let baseURL = URL(string: "https://example.com")!
    private let session = Session(webView: Hotwire.config.makeWebView())
    private let modalSession = Session(webView: Hotwire.config.makeWebView())

    private var navigator: Navigator!
    private var hierarchyController: NavigationHierarchyController!
    private var navigationController: TestableNavigationController!
    private var modalNavigationController: TestableNavigationController!

    private let window = UIWindow()

    private func redirectedProposal(path: String, context: Navigation.Context) -> VisitProposal {
        let proposal = VisitProposal(path: path, context: context)
        let response = VisitResponse(statusCode: 200, redirected: true)
        let options = VisitOptions(action: proposal.options.action, response: response)
        return VisitProposal(url: proposal.url, options: options, properties: proposal.properties)
    }

    private func mainStackPaths() -> [String] {
        navigationController.viewControllers.compactMap { ($0 as? VisitableViewController)?.initialVisitableURL.path }
    }

    private func modalStackPaths() -> [String] {
        modalNavigationController.viewControllers.compactMap { ($0 as? VisitableViewController)?.initialVisitableURL.path }
    }
}
