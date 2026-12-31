import SwiftUI

// MARK: - 主题色
enum AccentTheme: String, CaseIterable, Identifiable {
    case blue, purple, pink, orange, green, teal, indigo, mint

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .blue: return Color(red: 0.25, green: 0.55, blue: 1.00)
        case .purple: return Color(red: 0.62, green: 0.40, blue: 0.95)
        case .pink: return Color(red: 1.00, green: 0.35, blue: 0.60)
        case .orange: return Color(red: 1.00, green: 0.55, blue: 0.25)
        case .green: return Color(red: 0.25, green: 0.80, blue: 0.45)
        case .teal: return Color(red: 0.15, green: 0.75, blue: 0.80)
        case .indigo: return Color(red: 0.45, green: 0.45, blue: 0.95)
        case .mint: return Color(red: 0.40, green: 0.90, blue: 0.75)
        }
    }

    var name: String {
        switch self {
        case .blue: return "海蓝"
        case .purple: return "星紫"
        case .pink: return "樱粉"
        case .orange: return "暖橙"
        case .green: return "青绿"
        case .teal: return "湖蓝绿"
        case .indigo: return "靛蓝"
        case .mint: return "薄荷"
        }
    }
}

// MARK: - 液态玻璃卡片
struct GlassCard<Content: View>: View {
    @ViewBuilder var content: Content
    var accent: Color

    init(accent: Color, @ViewBuilder content: () -> Content) {
        self.accent = accent
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(.ultraThinMaterial)
                    // 层1: 顶部镜面高光(玻璃反光)
                    .overlay(
                        LinearGradient(colors: [.white.opacity(0.14), .white.opacity(0.0)],
                                       startPoint: .top, endPoint: .center)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                            .allowsHitTesting(false)
                    )
                    // 层2: 左上角高光斑(镜面反射点)
                    .overlay(
                        Ellipse()
                            .fill(LinearGradient(colors: [.white.opacity(0.22), .white.opacity(0.0)],
                                                 startPoint: .top, endPoint: .bottom))
                            .frame(width: 150, height: 60)
                            .blur(radius: 18)
                            .offset(x: -70, y: -85)
                            .allowsHitTesting(false)
                    )
                    // 层3: 折射外描边(亮)
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(
                                LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.08), accent.opacity(0.25)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 1.2
                            )
                    )
                    // 层4: 内侧暗边(玻璃厚度感)
                    .overlay(
                        RoundedRectangle(cornerRadius: 25, style: .continuous)
                            .stroke(Color.black.opacity(0.18), lineWidth: 0.5)
                            .blur(radius: 0.5)
                    )
                    .shadow(color: accent.opacity(0.30), radius: 20, y: 10)
                    .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
            )
    }
}


// MARK: - 环境流光背景(光斑缓慢漂移)
struct AmbientBackground: View {
    var accent: Color
    @State private var drift = false

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.08)
                .ignoresSafeArea()
            // 主光斑(右上)
            RadialGradient(colors: [accent.opacity(0.45), .clear],
                           center: .topLeading, startRadius: 20, endRadius: 500)
                .ignoresSafeArea()
            // 副光斑(左下, 缓慢漂移)
            RadialGradient(colors: [accent.opacity(0.22), .clear],
                           center: .bottomTrailing, startRadius: 50, endRadius: 450)
                .ignoresSafeArea()
                .offset(x: drift ? 60 : -60, y: drift ? -40 : 40)
            // 第三光斑(中央微光)
            RadialGradient(colors: [Color.purple.opacity(0.12), .clear],
                           center: .center, startRadius: 10, endRadius: 400)
                .ignoresSafeArea()
                .scaleEffect(drift ? 1.15 : 0.95)
                .offset(x: drift ? -50 : 50)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
    }
}

// MARK: - 数据模型
struct SavedAccount: Codable {
    let user: String
    let pass: String
}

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

