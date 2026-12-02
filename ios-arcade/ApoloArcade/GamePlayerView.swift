import SwiftUI
import WebKit

struct GamePlayerView: View {
    let game: Game
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var reloadToken = UUID()
    @State private var isLoading = true

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()

            if let url = store.launchURL(for: game) {
                GameWebView(url: url, isLocal: !isWeb, isLoading: $isLoading)
                    .id(reloadToken)
                    .ignoresSafeArea()
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill").font(.largeTitle)
                    Text("No se encontró el archivo de este juego.")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if isLoading && isWeb {
                ProgressView().tint(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            HStack(spacing: 10) {
                Button { dismiss() } label: { Image(systemName: "xmark") }
                    .accessibilityLabel("Cerrar juego")
                Button { reloadToken = UUID() } label: { Image(systemName: "arrow.clockwise") }
                    .accessibilityLabel("Reiniciar juego")
            }
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .buttonStyle(CircleButtonStyle())
            .padding(.leading, 14)
            .padding(.top, 6)
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }

    private var isWeb: Bool {
        if case .web = game.source { return true }
        return false
    }
}

struct CircleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 36, height: 36)
            .background(.ultraThinMaterial, in: Circle())
            .opacity(configuration.isPressed ? 0.6 : 0.9)
    }
}

struct GameWebView: UIViewRepresentable {
    let url: URL
    let isLocal: Bool
    @Binding var isLoading: Bool

    func makeCoordinator() -> Coordinator { Coordinator(isLoading: $isLoading) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.backgroundColor = .black
        web.scrollView.contentInsetAdjustmentBehavior = .never
        if isLocal {
            web.scrollView.isScrollEnabled = false
            web.scrollView.bounces = false
        }
        web.allowsBackForwardNavigationGestures = !isLocal

        if url.isFileURL {
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            web.load(URLRequest(url: url))
        }
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var isLoading: Bool
        init(isLoading: Binding<Bool>) { _isLoading = isLoading }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { isLoading = true }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { isLoading = false }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { isLoading = false }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            let msg = error.localizedDescription.replacingOccurrences(of: "\"", with: "'")
            webView.loadHTMLString("""
            <html><body style="background:#000;color:#fff;font-family:-apple-system;display:flex;align-items:center;justify-content:center;height:100vh;text-align:center;padding:24px">
            <div><h2>No se pudo abrir el juego</h2><p style="opacity:.7">\(msg)</p></div></body></html>
            """, baseURL: nil)
        }
    }
}
