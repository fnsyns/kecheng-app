import SwiftUI

struct TaskInfo: Codable {
    let name: String
    let chapter: String?
    let discuss: Int?
    let quiz: Int?
    let vote: Int?
    let last: String?
}

struct ProgressResponse: Codable {
    let code: Int
    let tasks: [TaskInfo]?
}

struct ContentView: View {
    @State private var server = UserDefaults.standard.string(forKey: "server") ?? "http://192.168.1.100:8003"
    @State private var status = "点击「刷新」查看进度"
    @State private var loading = false
    @State private var firstName = ""

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                TextField("服务器地址 (http://IP:8003)", text: $server)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
                    .onChange(of: server) { v in UserDefaults.standard.set(v, forKey: "server") }

                HStack {
                    Button { load() } label: {
                        Label("刷新", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(loading)

                    Button { stop() } label: {
                        Label("停止", systemImage: "stop.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                    .disabled(loading)
                }

                if !firstName.isEmpty {
                    Text("当前任务: \(firstName)").font(.headline)
                }

                ScrollView {
                    Text(status)
                        .font(.system(size: 13, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
            }
            .padding()
            .navigationTitle("🎓 刷课助手")
        }
    }

    private func load() {
        loading = true
        status = "加载中..."
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: base + "/progress/json") else {
            status = "地址不对"; loading = false; return
        }
        URLSession.shared.dataTask(with: url) { data, _, err in
            defer { DispatchQueue.main.async { loading = false } }
            guard let data = data, err == nil else {
                DispatchQueue.main.async { status = "连接失败: \(err!.localizedDescription)" }
                return
            }
            if let d = try? JSONDecoder().decode(ProgressResponse.self, from: data) {
                let tasks = d.tasks ?? []
                var lines: [String] = []
                for t in tasks {
                    lines.append("📱 \(t.name)")
                    if let c = t.chapter { lines.append("   📖 \(c)") }
                    lines.append("   💬讨论 \(t.discuss ?? 0) · ✏️测验 \(t.quiz ?? 0) · 🗳投票 \(t.vote ?? 0)")
                    if let l = t.last { lines.append("   \(l)") }
                    lines.append("")
                }
                DispatchQueue.main.async {
                    firstName = tasks.first?.name ?? ""
                    status = tasks.isEmpty ? "暂无运行中的任务" : lines.joined(separator: "\n")
                }
            } else {
                DispatchQueue.main.async { status = "数据解析失败" }
            }
        }.resume()
    }

    private func stop() {
        loading = true
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = firstName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "\(base)/stop?name=\(name)") else { loading = false; return }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            DispatchQueue.main.async {
                loading = false
                status = (data.flatMap { String(data: $0, encoding: .utf8) }) ?? "已发送停止请求"
                load()
            }
        }.resume()
    }
}
