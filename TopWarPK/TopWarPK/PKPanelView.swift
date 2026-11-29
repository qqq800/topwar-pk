import SwiftUI

// ============================================================
// 原生控制面板：验证注入是否成功 + 调试按钮
// ============================================================
struct PKPanelView: View {
    @ObservedObject var engine: PKEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("注入状态") {
                    row("状态", engine.statusText)
                    row("已就绪", engine.ready ? "是 ✅" : "否 ❌")
                    row("当前地址", engine.currentURLString)
                }

                Section("探测") {
                    Button("探测页内状态") { engine.probeState() }
                    Button("列出已加载模块") { engine.listModules() }
                    Button("强制注入 inject.js") { engine.forceInject() }
                    Button("重新加载页面") { engine.reload() }
                }

                Section("日志（最新在下）") {
                    if engine.logLines.isEmpty {
                        Text("暂无日志").foregroundStyle(.secondary)
                    }
                    ForEach(Array(engine.logLines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 11, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("口袋助手 · iOS 验证")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).foregroundStyle(.secondary)
            Spacer()
            Text(v).multilineTextAlignment(.trailing)
        }
        .font(.system(size: 12))
    }
}
