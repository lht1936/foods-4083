import SwiftUI
import WebKit

struct PreviewView: View {
    let content: String
    
    @State private var webView: WKWebView?
    
    var body: some View {
        WebViewRepresentable(
            content: content,
            webView: $webView
        )
        .onChange(of: content) { newContent in
            updatePreview(with: newContent)
        }
    }
    
    private func updatePreview(with content: String) {
        let html = MarkdownParser.shared.parseToHTML(content)
        webView?.loadHTMLString(html, baseURL: nil)
    }
}

struct WebViewRepresentable: NSViewRepresentable {
    let content: String
    @Binding var webView: WKWebView?
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeNSView(context: Context) -> WKWebView {
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.preferences.setValue(true, forKey: "developerExtrasEnabled")
        
        let webView = WKWebView(frame: .zero, configuration: webConfiguration)
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = context.coordinator
        
        DispatchQueue.main.async {
            self.webView = webView
            loadContent(in: webView)
        }
        
        return webView
    }
    
    func updateNSView(_ nsView: WKWebView, context: Context) {
        // Content updates are handled by the parent view's onChange
    }
    
    private func loadContent(in webView: WKWebView) {
        let html = MarkdownParser.shared.parseToHTML(content)
        webView.loadHTMLString(html, baseURL: nil)
    }
    
    class Coordinator: NSObject, WKNavigationDelegate {
        var parent: WebViewRepresentable
        
        init(_ parent: WebViewRepresentable) {
            self.parent = parent
        }
        
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Navigation finished
        }
        
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // Handle link clicks - open in default browser
            if navigationAction.navigationType == .linkActivated {
                if let url = navigationAction.request.url {
                    NSWorkspace.shared.open(url)
                    decisionHandler(.cancel)
                    return
                }
            }
            decisionHandler(.allow)
        }
    }
}
