import SwiftUI

@main
struct TopWarPKApp: App {
    @StateObject private var engine = PKEngine()
    @State private var showPanel = false

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .topTrailing) {
                PKWebView(engine: engine)
                    .ignoresSafeArea(edges: .bottom)

                // 浮标：显示注入状态 + 打开原生控制面板
                VStack(spacing: 8) {
                    Button {
                        showPanel = true
                    } label: {
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(engine.ready ? Color.green.opacity(0.85) : Color.gray.opacity(0.7)))
                    }

                    Text(engine.statusText)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.55)))
                }
                .padding(.top, 8)
                .padding(.trailing, 8)
            }
            .sheet(isPresented: $showPanel) {
                PKPanelView(engine: engine)
            }
        }
    }
}
