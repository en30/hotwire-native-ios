@testable import HotwireNative
import WebKit
import XCTest

final class TurboNativeAdapterTests: XCTestCase {
    @MainActor
    func test_visitStarted_withPreloadedResponseAndCachedSnapshot_loadsCachedSnapshotBeforeSynchronousResponse() async throws {
        let harness = try await TurboNativeAdapterHarness.make()

        let order = try await harness.visitStartedCallOrder(responseHTML: "<html></html>", hasCachedSnapshot: true)

        XCTAssertEqual(order, ["loadCachedSnapshot", "issueRequest", "changeHistory"])
    }

    @MainActor
    func test_visitStarted_withoutPreloadedResponse_preservesDefaultVisitOrder() async throws {
        let harness = try await TurboNativeAdapterHarness.make()

        let order = try await harness.visitStartedCallOrder(responseHTML: nil, hasCachedSnapshot: true)

        XCTAssertEqual(order, ["issueRequest", "changeHistory", "loadCachedSnapshot"])
    }

    @MainActor
    func test_visitStarted_withPreloadedResponseAndNoCachedSnapshot_preservesDefaultVisitOrder() async throws {
        let harness = try await TurboNativeAdapterHarness.make()

        let order = try await harness.visitStartedCallOrder(responseHTML: "<html></html>", hasCachedSnapshot: false)

        XCTAssertEqual(order, ["issueRequest", "changeHistory", "loadCachedSnapshot"])
    }

}

@MainActor
private final class TurboNativeAdapterHarness: NSObject {
    private let webView: WKWebView
    private let bridge: WebViewBridge

    private init(webView: WKWebView, bridge: WebViewBridge) {
        self.webView = webView
        self.bridge = bridge
    }

    static func make() async throws -> TurboNativeAdapterHarness {
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        let bridge = WebViewBridge(webView: webView)
        let harness = TurboNativeAdapterHarness(webView: webView, bridge: bridge)
        try await harness.loadHTML()
        return harness
    }

    func visitStartedCallOrder(responseHTML: String?, hasCachedSnapshot: Bool) async throws -> [String] {
        let responseJavaScript = try makeResponseJavaScript(responseHTML)
        let hasCachedSnapshotValue = hasCachedSnapshot ? "true" : "false"

        let result = try await webView.evaluateJavaScriptAsync("""
        (() => {
          const calls = [];
          const visit = {
            identifier: "visit-id",
            response: \(responseJavaScript),
            isPageRefresh: false,
            hasCachedSnapshot() { return \(hasCachedSnapshotValue); },
            issueRequest() { calls.push("issueRequest"); },
            changeHistory() { calls.push("changeHistory"); },
            loadCachedSnapshot() { calls.push("loadCachedSnapshot"); }
          };

          window.turboNative.visitStarted(visit);
          return calls;
        })()
        """)

        return try XCTUnwrap(result as? [String])
    }

    private func makeResponseJavaScript(_ responseHTML: String?) throws -> String {
        guard let responseHTML else { return "null" }

        let data = try JSONSerialization.data(withJSONObject: ["responseHTML": responseHTML])
        return try XCTUnwrap(String(data: data, encoding: .utf8))
    }

    private func loadHTML() async throws {
        let delegate = NavigationDelegate()
        webView.navigationDelegate = delegate

        async let waitForLoad = delegate.waitForLoad()

        webView.loadHTMLString("""
        <!doctype html>
        <html>
          <head>
            <meta name="viewport" content="width=device-width,initial-scale=1">
            <script>
              window.Turbo = {
                registerAdapter(adapter) { this.adapter = adapter },
                navigator: {
                  restorationIdentifier: "restoration-id",
                  locationWithActionIsSamePage() { return false },
                  startVisit() {},
                  view: {
                    scrollToAnchorFromLocation() {}
                  }
                }
              }
            </script>
          </head>
          <body></body>
        </html>
        """, baseURL: URL(string: "https://example.com"))

        try await waitForLoad

        let result = try await webView.evaluateJavaScriptAsync("typeof window.turboNative === 'object'")
        XCTAssertEqual(result as? Bool, true)
    }

    private final class NavigationDelegate: NSObject, WKNavigationDelegate {
        private var continuation: CheckedContinuation<Void, Error>?
        private var didFinishLoad = false

        func waitForLoad() async throws {
            if didFinishLoad {
                return
            }

            try await withCheckedThrowingContinuation { continuation in
                self.continuation = continuation
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            didFinishLoad = true
            continuation?.resume(returning: ())
            continuation = nil
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            continuation?.resume(throwing: error)
            continuation = nil
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            continuation?.resume(throwing: error)
            continuation = nil
        }
    }
}

@MainActor
private extension WKWebView {
    func evaluateJavaScriptAsync(_ javaScript: String) async throws -> Any? {
        try await withCheckedThrowingContinuation { continuation in
            evaluateJavaScript(javaScript) { result, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: result)
                }
            }
        }
    }
}
