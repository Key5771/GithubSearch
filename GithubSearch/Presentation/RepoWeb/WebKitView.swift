//
//  WebKitView.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import SwiftUI
import WebKit

/// `WKWebView`를 SwiftUI로 감싼 뷰 (계획 2절 WebView).
/// iOS 26의 SwiftUI `WebView`는 최소 버전(iOS 17.0) 때문에 쓰지 않는다.
/// 이름도 그 타입과 겹치지 않게 `WebKitView`로 둔다
struct WebKitView: UIViewRepresentable {
    
    let url: URL
    
    func makeUIView(context: Context) -> WKWebView {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.hidesWhenStopped = true
        
        let webView = WKWebView()
        context.coordinator.indicator = indicator
        webView.navigationDelegate = context.coordinator
        applyIndicator(for: webView, indicator: indicator)
        let request = URLRequest(url: url)
        webView.load(request)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // 화면이 다시 그려질 때마다 불리므로 여기서 다시 불러오지 않는다.
        // 같은 화면에서 `url`이 바뀌는 경우는 없다 (행마다 새 화면이 push된다)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    private func applyIndicator(for webView: WKWebView, indicator: UIActivityIndicatorView) {
        webView.addSubview(indicator)
        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: webView.centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: webView.centerYAnchor)
        ])
    }
    
    final class Coordinator: NSObject, WKNavigationDelegate {
        weak var indicator: UIActivityIndicatorView?
        
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            indicator?.startAnimating()
        }
        
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            indicator?.stopAnimating()
        }
        
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
            indicator?.stopAnimating()
        }
        
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
            indicator?.stopAnimating()
        }
    }
}
