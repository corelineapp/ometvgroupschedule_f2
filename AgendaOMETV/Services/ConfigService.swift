import Foundation
import OSLog

enum AppConfig {
    static let supabaseHost = "yktrvkyunhizbyfoxojw.supabase.co"
    /// Publishable (anon) ключ из Project Settings → API Keys. Ключи secret / service_role использовать нельзя.
    static let publishableKey = (Bundle.main.object(forInfoDictionaryKey: "SupabasePublishableKey") as? String)?
        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "AgendaOMETV", category: "WebConfig")

    static let table = "qb_yidkwg"
    static let recordID = "rj_od2d0x"

    /// Supabase REST: GET /rest/v1/{table}?id=eq.{recordID}&select=*
    static var documentURL: URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = supabaseHost
        components.path = "/rest/v1/\(table)"
        components.queryItems = [URLQueryItem(name: "id", value: "eq.\(recordID)"), URLQueryItem(name: "select", value: "*")]
        return components.url
    }

    /// Любой домен, но только https, без логина/пароля и на стандартном порту.
    static func allows(_ url: URL) -> Bool {
        guard let host = url.host(percentEncoded: false), !host.isEmpty else { return false }
        return url.scheme?.lowercased() == "https"
            && url.user == nil && url.password == nil && (url.port == nil || url.port == 443)
    }
}

@MainActor
final class ConfigStore: ObservableObject {
    enum State: Equatable {
        case loading
        case ready(URL)
        case empty
    }

    @Published private(set) var state: State = .loading

    private let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.waitsForConnectivity = true
        config.timeoutIntervalForRequest = 10
        config.httpMaximumConnectionsPerHost = 1
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }()
    private var pollTask: Task<Void, Never>?
    private var hasFetched = false

    /// Запрашивает документ один раз за запуск приложения. Если запрос прервали (уход в фон) — повторит при возврате.
    func start() {
        guard !hasFetched, pollTask == nil else { return }
        pollTask = Task { [weak self] in
            guard let self else { return }
            await self.refresh()
            if !Task.isCancelled { self.hasFetched = true }
            self.pollTask = nil
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func refresh() async {
        guard let endpoint = AppConfig.documentURL, !AppConfig.publishableKey.isEmpty else {
            AppConfig.logger.error("Supabase publishable key is not configured")
            state = .empty
            return
        }
        // Первый запрос после старта иногда падает ("network connection lost") — пробуем несколько раз.
        for attempt in 1...4 {
            if Task.isCancelled { return }
            var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
            request.httpMethod = "GET"
            request.setValue(AppConfig.publishableKey, forHTTPHeaderField: "apikey")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("close", forHTTPHeaderField: "Connection")
            do {
                let (data, response) = try await session.data(for: request)
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                switch status {
                case 200: apply(Self.webviewURL(in: data)); return // [] — ссылки нет, обычное приложение
                case 400, 401, 403, 404:
                    AppConfig.logger.error("Supabase REST returned HTTP \(status): check key, RLS policy and table")
                    apply(nil); return
                default: AppConfig.logger.error("Supabase REST returned HTTP \(status) (attempt \(attempt))")
                }
            } catch {
                if Task.isCancelled { return }
                AppConfig.logger.error("Supabase REST failed (attempt \(attempt)): \(error.localizedDescription)")
            }
            try? await Task.sleep(for: .seconds(1))
        }
        failedRefresh()
    }

    /// Ответ: [{"id": "...", "<колонка>": "https://..."}] — берём ссылку из первой строки (колонка `url`, иначе первое https-значение).
    private static func webviewURL(in data: Data) -> String? {
        guard let row = (try? JSONSerialization.jsonObject(with: data) as? [[String: Any]])?.first else { return nil }
        if let url = row["url"] as? String { return url }
        return row.filter { $0.key != "id" }.values
            .compactMap { $0 as? String }
            .first { $0.lowercased().hasPrefix("https://") }
    }

    /// Временная ошибка сети не должна выкидывать пользователя из открытой страницы.
    private func failedRefresh() {
        if state == .loading { state = .empty }
    }

    private func apply(_ raw: String?) {
        guard let text = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            state = .empty
            return
        }

        guard let url = URL(string: text), AppConfig.allows(url) else {
            AppConfig.logger.notice("Rejected a WebView address (not a valid https URL)")
            state = .empty
            return
        }

        if state != .ready(url) { state = .ready(url) }
    }

    deinit {
        pollTask?.cancel()
    }
}
