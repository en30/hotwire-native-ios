@testable import HotwireNative
import WebKit
import XCTest

final class VisitableViewTests: XCTestCase {
    func test_showScreenshot_withoutScreenshot_doesNotHideWebView() {
        let visitableView = VisitableView(frame: .zero)
        let webView = WKWebView()
        webView.translatesAutoresizingMaskIntoConstraints = false
        let visitable = TestVisitable(url: URL(string: "https://example.com")!)

        visitableView.activateWebView(webView, forVisitable: visitable)
        visitableView.showScreenshot()

        XCTAssertFalse(visitableView.isShowingScreenshot)
        XCTAssertFalse(webView.isHidden)
    }

    func test_updateScreenshot_fromView_allowsShowingScreenshot() {
        let visitableView = VisitableView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let sourceView = SnapshotSourceView(frame: visitableView.bounds)

        visitableView.updateScreenshot(from: sourceView)
        visitableView.showScreenshot()

        XCTAssertTrue(visitableView.isShowingScreenshot)
    }

    func test_showPlaceholderScreenshot_withoutScreenshot_hidesWebView() {
        let visitableView = VisitableView(frame: .zero)
        let webView = WKWebView()
        webView.translatesAutoresizingMaskIntoConstraints = false
        let visitable = TestVisitable(url: URL(string: "https://example.com")!)

        visitableView.activateWebView(webView, forVisitable: visitable)
        visitableView.showPlaceholderScreenshot()

        XCTAssertTrue(visitableView.isShowingScreenshot)
        XCTAssertTrue(webView.isHidden)
    }
}

private final class SnapshotSourceView: UIView {
    override func snapshotView(afterScreenUpdates: Bool) -> UIView? {
        UIView(frame: bounds)
    }
}
