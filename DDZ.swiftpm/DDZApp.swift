import SwiftUI
import Foundation

@main struct DDZApp: App {
    var body: some Scene { WindowGroup { TableView() } }
}

struct TableView: View {
    @State private var name = ""
    @State private var password = ""
    @State private var token = ""
    @State private var until: Double = 0
    @State private var active = false
    @State private var busy = false
    @State private var message = ""
    @State private var hand = [Int]()
    @State private var last = [Int]()
    @State private var following = false
    @State private var team = false
    @State private var opp = 20
    @State private var result = [String]()
    let faces = ["3","4","5","6","7","8","9","10","J","Q","K","A","2","小王","大王"]
    func cards(_ ranks: [Int]) -> String { ranks.sorted().map { faces[$0-3] }.joined(separator: " ") }
    var body: some View {
        NavigationStack {
            Form {
                if token.isEmpty {
                    Section("账号登录") {
                        TextField("账号（3–32 位）", text: $name).textInputAutocapitalization(.never).autocorrectionDisabled()
                        SecureField("密码（至少 8 位）", text: $password)
                        Button("登录") { send("/auth/login") }.buttonStyle(.borderedProminent)
                        Button("注册并登录") { send("/auth/register") }
                    }
                } else {
                    Section(name) {
                        Text(active ? "会员有效至 " + Date(timeIntervalSince1970: until).formatted() : "暂无已核验的会员权益")
                        Button("刷新会员状态") { send("/member") }
                        Text("客服 QQ：2938156421").textSelection(.enabled)
                        Button("退出登录", role: .destructive) { send("/logout") }
                    }
                    if active { editor }
                }
                if busy { ProgressView() }
                if !message.isEmpty { Text(message).foregroundStyle(.secondary) }
            }.disabled(busy).navigationTitle("斗地主智囊").tint(.teal)
        }
    }
    @ViewBuilder var editor: some View {
        Section("牌局录入") {
            Picker("选择牌组", selection: $following) {
                Text("我的手牌").tag(false)
                Text("上家出牌").tag(true)
            }.pickerStyle(.segmented)
            Text("手牌：" + cards(hand)).bold()
            Text("上家：" + (last.isEmpty ? "自由出牌" : cards(last)))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5)) {
                ForEach(3...17, id: \.self) { rank in
                    Button(faces[rank-3]) {
                        if following { last.append(rank) } else { hand.append(rank) }
                    }.buttonStyle(.bordered).disabled((hand + last).filter { $0 == rank }.count >= (rank > 15 ? 1 : 4) || (following ? last : hand).count >= 20)
                }
            }
            HStack {
                Button("撤销一张") { if following { _ = last.popLast() } else { _ = hand.popLast() } }
                Spacer()
                Button("清空当前组") { if following { last = [] } else { hand = [] } }
            }.buttonStyle(.borderless)
            Toggle("上家是队友", isOn: $team).disabled(last.isEmpty)
            Stepper("对手最少剩 \(opp) 张", value: $opp, in: 1...20)
            Text("分析时仅发送牌面点数和局面参数，不读取游戏画面。").font(.caption)
            Button("分析出牌") { send("/advice") }.buttonStyle(.borderedProminent).disabled(hand.isEmpty)
        }.onChange(of: hand) { _ in result = [] }.onChange(of: last) { _ in result = [] }.onChange(of: team) { _ in result = [] }.onChange(of: opp) { _ in result = [] }
        if let best = result.first {
            Section("推荐出牌") {
                Text(best).font(.title2.bold()).foregroundStyle(.teal)
                ForEach(1..<result.count, id: \.self) { i in Text(result[i]) }
            }
        }
    }
    func reset() {
        token = ""; password = ""; active = false; until = 0; hand = []; last = []; result = []; team = false; opp = 20; following = false
    }
    @MainActor func send(_ path: String) {
        guard !busy else { return }
        busy = true; message = ""; result = []
        Task { @MainActor in
            defer { busy = false; if path == "/logout" { reset() } }
            do {
                if path.hasPrefix("/auth/") {
                    let response = try await post(path, ["username": name.trimmingCharacters(in: .whitespacesAndNewlines), "password": password])
                    guard let key = response["token"] as? String, !key.isEmpty else { throw URLError(.cannotParseResponse) }
                    token = key; password = ""
                }
                if path == "/logout" { _ = try await post(path, [:]); return }
                if path == "/advice" {
                    let r = try await post(path, ["hand":hand,"last":last,"team":team && !last.isEmpty,"opp":opp])
                    guard r["best"] is String else { throw URLError(.cannotParseResponse) }
                    result = ["best","reason","alts","counter"].compactMap { r[$0] as? String }.filter { !$0.isEmpty }
                } else {
                    active = false
                    let status = try await post("/member", [:])
                    guard let end = status["until"] as? NSNumber, let now = status["now"] as? NSNumber else { throw URLError(.cannotParseResponse) }
                    until = end.doubleValue; active = until > now.doubleValue
                }
            } catch { message = path == "/logout" ? "已在本机退出，远程注销未确认。" : error.localizedDescription }
        }
    }
    @MainActor func post(_ path: String, _ payload: [String:Any]) async throws -> [String:Any] {
        var req = URLRequest(url: URL(string:"https://191.124.153.128.sslip.io" + path)!, timeoutInterval: 15)
        req.httpMethod = "POST"; req.setValue("application/json", forHTTPHeaderField:"Content-Type")
        if !token.isEmpty { req.setValue("Bearer " + token, forHTTPHeaderField:"Authorization") }
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let session = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for:req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        let obj = (try? JSONSerialization.jsonObject(with:data)) as? [String:Any] ?? [:]
        guard code == 200 else {
            if code == 401 || (code == 403 && path == "/member") { reset() }
            throw NSError(domain:"DDZ",code:code,userInfo:[NSLocalizedDescriptionKey:obj["message"] as? String ?? "请求失败，请重试"])
        }
        return obj
    }
}
final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}