// MARK: - 主界面
struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var hSize
    @AppStorage("server") private var server = "http://192.168.1.100:8003"
    @AppStorage("accent") private var accentRaw = "blue"
    @State private var status = "点击「刷新」查看进度"
    @State private var loading = false
    @State private var tasks: [TaskInfo] = []
    @State private var showSettings = false
    @AppStorage("xxt_user") private var xxtUser = ""
    @AppStorage("xxt_pass") private var xxtPass = ""
    @AppStorage("loopMode") private var loopMode = true
    @State private var courses: [(String, String, Bool)] = []   // (id, name, selected)
    @State private var coursePct: [(String, Int, Int, Int)] = [] // (name, done, total, pct)
    @State private var msg = ""
    @State private var savedAccounts: [SavedAccount] = []
    @State private var tab = 0
    @State private var icveAccounts: [String] = []
    @State private var icveAcct = ""
    @State private var icveFunc = "speed"
    @State private var icveCourses: [(Int, String, String, Bool)] = []
    @State private var icveMsg = ""
    @State private var acctProgress: [String: (Int, Int, Int)] = [:]   // user -> (done, total, pct)
    @State private var acctRunning: [String: Bool] = [:]               // user -> 是否有任务运行
    @State private var selectedAccount: String? = nil                  // 点开的账号(看详情)
    @Namespace private var tabNS

    private var accent: Color {
        AccentTheme(rawValue: accentRaw)?.color ?? .blue
    }

    var consoleView: some View {
        NavigationView {
            ZStack {
                AmbientBackground(accent: accent)

                ScrollView {
                    Group {
                        if hSize == .regular {
                            // iPad: 双列布局(全部卡片)
                            HStack(alignment: .top, spacing: 18) {
                                VStack(spacing: 18) { loginCard; serverCard }
                                VStack(spacing: 18) { icveCard; startCard
                                    if !tasks.isEmpty { overviewCard }
                                    if !coursePct.isEmpty { pctCard }
                                    logCard
                                }
                            }
                            .padding(.horizontal, 30)
                            .frame(maxWidth: 840)
                        } else {
                            // iPhone: 单列
                            VStack(spacing: 18) {
                                loginCard
                                icveCard
                                serverCard
                                startCard
                                if !tasks.isEmpty { overviewCard }
                                if !coursePct.isEmpty { pctCard }
                                logCard
                            }
                            .padding(.horizontal, 18)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 30)
                }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("🎓 刷课助手")
                        .font(.headline)
                        .foregroundStyle(
                            LinearGradient(colors: [.white, accent],
                                           startPoint: .leading, endPoint: .trailing))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "paintpalette.fill")
                            .foregroundStyle(accent)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .preferredColorScheme(.dark)
            .sheet(isPresented: $showSettings) { settingsSheet }
            .onAppear {
                loadAccounts()
                startAutoRefresh()
                fetchIcveAccounts()
            }
        }
    }

    // 底部液态玻璃标签栏
    var body: some View {
        ZStack {
            if tab == 0 {
                consoleView
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .opacity))
            } else {
                accountView
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: tab)
        .overlay(glassTabBar, alignment: .bottom)
        .preferredColorScheme(.dark)
    }

    // 液态玻璃标签栏(滑动高亮块)
    var glassTabBar: some View {
        HStack(spacing: 0) {
            tabItemButton(0, "刷课", "play.circle.fill")
            tabItemButton(1, "账号管理", "person.crop.circle.fill")
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(
                            LinearGradient(colors: [.white.opacity(0.4), .white.opacity(0.08)],
                                           startPoint: .top, endPoint: .bottom),
                            lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
        )
        .padding(.horizontal, 60)
        .padding(.bottom, 12)
    }

    func tabItemButton(_ idx: Int, _ title: String, _ icon: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                tab = idx
                if idx == 1 { refreshAllAcctProgress() }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 15))
                if tab == idx {
                    Text(title).font(.system(size: 14, weight: .semibold))
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .foregroundStyle(tab == idx ? .white : .white.opacity(0.45))
            .background {
                if tab == idx {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(LinearGradient(colors: [accent, accent.opacity(0.75)], startPoint: .top, endPoint: .bottom))
                        .shadow(color: accent.opacity(0.5), radius: 8, y: 3)
                        .matchedGeometryEffect(id: "tabpill", in: tabNS)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // 账号管理页(独立页)
    var accountView: some View {
        NavigationView {
            ZStack {
                AmbientBackground(accent: accent)
                ScrollView {
                    VStack(spacing: 18) {
                        accountCard
                        tipsCard
                    }
                    .padding(.horizontal, hSize == .regular ? 30 : 18)
                    .frame(maxWidth: hSize == .regular ? 640 : .infinity)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("账号管理")
            .navigationBarTitleDisplayMode(.inline)
            .preferredColorScheme(.dark)
        }
    }

    // 使用说明卡
    private var tipsCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 8) {
                Label("使用说明", systemImage: "lightbulb.fill")
                    .font(.caption).foregroundStyle(accent)
                Text("1. 在「刷课」页填学习通手机号密码\n2. 点「保存当前账号」存到这里\n3. 多个账号点「使用」一键切换\n4. 切换后去「刷课」页启动任务")
                    .font(.caption).foregroundStyle(.white.opacity(0.7))
                    .lineSpacing(4)
            }
        }
    }



    // 账号管理卡(带实时进度, 点击看详情)
    private var accountCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 14) {
                Label("账号管理", systemImage: "person.crop.circle.fill")
                    .font(.caption).foregroundStyle(accent)
                if savedAccounts.isEmpty {
                    Text("暂无保存的账号, 填好账密后点「保存当前账号」")
                        .font(.caption).foregroundStyle(.white.opacity(0.45))
                }
                ForEach(savedAccounts.indices, id: \.self) { i in
                    let user = savedAccounts[i].user
                    let prog = acctProgress[user]
                    let running = acctRunning[user] == true
                    VStack(alignment: .leading, spacing: 8) {
                        // 账号行(点击展开详情)
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                selectedAccount = selectedAccount == user ? nil : user
                            }
                            if selectedAccount != user { loadPctFor(user, savedAccounts[i].pass) }
                        } label: {
                            HStack(spacing: 10) {
                                // 状态圆点(呼吸动画)
                                Circle()
                                    .fill(running ? Color.green : Color.gray.opacity(0.5))
                                    .frame(width: 9, height: 9)
                                    .shadow(color: running ? .green : .clear, radius: 4)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(user).font(.subheadline).foregroundColor(.white)
                                    Text(running ? "运行中" : (prog != nil ? "已停止" : "未运行"))
                                        .font(.caption2)
                                        .foregroundStyle(running ? Color.green : .white.opacity(0.45))
                                }
                                Spacer()
                                // 百分比
                                if let p = prog {
                                    Text("\(p.2)%").font(.headline).foregroundStyle(accent)
                                }
                                Image(systemName: selectedAccount == user ? "chevron.up" : "chevron.down")
                                    .font(.caption).foregroundStyle(.white.opacity(0.4))
                            }
                        }
                        .buttonStyle(.plain)

                        // 进度条(有数据就显示)
                        if let p = prog {
                            ProgressView(value: Double(p.2), total: 100)
                                .tint(p.2 >= 100 ? .green : accent)
                            Text("\(p.0)/\(p.1) 章节")
                                .font(.caption2).foregroundStyle(.white.opacity(0.5))
                        }

                        // 展开的详情(操作按钮)
                        if selectedAccount == user {
                            HStack(spacing: 10) {
                                Button {
                                    xxtUser = user
                                    xxtPass = savedAccounts[i].pass
                                    tab = 0
                                    msg = "已切换到 \(user), 去刷课页启动"
                                } label: {
                                    Label("切换使用", systemImage: "arrow.uturn.left")
                                        .font(.caption).foregroundColor(.white)
                                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                                }
                                .buttonStyle(GlassButtonStyle(accent: accent, primary: true))
                                Button {
                                    savedAccounts.remove(at: i)
                                    saveAccounts()
                                } label: {
                                    Image(systemName: "trash.fill")
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 16).padding(.vertical, 8)
                                }
                                .buttonStyle(GlassButtonStyle(accent: accent, primary: false, customColor: Color(red: 0.95, green: 0.25, blue: 0.30)))
                            }
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }
                    .padding(12)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
                }
                Button {
                    guard !xxtUser.isEmpty, !xxtPass.isEmpty else {
                        msg = "先填手机号和密码再保存"; return
                    }
                    if !savedAccounts.contains(where: { $0.user == xxtUser }) {
                        savedAccounts.append(SavedAccount(user: xxtUser, pass: xxtPass))
                        saveAccounts()
                        msg = "已保存账号 \(xxtUser)"
                    } else {
                        msg = "该账号已存在"
                    }
                } label: {
                    Label("保存当前账号", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(GlassButtonStyle(accent: accent, primary: false))
            }
        }
        .onAppear { refreshAllAcctProgress() }
    }

    // 刷新所有账号的进度(串行, 每个账号查一次)
    private func refreshAllAcctProgress() {
        for acct in savedAccounts {
            loadPctFor(acct.user, acct.pass)
            checkRunning(acct.user, acct.pass)
        }
    }

    // 查单账号进度
    private func loadPctFor(_ user: String, _ pass: String) {
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        let q = "?u=\(user.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&p=\(pass.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        guard let url = URL(string: base + "/progress/pct" + q) else { return }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data,
                  let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = d["courses"] as? [[String: Any]] else { return }
            // 汇总: 所有课程章节加权
            var done = 0, total = 0
            for c in list {
                done += c["done"] as? Int ?? 0
                total += c["total"] as? Int ?? 0
            }
            let pct = total > 0 ? done * 100 / total : 0
            DispatchQueue.main.async {
                acctProgress[user] = (done, total, pct)
            }
        }.resume()
    }

    // 检查账号是否有任务在跑(看 /progress/json)
    private func checkRunning(_ user: String, _ pass: String) {
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: base + "/progress/json") else { return }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data,
                  let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tasks = d["tasks"] as? [[String: Any]] else { return }
            // 任务名是任务名(如 loop), 无法直接对账号 —— 用登录接口不行, 简化: 有任务就算运行
            let running = !tasks.isEmpty
            DispatchQueue.main.async {
                acctRunning[user] = running
            }
        }.resume()
    }

    private func loadAccounts() {
        if let data = UserDefaults.standard.data(forKey: "savedAccounts"),
           let list = try? JSONDecoder().decode([SavedAccount].self, from: data) {
            savedAccounts = list
        }
    }

    private func saveAccounts() {
        if let data = try? JSONEncoder().encode(savedAccounts) {
            UserDefaults.standard.set(data, forKey: "savedAccounts")
        }
    }

    private func startAutoRefresh() {
        // 进度: 3秒; 课程百分比: 12秒
        Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { _ in
            if !loading { load(silent: true) }
        }
        Timer.scheduledTimer(withTimeInterval: 12.0, repeats: true) { _ in
            loadPct()
        }
        // 账号页: 每 8 秒刷新所有账号进度+运行状态
        Timer.scheduledTimer(withTimeInterval: 8.0, repeats: true) { _ in
            if tab == 1 { refreshAllAcctProgress() }
        }
    }


    // 智慧职教卡
    private var icveCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 12) {
                Label("智慧职教", systemImage: "briefcase.fill")
                    .font(.caption).foregroundStyle(accent)

                if icveAccounts.isEmpty {
                    Text("无保存账号(先在 UTM 终端登录一次)")
                        .font(.caption).foregroundStyle(.white.opacity(0.45))
                } else {
                    // 账号选择
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(icveAccounts, id: \.self) { a in
                                Button {
                                    icveAcct = a
                                    fetchIcveCourses()
                                } label: {
                                    Text(a)
                                        .font(.caption).foregroundColor(.white)
                                        .padding(.horizontal, 12).padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14)
                                                .fill(icveAcct == a ? AnyShapeStyle(accent) : AnyShapeStyle(.white.opacity(0.12)))
                                        )
                                }
                            }
                        }
                    }

                    // 功能选项(4个)
                    HStack(spacing: 8) {
                        icveFuncBtn("speed", "🎯 刷课")
                        icveFuncBtn("hang", "⏱ 挂时长")
                        icveFuncBtn("sign", "✅ 签到")
                        icveFuncBtn("delete", "🗑 删讨论")
                    }

                    // 课程列表
                    if !icveCourses.isEmpty {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 0) {
                                ForEach(icveCourses.indices, id: \.self) { i in
                                    Button {
                                        icveCourses[i].3.toggle()
                                    } label: {
                                        HStack {
                                            Image(systemName: icveCourses[i].3 ? "checkmark.circle.fill" : "circle")
                                                .foregroundColor(icveCourses[i].3 ? accent : .white.opacity(0.4))
                                            Text("[\(icveCourses[i].2)] \(icveCourses[i].1)")
                                                .font(.caption).foregroundColor(.white)
                                            Spacer()
                                        }
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: 140)
                    }

                    Button { startIcve() } label: {
                        Label("启动智慧职教任务", systemImage: "play.fill")
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                    }
                    .buttonStyle(GlassButtonStyle(accent: accent, primary: true))
                    .disabled(icveAcct.isEmpty)

                    if !icveMsg.isEmpty { Text(icveMsg).font(.caption).foregroundStyle(accent) }
                }
            }
        }
    }

    private func icveFuncBtn(_ f: String, _ label: String) -> some View {
        Button {
            icveFunc = f
        } label: {
            Text(label)
                .font(.caption).foregroundColor(.white)
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(icveFunc == f ? AnyShapeStyle(accent) : AnyShapeStyle(.white.opacity(0.12)))
                )
        }
    }

    private func fetchIcveAccounts() {
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: base + "/icve/accounts") else { return }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data,
                  let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = d["accounts"] as? [String] else { return }
            DispatchQueue.main.async {
                icveAccounts = list
                if icveAcct.isEmpty { icveAcct = list.first ?? "" }
                if !icveAcct.isEmpty { fetchIcveCourses() }
            }
        }.resume()
    }

    private func fetchIcveCourses() {
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        let q = icveAcct.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: base + "/icve/courses?name=\(q)") else { return }
        var req = URLRequest(url: url); req.timeoutInterval = 30
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data = data,
                  let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = d["courses"] as? [[String: Any]] else { return }
            DispatchQueue.main.async {
                icveCourses = list.map { ($0["i"] as? Int ?? 0, $0["name"] as? String ?? "",
                                          $0["type"] as? String ?? "", false) }
            }
        }.resume()
    }

    private func startIcve() {
        let sel = icveCourses.filter { $0.3 }.map { String($0.0) }.joined(separator: ",")
        icveMsg = "启动中..."
        postForm("/icve/start", ["name": icveAcct, "func": icveFunc, "course": sel.isEmpty ? "." : sel]) { data in
            let text = String(data: data, encoding: .utf8) ?? ""
            DispatchQueue.main.async {
                if let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let m = d["msg"] as? String {
                    icveMsg = (d["ok"] as? Bool == true ? "✅ " : "❌ ") + m
                } else {
                    icveMsg = text
                }
            }
        }
    }

    // 登录卡
    private var loginCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 12) {
                Label("学习通账号", systemImage: "person.fill")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
                TextField("手机号", text: $xxtUser)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.plain).foregroundColor(.white)
                    .padding(12).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                SecureField("密码", text: $xxtPass)
                    .textFieldStyle(.plain).foregroundColor(.white)
                    .padding(12).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // 启动卡(选课+循环开关+启动)
    private var startCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 12) {
                Label("启动刷课", systemImage: "play.fill")
                    .font(.caption).foregroundStyle(accent)
                HStack {
                    Text("循环刷课(直到全部完成)").font(.subheadline).foregroundColor(.white)
                    Spacer()
                    Toggle("", isOn: $loopMode)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(accent)
                }

                Button { fetchCourses() } label: {
                    Label(courses.isEmpty ? "获取课程列表" : "重新获取", systemImage: "list.bullet")
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(GlassButtonStyle(accent: accent, primary: false))

                ForEach(courses.indices, id: \.self) { i in
                    Button {
                        courses[i].2.toggle()
                    } label: {
                        HStack {
                            Image(systemName: courses[i].2 ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(courses[i].2 ? accent : .white.opacity(0.4))
                            Text(courses[i].1).font(.subheadline).foregroundColor(.white)
                            Spacer()
                        }
                    }
                }

                Button { start() } label: {
                    Label("启动任务", systemImage: "rocket.fill")
                        .font(.system(size: 16, weight: .bold))
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                }
                .buttonStyle(GlassButtonStyle(accent: accent, primary: true))
                .disabled(xxtUser.isEmpty || xxtPass.isEmpty)
                .opacity(xxtUser.isEmpty || xxtPass.isEmpty ? 0.5 : 1)

                if !msg.isEmpty { Text(msg).font(.caption).foregroundStyle(accent) }
            }
        }
    }

    // 进度条卡
    private var pctCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 14) {
                Label("课程进度", systemImage: "chart.bar.fill")
                    .font(.caption).foregroundStyle(accent)
                ForEach(coursePct.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(coursePct[i].0).font(.subheadline).foregroundColor(.white)
                            Spacer()
                            Text("\(coursePct[i].1)/\(coursePct[i].2) (\(coursePct[i].3)%)")
                                .font(.caption).foregroundStyle(.white.opacity(0.6))
                        }
                        ProgressView(value: Double(coursePct[i].3), total: 100)
                            .tint(coursePct[i].3 >= 100 ? .green : accent)
                    }
                }
                Button { loadPct() } label: {
                    Label("刷新进度", systemImage: "arrow.clockwise").font(.caption).foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                }
                .buttonStyle(GlassButtonStyle(accent: accent, primary: true))
            }
        }
    }

    private func fetchCourses() {
        msg = "获取课程中..."
        postForm("/courses", ["u": xxtUser, "p": xxtPass]) { data in
            guard let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = d["courses"] as? [[String: Any]] else {
                DispatchQueue.main.async { msg = "获取失败" }
                return
            }
            DispatchQueue.main.async {
                courses = list.map { (String($0["id"] as? String ?? ""), $0["name"] as? String ?? "", false) }
                msg = courses.isEmpty ? "没有课程" : "已加载 \(courses.count) 门课, 勾选后启动"
            }
        }
    }

    private func start() {
        let sel = courses.filter { $0.2 }.map { $0.0 }.joined(separator: ",")
        msg = "启动中..."
        postForm("/start", ["u": xxtUser, "p": xxtPass, "l": sel,
                            "s": "2.0", "loop": loopMode ? "1" : "0", "name": "loop"]) { data in
            let text = String(data: data, encoding: .utf8) ?? ""
            DispatchQueue.main.async {
                msg = text.contains("已启动") ? "✅ 任务已启动" : text
                loadPct()
            }
        }
    }

    private func loadPct() {
        guard !xxtUser.isEmpty, !xxtPass.isEmpty else { return }
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        let q = "?u=\(xxtUser.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&p=\(xxtPass.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        guard let url = URL(string: base + "/progress/pct" + q) else { return }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data,
                  let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = d["courses"] as? [[String: Any]] else { return }
            DispatchQueue.main.async {
                coursePct = list.map { ($0["name"] as? String ?? "", $0["done"] as? Int ?? 0,
                                        $0["total"] as? Int ?? 0, $0["pct"] as? Int ?? 0) }
            }
        }.resume()
    }

    private func postForm(_ path: String, _ fields: [String: String], done: @escaping (Data) -> Void) {
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: base + path) else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = fields.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }.joined(separator: "&")
        req.httpBody = body.data(using: .utf8)
        URLSession.shared.dataTask(with: req) { data, _, err in
            DispatchQueue.main.async {
                if let err = err { msg = "失败: \(err.localizedDescription)" }
                else if let data = data { done(data) }
            }
        }.resume()
    }

    // 服务器卡片
    private var serverCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 12) {
                Label("服务器", systemImage: "server.rack")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                TextField("http://IP:8003", text: $server)
                    .textFieldStyle(.plain)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.white)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(12)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))

                HStack(spacing: 12) {
                    Button { load() } label: {
                        HStack {
                            if loading { ProgressView().tint(.white) }
                            else { Image(systemName: "arrow.clockwise") }
                            Text("刷新")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(GlassButtonStyle(accent: accent, primary: true))
                    .disabled(loading)

                    Button { stop() } label: {
                        HStack { Image(systemName: "stop.fill"); Text("停止") }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(GlassButtonStyle(accent: accent, primary: false, customColor: Color(red: 0.95, green: 0.25, blue: 0.30)))
                    .disabled(loading)
                }
            }
        }
        .onChange(of: server) { v in UserDefaults.standard.set(v, forKey: "server") }
        .jellyAppear(delay: 0)
    }

    // 概览卡片
    private var overviewCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 14) {
                if let t = tasks.first {
                    HStack {
                        Circle().fill(accent).frame(width: 9, height: 9)
                        Text(t.name).font(.headline).foregroundColor(.white)
                        Spacer()
                        Text("运行中").font(.caption).foregroundStyle(accent)
                    }
                    if let c = t.chapter {
                        Label(c, systemImage: "book.fill")
                            .font(.subheadline).foregroundStyle(.white.opacity(0.75))
                    }
                    HStack(spacing: 0) {
                        metric("💬", "讨论", t.discuss ?? 0)
                        metric("✏️", "测验", t.quiz ?? 0)
                        metric("🗳", "投票", t.vote ?? 0)
                    }
                }
            }
        }
        .jellyAppear(delay: 0.12)
    }

    private func metric(_ icon: String, _ label: String, _ value: Int) -> some View {
        VStack(spacing: 4) {
            Text(icon).font(.title3)
            Text("\(value)").font(.title2.bold()).foregroundColor(.white)
            Text(label).font(.caption2).foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
    }

    // 日志卡片
    private var logCard: some View {
        GlassCard(accent: accent) {
            VStack(alignment: .leading, spacing: 8) {
                Label("实时动态", systemImage: "bolt.fill")
                    .font(.caption).foregroundStyle(accent)
                Text(status)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
        }
        .jellyAppear(delay: 0.22)
    }

    // 设置面板: 主题色
    private var settingsSheet: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("主题色")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 18) {
                    ForEach(AccentTheme.allCases) { theme in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                accentRaw = theme.rawValue
                            }
                        } label: {
                            VStack(spacing: 6) {
                                ZStack {
                                    Circle()
                                        .fill(theme.color)
                                        .frame(width: 52, height: 52)
                                        .overlay(Circle().stroke(.white.opacity(0.3), lineWidth: 1))
                                    if accentRaw == theme.rawValue {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                }
                                Text(theme.name).font(.caption2)
                                    .foregroundColor(.white.opacity(0.7))
                            }
                        }
                    }
                }

                Spacer()
                Text("液态玻璃 · 主题跟随即时生效")
                    .font(.caption2).foregroundStyle(.white.opacity(0.4))
            }
            .padding(22)
            .background(Color(red: 0.08, green: 0.09, blue: 0.12).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { showSettings = false }
                }
            }
        }
        .preferredColorScheme(.dark)
        .jellyAppear(delay: 0.05)
    }

    // 数据加载
    private func load(silent: Bool = false) {
        if !silent {
            loading = true
            status = "加载中..."
        }
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: base + "/progress/json") else {
            status = "地址不对"; loading = false; return
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        URLSession.shared.dataTask(with: req) { data, _, err in
            defer { DispatchQueue.main.async { if !silent { loading = false } } }
            guard let data = data, err == nil else {
                DispatchQueue.main.async { status = "连接失败: \(err!.localizedDescription)" }
                return
            }
            if let d = try? JSONDecoder().decode(ProgressResponse.self, from: data) {
                let list = d.tasks ?? []
                var lines: [String] = []
                for t in list {
                    lines.append("📱 \(t.name)")
                    if let c = t.chapter { lines.append("📖 \(c)") }
                    lines.append("💬\(t.discuss ?? 0) ✏️\(t.quiz ?? 0) 🗳\(t.vote ?? 0)")
                    if let l = t.last { lines.append(l) }
                    lines.append("")
                }
                DispatchQueue.main.async {
                    // 数据没变就不重绘(防卡顿)
                    let oldSig = tasks.map { "\($0.name)|\($0.discuss ?? 0)|\($0.quiz ?? 0)" }.joined()
                    let newSig = list.map { "\($0.name)|\($0.discuss ?? 0)|\($0.quiz ?? 0)" }.joined()
                    if oldSig != newSig {
                        tasks = list
                        status = list.isEmpty ? "暂无运行中的任务" : lines.joined(separator: "\n")
                    }
                }
            } else {
                DispatchQueue.main.async { status = "数据解析失败" }
            }
        }.resume()
    }

    private func stop() {
        loading = true
        let base = server.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = tasks.first?.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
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


// MARK: - 果冻动效
struct JellyAppear: ViewModifier {
    @State private var shown = false
    var delay: Double = 0

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown ? 1 : 0.86)
            .opacity(shown ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(delay)) {
                    shown = true
                }
            }
    }
}

