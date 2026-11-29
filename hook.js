/* ============================================================
   iOS WKWebView 注入可行性验证脚本（hook.js）
   ------------------------------------------------------------
   目的：证明在 iOS WKWebView（主世界，documentStart）里能拿到
        游戏主世界的模块系统，从而 eval inject.js / topwar.js。
   做法：给 window.__require 装一个 Proxy，
        · 第 1 次被调用 → 立刻注入完整扩展（inject.js）
        · 之后照常放行，不改变任何原有行为
   同时输出一份环境探测报告，供 Mac 端核对。
   无副作用：不改游戏逻辑，只做观察与放行。
   ============================================================ */
(function () {
  'use strict';

  // ---- 环境探测（先跑，无论游戏有没有加载出来都能看到结果）----
  var report = {
    tag: '[PK-iOS-PROBE]',
    time: new Date().toISOString(),
    ua: navigator.userAgent,
    isWKWebView: !!(window.webkit && window.webkit.messageHandlers),
    origin: location.origin,
    hasLocalStorage: (function () { try { localStorage.setItem('__pk_probe', '1'); localStorage.removeItem('__pk_probe'); return true; } catch (e) { return false; } })(),
    hasXHR: typeof XMLHttpRequest === 'function',
    hasWS: typeof WebSocket === 'function',
    hasCrypto: !!(window.crypto && window.crypto.getRandomValues),
    pkFiles: typeof window.__PK_FILES === 'object' && window.__PK_FILES !== null ? Object.keys(window.__PK_FILES) : []
  };
  send(report, 'probe');

  // 注入脚本，等待游戏主世界就绪
  var injected = false;
  var tries = 0;
  var MAX_TRIES = 900; // 15 分钟（2s 一次），足够从登录加载到进游戏

  function tick() {
    tries++;
    if (injected) return;
    if (typeof window.__require !== 'function') {
      if (tries < MAX_TRIES) return setTimeout(tick, 2000);
      send({ tag: '[PK-iOS-PROBE]', stage: 'require-timeout', tries: tries }, 'error');
      return;
    }

    // __require 已就绪 → 装 Proxy，首次调用时注入
    send({ tag: '[PK-iOS-PROBE]', stage: 'require-ready', tries: tries }, 'probe');

    var origRequire = window.__require;
    window.__require = new Proxy(origRequire, {
      apply: function (target, thisArg, args) {
        var out = Reflect.apply(target, thisArg, args);
        if (!injected) {
          injected = true;
          try {
            // 恢复原函数，避免后续每次调用都走 Proxy（降低风险）
            window.__require = target;
          } catch (e) {}
          boot();
        }
        return out;
      }
    });

    // 兜底：如果 2 分钟内没人调用 __require，也照样启动
    setTimeout(function () {
      if (!injected) { injected = true; boot(); }
    }, 120000);
  }

  function boot() {
    try {
      send({ tag: '[PK-iOS-PROBE]', stage: 'boot-start' }, 'probe');
      // inject.js 用 fetch(extBase+'xxx.js') 读取各 js 文件。
      // iOS 下这些文件并不存在 http 路径，因此接管 fetch：
      // 命中 __PK_FILES 的文件名 → 直接返回源码，其余请求原样放行。
      installFetchBridge();
      // 注入优先级：先 inject.js（主逻辑），它内部会自己 eval topwar5140/topwar
      if (window.__PK_FILES && window.__PK_FILES['inject.js']) {
        (0, eval)(window.__PK_FILES['inject.js']);
        send({ tag: '[PK-iOS-PROBE]', stage: 'inject.js-executed', bytes: window.__PK_FILES['inject.js'].length }, 'ok');
      } else {
        send({ tag: '[PK-iOS-PROBE]', stage: 'inject.js-MISSING' }, 'error');
      }
    } catch (e) {
      send({ tag: '[PK-iOS-PROBE]', stage: 'boot-error', error: String(e && e.stack || e) }, 'error');
    }
  }

  // 把 __PK_FILES 里的文件伪装成 fetch 可读的响应
  function installFetchBridge() {
    if (window.__pkFetchBridged) return;
    window.__pkFetchBridged = true;
    var origFetch = window.fetch ? window.fetch.bind(window) : null;
    window.fetch = function (input, init) {
      var url = '';
      try { url = typeof input === 'string' ? input : (input && input.url) || ''; } catch (e) {}
      var base = String(url).split('?')[0].split('#')[0];
      var name = base.substring(base.lastIndexOf('/') + 1);
      var files = window.__PK_FILES || {};
      // 只有已知的内联文件才拦截，避免影响游戏自身请求
      if (Object.prototype.hasOwnProperty.call(files, name)) {
        var body = files[name];
        var fake = {
          ok: true,
          status: 200,
          statusText: 'OK',
          url: url,
          headers: { get: function () { return 'application/javascript'; } },
          text: function () { return Promise.resolve(body); },
          json: function () { try { return Promise.resolve(JSON.parse(body)); } catch (e) { return Promise.reject(e); } },
          arrayBuffer: function () { return Promise.resolve(new ArrayBuffer(0)); },
          blob: function () { return Promise.resolve(new Blob([body])); },
          clone: function () { return fake; }
        };
        return Promise.resolve(fake);
      }
      if (origFetch) return origFetch(input, init);
      return Promise.reject(new Error('fetch unavailable: ' + url));
    };
    send({ tag: '[PK-iOS-PROBE]', stage: 'fetch-bridged', files: Object.keys(window.__PK_FILES || {}) }, 'probe');
  }

  function send(obj, level) {
    try {
      var s = JSON.stringify(obj);
      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.pkLog) {
        window.webkit.messageHandlers.pkLog.postMessage(s);
      }
      console.log(obj.tag || '', s);
    } catch (e) {
      console.log('[PK-iOS-PROBE] send-fail', String(e));
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', tick);
  } else {
    tick();
  }
})();
