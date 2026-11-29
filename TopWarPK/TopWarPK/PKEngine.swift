import SwiftUI
import WebKit

// ============================================================
// PKEngine：持有 WKWebView 与注入状态，对外暴露运行脚本 / 日志
// ============================================================
@MainActor
final class PKEngine: ObservableObject {
    @Published var logLines: [String] = []
    @Published var ready = false
    @Published var statusText = "启动中"

    weak var webView: WKWebView?

    private let gameURL = URL(string: "https://warh5.rivergame.net/webgame/index.html")!

    var currentURLString: String { webView?.url?.absoluteString ?? "-" }

    func load() {
        webView?.load(URLRequest(url: gameURL))
    }

    func reload() {
        ready = false
        statusText = "重载中"
        logLines.removeAll()
        load()
    }

    func append(_ s: String) {
        logLines.append(s)
        if logLines.count > 400 { logLines.removeFirst(logLines.count - 400) }
        // 从注入脚本上报的状态里粗略推导
        if s.contains("require-ready") { statusText = "已拿到 __require" }
        if s.contains("inject.js-executed") { statusText = "注入成功"; ready = true }
        if s.contains("boot-error") || s.contains("MISSING") { statusText = "注入失败" }
        if s.contains("require-timeout") { statusText = "等待超时" }
    }

    // ---- 调试用：直接在页面里跑一段 JS，结果回日志 ----
    func evalInPage(_ js: String) {
        webView?.evaluateJavaScript(js) { result, error in
            Task { @MainActor in
                if let e = error {
                    self.append("[eval-err] \(e.localizedDescription)")
                } else {
                    self.append("[eval] \(String(describing: result))")
                }
            }
        }
    }

    // ---- 探测页内状态 ----
    func probeState() {
        evalInPage("""
        JSON.stringify({
          href: location.href,
          hasRequire: typeof window.__require === 'function',
          hasFiles: typeof window.__PK_FILES === 'object',
          fileCount: window.__PK_FILES ? Object.keys(window.__PK_FILES).length : -1,
          hasHelper: typeof window.helper !== 'undefined',
          hasPro: typeof window.helper !== 'undefined' && !!helper.pro,
          proKeys: (window.helper && helper.pro) ? Object.keys(helper.pro).length : -1,
          hasMenu: !!document.querySelector('#helper-menu, .helper-menu, [id*="helper"]')
        })
        """)
    }

    // ---- 直接注入 inject.js（不依赖 hook 的时机）----
    func forceInject() {
        evalInPage("""
        (function(){
          try{
            if(!window.__PK_FILES || !window.__PK_FILES['inject.js']) return 'no-files';
            if(typeof window.__require !== 'function') return 'no-require';
            (0,eval)(window.__PK_FILES['inject.js']);
            return 'ok';
          }catch(e){ return 'err: '+String(e); }
        })()
        """)
    }

    // ---- 列出页面里 helper.pro 的模块名 ----
    func listModules() {
        evalInPage("""
        (function(){
          try{
            if(!window.helper) return 'no-helper';
            var out={misc:[],top:[]};
            var p=helper.pro||{};
            for(var k in p){ if(k==='misc') continue; out.top.push(k); }
            if(p.misc){ for(var m in p.misc) out.misc.push(m); }
            return JSON.stringify({top:out.top.length, misc:out.misc.length, miscNames:out.misc.slice(0,50)});
          }catch(e){ return 'err:'+String(e); }
        })()
        """)
    }
}

// ============================================================
// PKWebView：SwiftUI 封装
// ============================================================
struct PKWebView: UIViewRepresentable {
    @ObservedObject var engine: PKEngine

    func makeCoordinator() -> Coordinator { Coordinator(engine: engine) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()

        let ucc = WKUserContentController()
        ucc.add(context.coordinator, name: "pkLog")

        // 1) 资源表（documentStart，主世界）
        let filesJson: String
        if let data = try? JSONSerialization.data(withJSONObject: PKResources.files),
           let s = String(data: data, encoding: .utf8) {
            filesJson = s
        } else { filesJson = "{}" }

        ucc.addUserScript(WKUserScript(source: "window.__PK_FILES = \(filesJson);",
                                       injectionTime: .atDocumentStart,
                                       forMainFrameOnly: false))

        // 1.5) chrome.* 垫片
        // 扩展代码里有 chrome.runtime.getURL / onMessage，iOS 没有该对象。
        // 资源已内联进 __PK_FILES，所以 getURL 只返回文件名即可。
        let chromeShim = """
        window.chrome = window.chrome || {};
        window.chrome.runtime = window.chrome.runtime || {};
        window.chrome.runtime.getURL = function (p) { return String(p || ""); };
        window.chrome.runtime.onMessage = window.chrome.runtime.onMessage || { addListener: function () {} };
        window.chrome.runtime.sendMessage = function () {};
        window.chrome.storage = window.chrome.storage || {
            local: {
                get: function (k, cb) { if (typeof cb === "function") cb({}); },
                set: function (o, cb) { if (typeof cb === "function") cb(); }
            }
        };
        """
        ucc.addUserScript(WKUserScript(source: chromeShim,
                                       injectionTime: .atDocumentStart,
                                       forMainFrameOnly: false))

        // 2) hook.js：等 __require 就绪后 eval inject.js
        if let hook = loadHook() {
            ucc.addUserScript(WKUserScript(source: hook,
                                           injectionTime: .atDocumentStart,
                                           forMainFrameOnly: false))
        } else {
            engine.append("[PK] hook.js 未打进 bundle！注入将不会发生")
        }

        cfg.userContentController = ucc
        cfg.websiteDataStore = .default()
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = true
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: cfg)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false
        // 伪装移动 Safari，避免游戏判定为非移动端
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        webView.scrollView.bounces = false
        webView.isOpaque = false
        webView.backgroundColor = .black

        engine.webView = webView
        engine.load()
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    private func loadHook() -> String? {
        guard let p = Bundle.main.path(forResource: "hook", ofType: "js") else { return nil }
        return try? String(contentsOfFile: p, encoding: .utf8)
    }

    // ============================================================
    class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
        let engine: PKEngine
        init(engine: PKEngine) { self.engine = engine }

        func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
            let body = String(describing: message.body)
            Task { @MainActor in self.engine.append(body) }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                self.engine.append("[PK] 页面加载完成: \(webView.url?.absoluteString ?? "")")
                self.engine.probeState()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in self.engine.append("[PK] 加载失败: \(error.localizedDescription)") }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in self.engine.append("[PK] 预加载失败: \(error.localizedDescription)") }
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
            return nil
        }
    }
}
