// 打包脚本：把扩展 js 转成 Swift 字符串字典，生成 PKResources.swift
// 用法：node pack.cjs [源目录] [输出 Swift 文件]
// 说明：二进制转 hex 后写进 Swift 的 [String: Data]，运行时按 UTF-8 解码。
//       这样 Swift 源码里只有纯 ASCII，不会有任何转义 / 编码陷阱。
const fs = require('fs');
const path = require('path');

const SRC = process.argv[2] || 'D:\\topwar_custom_extension';
const OUT = process.argv[3] || path.join(__dirname, 'TopWarPK', 'TopWarPK', 'PKResources.swift');

// inject.js 会按顺序 eval 这些文件，必须全部内联提供
const FILES = [
  'inject.js',
  'topwar5140.js',
  'topwar.js',
  'jquery.min.js',
  'jquery-ui.min.js',
  'jquery.ui.touch-punch.min.js',
];

let body = '';
let total = 0;
const stats = [];

for (const f of FILES) {
  const p = path.join(SRC, f);
  if (!fs.existsSync(p)) {
    console.log('  !! 缺失: ' + f);
    continue;
  }
  const buf = fs.readFileSync(p);
  total += buf.length;
  stats.push([f, buf.length]);
  console.log('  + ' + f + '  ' + buf.length + ' bytes');
  body += '        "' + f + '": Data(hex: "' + buf.toString('hex') + '"),\n';
}

const ts = new Date().toISOString();
const list = stats.map(s => '//   ' + s[0] + ' = ' + s[1] + ' bytes').join('\n');

const swift = `import Foundation

// ============================================================
// 自动生成，请勿手改。由 ios_pk/pack.cjs 生成。
// 生成时间: ${ts}
// 资源合计: ${total} bytes
${list}
// ============================================================

extension Data {
    init(hex: String) {
        var bytes = [UInt8]()
        let chars = Array(hex)
        var i = 0
        while i + 1 < chars.count {
            if let b = UInt8(String(chars[i...i+1]), radix: 16) { bytes.append(b) }
            i += 2
        }
        self.init(bytes)
    }

    var utf8Text: String? { String(data: self, encoding: .utf8) }
}

enum PKResources {
    static let rawFiles: [String: Data] = [
${body}    ]

    /// 解码后的 [文件名: 源码字符串]
    static let files: [String: String] = {
        var out: [String: String] = [:]
        for (k, v) in rawFiles {
            if let s = v.utf8Text { out[k] = s } else { print("[PK] \\(k) 不是有效 UTF-8") }
        }
        return out
    }()
}
`;

fs.mkdirSync(path.dirname(OUT), { recursive: true });
fs.writeFileSync(OUT, swift, 'utf8');
console.log('\n完成 -> ' + OUT);
console.log('合计 ' + total + ' bytes, Swift 文件 ' + fs.statSync(OUT).size + ' bytes');
