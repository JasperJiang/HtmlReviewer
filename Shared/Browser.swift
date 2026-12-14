import SwiftUI
import WebKit
import SafariServices

struct Link: Identifiable {
    let url: URL
    var id: URL { url }
}

@MainActor
final class Browser: NSObject, ObservableObject, WKNavigationDelegate, UIScrollViewDelegate, WKScriptMessageHandler {
    let web: WKWebView
    let file: Attachment
    @Published var hidden = false
    @Published var link: Link?
    @Published var notice: String?
    @Published var back = false
    @Published var forward = false
    @Published var loading = true
    private var observations: [NSKeyValueObservation] = []
    private var last: CGFloat = 0

    init(file: Attachment) {
        self.file = file
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.ignoresViewportScaleLimits = true
        let script = """
        window.addEventListener('error', event => {
          const el = event.target;
          if (!['IMG','LINK','SCRIPT'].includes(el.tagName)) return;
          window.webkit.messageHandlers.missing.postMessage((el.src || el.href || '').startsWith('file:'));
        }, true);
        """
        config.userContentController.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart,
                                                                   forMainFrameOnly: true, in: .defaultClient))
        web = WKWebView(frame: .zero, configuration: config)
        super.init()
        web.configuration.userContentController.add(self, contentWorld: .defaultClient, name: "missing")
        web.navigationDelegate = self
        web.scrollView.delegate = self
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.isFindInteractionEnabled = true
        observations = [\WKWebView.canGoBack, \WKWebView.canGoForward, \WKWebView.isLoading].map { key in
            web.observe(key) { [weak self] _, _ in
                Task { @MainActor in
                    guard let self else { return }
                    self.back = self.web.canGoBack
                    self.forward = self.web.canGoForward
                    self.loading = self.web.isLoading
                }
            }
        }
        web.loadFileURL(file.url, allowingReadAccessTo: file.url)
    }

    func stop() {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "missing", contentWorld: .defaultClient)
        web.stopLoading()
        file.discard()
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        notice = message.body as? Bool == true ? "缺少配套文件，请向发送方索取单文件版 HTML。" : "部分内容未能加载，请检查网络后刷新。"
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        if url.isFileURL {
            decisionHandler(url.path == file.url.path ? .allow : .cancel)
        } else if ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
            if action.navigationType == .linkActivated {
                link = Link(url: url)
                decisionHandler(.cancel)
            } else {
                decisionHandler(action.targetFrame?.isMainFrame == false ? .allow : .cancel)
            }
        } else {
            decisionHandler(url.scheme == "about" ? .allow : .cancel)
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { notice = "加载失败，请刷新或重新分享文件。" }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        hidden = false
        notice = "网页已停止响应，请刷新。"
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView.isDragging || scrollView.isDecelerating,
              !scrollView.isZooming, web.findInteraction?.isFindNavigatorVisible != true else { return }
        let offset = scrollView.contentOffset.y + scrollView.adjustedContentInset.top
        guard abs(offset - last) > 14 || offset <= 0 else { return }
        hidden = offset > 40 && offset > last
        last = offset
    }
}

struct Page: UIViewRepresentable {
    let browser: Browser
    func makeUIView(context: Context) -> WKWebView { browser.web }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

struct Website: UIViewControllerRepresentable {
    let link: Link
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: link.url) }
    func updateUIViewController(_ view: SFSafariViewController, context: Context) {}
}
