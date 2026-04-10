@testable import HotwireNative
import WebKit
import XCTest

final class SessionLoadingIndicatorTests: XCTestCase {
    func test_visitDidStart_coldBootVisit_showsActivityIndicator() {
        let session = Session(webView: WKWebView())
        let visitWebView = WKWebView()
        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com")!)
        visitable.visitableView = trackingView

        let visit = ColdBootVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: visitWebView)
        )

        session.visitDidStart(visit)

        XCTAssertTrue(trackingView.showActivityIndicatorCalled)
    }

    func test_visitDidStart_javaScriptVisit_doesNotShowActivityIndicator() {
        let session = Session(webView: WKWebView())
        let visitWebView = WKWebView()
        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: visitWebView),
            restorationIdentifier: nil
        )

        session.visitDidStart(visit)

        XCTAssertFalse(trackingView.showActivityIndicatorCalled)
    }

    func test_visitRequestDidStart_javaScriptVisitWithAnimatedFalse_showsProgressBar() {
        let session = Session(webView: WKWebView())
        session.pathConfiguration = makePathConfiguration(animated: false)
        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitRequestDidStart(visit)

        XCTAssertTrue(trackingView.showProgressBarCalled)
    }

    func test_visitRequestDidStart_javaScriptVisitWithAnimatedTrue_doesNotShowProgressBar() {
        let session = Session(webView: WKWebView())
        session.pathConfiguration = makePathConfiguration(animated: true)
        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitRequestDidStart(visit)

        XCTAssertFalse(trackingView.showProgressBarCalled)
    }

    func test_visitRequestDidFinish_hidesProgressBar() {
        let session = Session(webView: WKWebView())
        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitRequestDidFinish(visit)

        XCTAssertTrue(trackingView.hideProgressBarCalled)
    }

    func test_visitWillStart_javaScriptVisitWithAnimatedFalse_updatesScreenshotFromCurrentWebView() {
        let session = Session(webView: WKWebView())
        session.pathConfiguration = makePathConfiguration(animated: false)

        let activeVisitable = TestVisitable(url: URL(string: "https://example.com/current")!)
        session.visitWillStart(
            JavaScriptVisit(
                visitable: activeVisitable,
                options: VisitOptions(),
                bridge: WebViewBridge(webView: WKWebView()),
                restorationIdentifier: nil
            )
        )

        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com/next")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitWillStart(visit)

        XCTAssertTrue(trackingView.updateScreenshotFromCalled)
    }

    func test_visitWillStart_javaScriptVisitWithAnimatedTrue_doesNotUpdateScreenshotFromCurrentWebView() {
        let session = Session(webView: WKWebView())
        session.pathConfiguration = makePathConfiguration(animated: true)

        let activeVisitable = TestVisitable(url: URL(string: "https://example.com/current")!)
        session.visitWillStart(
            JavaScriptVisit(
                visitable: activeVisitable,
                options: VisitOptions(),
                bridge: WebViewBridge(webView: WKWebView()),
                restorationIdentifier: nil
            )
        )

        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com/next")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitWillStart(visit)

        XCTAssertFalse(trackingView.updateScreenshotFromCalled)
    }

    func test_visitWillStart_javaScriptVisitWithAnimatedTrue_showsPlaceholderScreenshot() {
        let session = Session(webView: WKWebView())
        session.pathConfiguration = makePathConfiguration(animated: true)

        let activeVisitable = TestVisitable(url: URL(string: "https://example.com/current")!)
        session.visitWillStart(
            JavaScriptVisit(
                visitable: activeVisitable,
                options: VisitOptions(),
                bridge: WebViewBridge(webView: WKWebView()),
                restorationIdentifier: nil
            )
        )

        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com/next")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitWillStart(visit)

        XCTAssertTrue(trackingView.showPlaceholderScreenshotCalled)
    }

    func test_visitWillStart_javaScriptVisitWithAnimatedTrueInModalContext_showsPlaceholderScreenshot() {
        let session = Session(webView: WKWebView())
        session.pathConfiguration = makePathConfiguration(animated: true, context: .modal)

        let activeVisitable = TestVisitable(url: URL(string: "https://example.com/current")!)
        session.visitWillStart(
            JavaScriptVisit(
                visitable: activeVisitable,
                options: VisitOptions(),
                bridge: WebViewBridge(webView: WKWebView()),
                restorationIdentifier: nil
            )
        )

        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com/next")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitWillStart(visit)

        XCTAssertFalse(trackingView.updateScreenshotFromCalled)
        XCTAssertTrue(trackingView.showPlaceholderScreenshotCalled)
    }

    func test_visitWillStart_javaScriptVisitWithHiddenInitializedSession_showsPlaceholderScreenshot() {
        let session = Session(webView: WKWebView())
        session.pathConfiguration = makePathConfiguration(animated: false, context: .modal)

        let hiddenVisitable = TestVisitable(url: URL(string: "https://example.com/current")!)
        let hiddenVisit = JavaScriptVisit(
            visitable: hiddenVisitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitWillStart(hiddenVisit)
        session.visitDidInitializeWebView(hiddenVisit)
        session.visitableViewWillDisappear(hiddenVisitable)
        session.visitableViewDidDisappear(hiddenVisitable)

        let trackingView = TrackingVisitableView(frame: .zero)
        let visitable = TestVisitable(url: URL(string: "https://example.com/next")!)
        visitable.visitableView = trackingView

        let visit = JavaScriptVisit(
            visitable: visitable,
            options: VisitOptions(),
            bridge: WebViewBridge(webView: WKWebView()),
            restorationIdentifier: nil
        )

        session.visitWillStart(visit)

        XCTAssertFalse(trackingView.updateScreenshotFromCalled)
        XCTAssertTrue(trackingView.showPlaceholderScreenshotCalled)
    }

    private func makePathConfiguration(animated: Bool, context: Navigation.Context = .default) -> PathConfiguration {
        let data = """
        {
          "rules": [
            {
              "patterns": [".*"],
              "properties": {
                "animated": \(animated),
                "context": "\(context.rawValue)"
              }
            }
          ]
        }
        """.data(using: .utf8)!

        return PathConfiguration(sources: [.data(data)])
    }
}

private final class TrackingVisitableView: VisitableView {
    private(set) var showActivityIndicatorCalled = false
    private(set) var showProgressBarCalled = false
    private(set) var hideProgressBarCalled = false
    private(set) var updateScreenshotFromCalled = false
    private(set) var showPlaceholderScreenshotCalled = false

    override func showActivityIndicator() {
        showActivityIndicatorCalled = true
    }

    override func showProgressBar() {
        showProgressBarCalled = true
    }

    override func hideProgressBar() {
        hideProgressBarCalled = true
    }

    override func updateScreenshot(from view: UIView) {
        updateScreenshotFromCalled = true
    }

    override func showPlaceholderScreenshot() {
        showPlaceholderScreenshotCalled = true
    }
}
