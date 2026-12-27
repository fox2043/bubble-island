import UIKit
import WebKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = GameViewController()
        self.window = window
        window.makeKeyAndVisible()
    }

    func sceneWillResignActive(_ scene: UIScene) {
        (window?.rootViewController as? GameViewController)?.pauseGame()
    }
}

final class GameViewController: UIViewController, WKNavigationDelegate {
    private let game = Bundle.main.url(forResource: "index", withExtension: "html",
                                       subdirectory: "Game")!
    private let browser = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .all }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.16, green: 0.80, blue: 0.87, alpha: 1)
        browser.navigationDelegate = self
        browser.isOpaque = false
        browser.isMultipleTouchEnabled = true
        browser.allowsLinkPreview = false
        browser.allowsBackForwardNavigationGestures = false
        browser.scrollView.isMultipleTouchEnabled = true
        browser.scrollView.isScrollEnabled = false
        browser.scrollView.bounces = false
        browser.scrollView.delaysContentTouches = false
        browser.scrollView.contentInsetAdjustmentBehavior = .never
        browser.scrollView.pinchGestureRecognizer?.isEnabled = false
        browser.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(browser)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            browser.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            browser.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            browser.topAnchor.constraint(equalTo: safe.topAnchor),
            browser.bottomAnchor.constraint(equalTo: safe.bottomAnchor)
        ])
        #if targetEnvironment(simulator)
        browser.configuration.userContentController.add(self, name: "probe")
        #endif
        loadGame()
    }

    private func loadGame() {
        browser.loadFileURL(game, allowingReadAccessTo: game.deletingLastPathComponent())
    }

    func pauseGame() {
        browser.evaluateJavaScript("window.dispatchEvent(new Event('blur'))", completionHandler: nil)
    }

    #if targetEnvironment(simulator)
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        probe(webView)
    }
    #endif

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        loadGame()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url, url.isFileURL,
              url.resolvingSymlinksInPath().path == game.resolvingSymlinksInPath().path,
              navigationAction.targetFrame?.isMainFrame == true else {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }
}
