import UIKit
import WebKit

open class VisitableView: UIView {
    deinit {
        progressBarTrickleTimer?.invalidate()
    }

    override public init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    public required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setup()
    }

    private func setup() {
        installActivityIndicatorView()
    }

    // MARK: Web View

    open var webView: WKWebView?
    private weak var visitable: Visitable?

    open func activateWebView(_ webView: WKWebView, forVisitable visitable: Visitable) {
        self.webView = webView
        self.visitable = visitable
        addSubview(webView)
        addFillConstraints(for: webView)
        installRefreshControl()
        showOrHideWebView()
    }

    open func deactivateWebView() {
        removeRefreshControl()
        webView?.removeFromSuperview()
        webView = nil
        visitable = nil
    }

    private func showOrHideWebView() {
        webView?.isHidden = isShowingScreenshot
    }

    // MARK: Refresh Control

    open lazy var refreshControl: UIRefreshControl = {
        let refreshControl = UIRefreshControl()
        refreshControl.translatesAutoresizingMaskIntoConstraints = false
        refreshControl.addTarget(self, action: #selector(refresh(_:)), for: .valueChanged)
        return refreshControl
    }()

    open var allowsPullToRefresh: Bool = true {
        didSet {
            if allowsPullToRefresh {
                installRefreshControl()
            } else {
                removeRefreshControl()
            }
        }
    }

    open var isRefreshing: Bool {
        refreshControl.isRefreshing
    }

    private func installRefreshControl() {
        guard let scrollView = webView?.scrollView, allowsPullToRefresh else { return }

        #if !targetEnvironment(macCatalyst)
        scrollView.addSubview(refreshControl)

        /// Infer refresh control's default height from its frame, if given.
        /// Otherwise fallback to 60 (the default height).
        let refreshControlHeight = refreshControl.frame.height > 0 ? refreshControl.frame.height : 60

        NSLayoutConstraint.activate([
            refreshControl.centerXAnchor.constraint(equalTo: centerXAnchor),
            refreshControl.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            refreshControl.heightAnchor.constraint(equalToConstant: refreshControlHeight)
        ])
        #endif
    }

    private func removeRefreshControl() {
        refreshControl.endRefreshing()
        refreshControl.removeFromSuperview()
    }

    @objc func refresh(_ sender: AnyObject) {
        visitable?.visitableViewDidRequestRefresh()
    }

    // MARK: Activity Indicator

    open lazy var activityIndicatorView: UIActivityIndicatorView = {
        let view = UIActivityIndicatorView(style: .medium)
        view.translatesAutoresizingMaskIntoConstraints = false
        view.color = UIColor.gray
        view.hidesWhenStopped = true
        return view
    }()

    private func installActivityIndicatorView() {
        addSubview(activityIndicatorView)
        NSLayoutConstraint.activate([
            activityIndicatorView.centerXAnchor.constraint(equalTo: centerXAnchor),
            activityIndicatorView.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    open func showActivityIndicator() {
        guard !isRefreshing else { return }

        activityIndicatorView.startAnimating()
        bringSubviewToFront(activityIndicatorView)
        bringPersistentOverlayViewsToFront()
    }

    open func hideActivityIndicator() {
        activityIndicatorView.stopAnimating()
    }

    // MARK: Screenshots

    private lazy var screenshotContainerView: UIView = {
        let view = UIView(frame: .zero)
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = self.backgroundColor
        return view
    }()

    private var screenshotView: UIView?

    var isShowingScreenshot: Bool {
        screenshotContainerView.superview != nil
    }

    open func updateScreenshot() {
        guard let webView = webView else { return }
        updateScreenshot(from: webView)
    }

    open func updateScreenshot(from view: UIView) {
        guard !isShowingScreenshot, let screenshot = view.snapshotView(afterScreenUpdates: false) else { return }

        screenshotView?.removeFromSuperview()
        screenshot.translatesAutoresizingMaskIntoConstraints = false
        screenshotContainerView.addSubview(screenshot)

        NSLayoutConstraint.activate([
            screenshot.centerXAnchor.constraint(equalTo: screenshotContainerView.centerXAnchor),
            screenshot.topAnchor.constraint(equalTo: screenshotContainerView.topAnchor),
            screenshot.widthAnchor.constraint(equalToConstant: screenshot.bounds.size.width),
            screenshot.heightAnchor.constraint(equalToConstant: screenshot.bounds.size.height)
        ])

        screenshotView = screenshot
    }

    open func showScreenshot() {
        guard !isShowingScreenshot, !isRefreshing, screenshotView != nil else { return }

        addSubview(screenshotContainerView)
        addFillConstraints(for: screenshotContainerView)
        showOrHideWebView()
        bringPersistentOverlayViewsToFront()
    }

    open func showPlaceholderScreenshot() {
        guard !isShowingScreenshot, !isRefreshing else { return }

        addSubview(screenshotContainerView)
        addFillConstraints(for: screenshotContainerView)
        showOrHideWebView()
        bringPersistentOverlayViewsToFront()
    }

    open func hideScreenshot() {
        screenshotContainerView.removeFromSuperview()
        showOrHideWebView()
    }

    open func clearScreenshot() {
        screenshotView?.removeFromSuperview()
        screenshotView = nil
    }

    // MARK: Progress Bar

    private lazy var progressBarView: UIView = {
        let view = UIView(frame: .zero)
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = UIColor.systemBlue
        view.alpha = 0
        return view
    }()

    private lazy var progressBarWidthConstraint = progressBarView.widthAnchor.constraint(equalToConstant: 0)
    private var progressBarValue: CGFloat = 0
    private var progressBarTrickleTimer: Timer?

    open func showProgressBar() {
        installProgressBarIfNeeded()
        stopProgressBarTrickling()

        progressBarView.alpha = 1
        setProgressBarValue(0, animated: false)
        startProgressBarTrickling()
        bringPersistentOverlayViewsToFront()
    }

    open func hideProgressBar() {
        guard progressBarView.superview != nil else { return }

        stopProgressBarTrickling()
        setProgressBarValue(1, animated: true)

        UIView.animate(withDuration: 0.15, delay: 0.15, options: [.curveEaseIn]) {
            self.progressBarView.alpha = 0
        } completion: { _ in
            self.progressBarView.removeFromSuperview()
            self.progressBarWidthConstraint.constant = 0
            self.progressBarValue = 0
        }
    }

    // MARK: - Constraints

    private func addFillConstraints(for view: UIView) {
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: leadingAnchor),
            view.trailingAnchor.constraint(equalTo: trailingAnchor),
            view.topAnchor.constraint(equalTo: topAnchor),
            view.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    private func installProgressBarIfNeeded() {
        guard progressBarView.superview == nil else { return }

        addSubview(progressBarView)
        NSLayoutConstraint.activate([
            progressBarView.leadingAnchor.constraint(equalTo: leadingAnchor),
            progressBarView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            progressBarView.heightAnchor.constraint(equalToConstant: 3),
            progressBarWidthConstraint
        ])
    }

    private func startProgressBarTrickling() {
        let timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            guard let self else { return }

            let increment = CGFloat.random(in: 0...0.01)
            self.setProgressBarValue(min(self.progressBarValue + increment, 0.9), animated: true)
        }

        progressBarTrickleTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopProgressBarTrickling() {
        progressBarTrickleTimer?.invalidate()
        progressBarTrickleTimer = nil
    }

    private func setProgressBarValue(_ value: CGFloat, animated: Bool) {
        progressBarValue = min(max(value, 0), 1)
        layoutIfNeeded()

        let width = max(bounds.width, frame.width, UIScreen.main.bounds.width)
        progressBarWidthConstraint.constant = width * (0.1 + (progressBarValue * 0.9))

        let animations = { self.layoutIfNeeded() }
        if animated {
            UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseOut], animations: animations)
        } else {
            animations()
        }
    }

    private func bringPersistentOverlayViewsToFront() {
        if progressBarView.superview != nil {
            bringSubviewToFront(progressBarView)
        }

        if activityIndicatorView.isAnimating {
            bringSubviewToFront(activityIndicatorView)
        }
    }
}