struct JellyPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.45), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            }
    }
}

extension View {
    func jellyAppear(delay: Double = 0) -> some View {
        modifier(JellyAppear(delay: delay))
    }
}

// MARK: - 玻璃按钮样式

// MARK: - 按钮流光扫过
struct AnimatedShine: View {
    var cornerRadius: CGFloat
    @State private var x: CGFloat = -1.4
    var body: some View {
        GeometryReader { geo in
            LinearGradient(colors: [.clear, .white.opacity(0.45), .clear],
                           startPoint: .top, endPoint: .bottom)
                .frame(width: geo.size.width * 0.5)
                .offset(x: x * geo.size.width)
                .onAppear {
                    withAnimation(.linear(duration: 3.0).repeatForever(autoreverses: false)) {
                        x = 1.6
                    }
                }
        }
        .mask(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .allowsHitTesting(false)
    }
}

// MARK: - 按钮渐变色流动(hue 旋转)
struct AnimatedFill: View {
    var color: Color
    @State private var hue: Double = 0
    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(LinearGradient(colors: [color, color.opacity(0.72), color],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .hueRotation(.degrees(hue))
            .onAppear {
                withAnimation(.linear(duration: 5).repeatForever(autoreverses: true)) {
                    hue = 28
                }
            }
    }
}

struct GlassButtonStyle: ButtonStyle {
    var accent: Color
    var primary: Bool
    var customColor: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        let bg: AnyShapeStyle = {
            if let c = customColor { return AnyShapeStyle(LinearGradient(colors: [c, c.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)) }
            return primary ? AnyShapeStyle(LinearGradient(colors: [accent, accent.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(accent.opacity(0.35))
        }()
        let bgColor = customColor ?? (primary ? accent : accent.opacity(0.4))
        return configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .background(
                AnimatedFill(color: bgColor)
                    .overlay(AnimatedShine(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(.white.opacity(0.30), lineWidth: 1)
                    )
                    .shadow(color: bgColor.opacity(0.45), radius: 8, y: 3)
            )
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.32, dampingFraction: 0.45), value: configuration.isPressed)
    }
}
