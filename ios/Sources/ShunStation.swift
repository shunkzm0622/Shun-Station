import SwiftUI
import WebKit
import CryptoKit
import UIKit

struct UpdateManifest: Decodable { let version: Int; let url: String; let sha256: String; let minNative: Int }

@MainActor final class Station: ObservableObject {
    @Published var status = "Ready"
    @Published var version = 1
    @Published var checking = false
    let web = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
    private let defaults = UserDefaults.standard
    private let manifestURL = URL(string: "https://shunkzm0622.github.io/Shun-Station/web-update.json")!
    private var cached: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("station-update.json") }
    private struct Package: Codable { let version: Int; let html: String }
    func start() {
        web.isOpaque = false; web.backgroundColor = .black; web.scrollView.backgroundColor = .black
        if let data = try? Data(contentsOf: cached), let p = try? JSONDecoder().decode(Package.self, from: data), p.version >= 1 {
            version = p.version; web.loadHTMLString(p.html, baseURL: manifestURL.deletingLastPathComponent())
        } else { reset() }
    }
    func reset() {
        try? FileManager.default.removeItem(at: cached); version = 1
        if let u = Bundle.main.url(forResource: "index", withExtension: "html"), let html = try? String(contentsOf: u, encoding: .utf8) { web.loadHTMLString(html, baseURL: manifestURL.deletingLastPathComponent()) }
        status = "Bundled version restored"
    }
    func check(automatic: Bool = false) async {
        if checking { return }
        if automatic, let last = defaults.object(forKey: "lastCheck") as? Date, Date().timeIntervalSince(last) < 86400 { return }
        checking = true; status = "Checking…"; defer { checking = false }
        do {
            let (data,response) = try await URLSession.shared.data(from: manifestURL)
            guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 16384 else { throw UpdateError.invalid }
            let m = try JSONDecoder().decode(UpdateManifest.self, from: data)
            defaults.set(Date(), forKey: "lastCheck")
            guard m.version > version else { status = "Up to date"; return }
            guard m.minNative <= 1 else { status = "New IPA required"; return }
            guard let u = URL(string: m.url, relativeTo: manifestURL)?.absoluteURL, u.scheme == "https", u.host == manifestURL.host, u.path.hasPrefix("/Shun-Station/") else { throw UpdateError.invalid }
            let (bytes,reply) = try await URLSession.shared.data(from:u)
            guard (reply as? HTTPURLResponse)?.statusCode == 200, reply.url?.host == u.host, bytes.count <= 2_000_000, SHA256.hash(data: bytes).map({String(format:"%02x",$0)}).joined() == m.sha256.lowercased(), let html = String(data:bytes,encoding:.utf8) else { throw UpdateError.invalid }
            let p = Package(version:m.version,html:html)
            try FileManager.default.createDirectory(at: cached.deletingLastPathComponent(),withIntermediateDirectories:true)
            try JSONEncoder().encode(p).write(to:cached,options:.atomic)
            version=m.version; web.loadHTMLString(html,baseURL:manifestURL.deletingLastPathComponent()); status="Updated to \(version)"
        } catch { status="Update unavailable; current version kept" }
    }
    enum UpdateError: Error { case invalid }
}
struct WebPane: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
@main struct ShunStation: App {
    @StateObject private var station = Station()
    @Environment(\.scenePhase) private var phase
    @State private var settings=false
    var body: some Scene {
        WindowGroup {
            VStack(spacing:0) {
                HStack { Text("SHUN STATION").font(.caption.bold()); Spacer(); Text("Web \(station.version)").font(.caption2).foregroundColor(.secondary); Button { settings=true } label: { Image(systemName:"gearshape") } }
                    .padding(.horizontal,14).padding(.vertical,6)
                WebPane(web:station.web)
            }.background(Color.black).preferredColorScheme(.dark)
            .onAppear { station.start(); UIApplication.shared.isIdleTimerDisabled=true; Task { await station.check(automatic:true) } }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled=false }
            .onChange(of:phase) { p in if p == .active { Task { await station.check(automatic:true) } } }
            .sheet(isPresented:$settings) { VStack(spacing:18) { Text("Cập nhật").font(.title2.bold()); Text(station.status); Text("Web build \(station.version) · Native 1").font(.caption); Button("Kiểm tra cập nhật") { Task { await station.check() } }.disabled(station.checking); Button("Khôi phục giao diện gốc") { station.reset() }.disabled(station.checking); Button("Đóng") { settings=false } }.padding() }
        }
    }
}
