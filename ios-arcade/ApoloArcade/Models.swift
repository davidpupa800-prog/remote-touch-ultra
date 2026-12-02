import Foundation
import SwiftUI

/// De dónde sale un juego.
enum GameSource: Codable, Hashable {
    /// Juego incluido en la app (archivo dentro de la carpeta Games).
    case bundled(fileName: String)
    /// Archivo .html importado por el usuario (guardado en Documentos/JuegosImportados).
    case imported(fileName: String)
    /// Juego web abierto desde un enlace.
    case web(url: URL)
}

struct Game: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var emoji: String
    var colorHex: String
    var source: GameSource
    var isBuiltIn: Bool
    var addedAt: Date

    init(id: UUID = UUID(), name: String, emoji: String, colorHex: String,
         source: GameSource, isBuiltIn: Bool = false, addedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.colorHex = colorHex
        self.source = source
        self.isBuiltIn = isBuiltIn
        self.addedAt = addedAt
    }

    var color: Color { Color(hex: colorHex) }

    var kindLabel: String {
        switch source {
        case .bundled: return "Incluido"
        case .imported: return "Archivo"
        case .web: return "Web"
        }
    }
}

enum GameStoreError: LocalizedError {
    case duplicate(String)
    case invalidURL
    case importFailed

    var errorDescription: String? {
        switch self {
        case .duplicate(let name): return "Ese juego ya está en tu biblioteca: \(name)."
        case .invalidURL: return "El enlace no es válido. Debe empezar por http:// o https://."
        case .importFailed: return "No se pudo importar el archivo."
        }
    }
}

@MainActor
final class GameStore: ObservableObject {
    @Published private(set) var games: [Game] = []

    static let builtIn: [Game] = [
        Game(id: UUID(uuidString: "6A0F6C2E-1B1F-4C55-9E52-5E7C3A1D0001")!, name: "Serpiente Neón", emoji: "🐍",
             colorHex: "#18C27A", source: .bundled(fileName: "serpiente"), isBuiltIn: true, addedAt: .distantPast),
        Game(id: UUID(uuidString: "6A0F6C2E-1B1F-4C55-9E52-5E7C3A1D0002")!, name: "Rompe Bloques", emoji: "🧱",
             colorHex: "#FF7A18", source: .bundled(fileName: "bloques"), isBuiltIn: true, addedAt: .distantPast),
        Game(id: UUID(uuidString: "6A0F6C2E-1B1F-4C55-9E52-5E7C3A1D0003")!, name: "Salto Apolo", emoji: "🚀",
             colorHex: "#2FA8FF", source: .bundled(fileName: "salto"), isBuiltIn: true, addedAt: .distantPast),
        Game(id: UUID(uuidString: "6A0F6C2E-1B1F-4C55-9E52-5E7C3A1D0004")!, name: "Memoria Cósmica", emoji: "🪐",
             colorHex: "#8A5CFF", source: .bundled(fileName: "memoria"), isBuiltIn: true, addedAt: .distantPast)
    ]

    private let fm = FileManager.default

    private var documents: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private var libraryFile: URL { documents.appendingPathComponent("biblioteca.json") }
    var importsFolder: URL { documents.appendingPathComponent("JuegosImportados", isDirectory: true) }

    init() { load() }

    // MARK: - Carga y guardado

    private func load() {
        var saved: [Game] = []
        if let data = try? Data(contentsOf: libraryFile),
           let decoded = try? JSONDecoder().decode([Game].self, from: data) {
            saved = decoded
        }
        // Los juegos incluidos siempre están; se conserva el nombre/emoji/color si el usuario los cambió.
        var result: [Game] = Self.builtIn.map { base in
            if let custom = saved.first(where: { $0.id == base.id }) {
                var g = base
                g.name = custom.name
                g.emoji = custom.emoji
                g.colorHex = custom.colorHex
                return g
            }
            return base
        }
        for g in saved where !g.isBuiltIn && !result.contains(where: { $0.id == g.id }) {
            result.append(g)
        }
        games = result
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(games)
            try data.write(to: libraryFile, options: .atomic)
        } catch {
            print("No se pudo guardar la biblioteca: \(error)")
        }
    }

    // MARK: - Duplicados

    private static func normalized(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func urlKey(_ url: URL) -> String {
        var s = url.absoluteString.lowercased()
        for prefix in ["https://", "http://"] where s.hasPrefix(prefix) { s.removeFirst(prefix.count) }
        while s.hasSuffix("/") { s.removeLast() }
        return s
    }

    func duplicate(named name: String, url: URL? = nil, excluding id: UUID? = nil) -> Game? {
        let key = Self.normalized(name)
        let uKey = url.map(Self.urlKey)
        return games.first { g in
            if g.id == id { return false }
            if !key.isEmpty && Self.normalized(g.name) == key { return true }
            if let uKey, case .web(let other) = g.source, Self.urlKey(other) == uKey { return true }
            return false
        }
    }

    // MARK: - Agregar

    nonisolated static func parseURL(_ text: String) -> URL? {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        if !t.lowercased().hasPrefix("http://") && !t.lowercased().hasPrefix("https://") { t = "https://" + t }
        guard let url = URL(string: t), let host = url.host, host.contains(".") else { return nil }
        return url
    }

    func addWebGame(name: String, urlText: String, emoji: String, colorHex: String) throws {
        guard let url = Self.parseURL(urlText) else { throw GameStoreError.invalidURL }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let d = duplicate(named: clean, url: url) { throw GameStoreError.duplicate(d.name) }
        games.append(Game(name: clean, emoji: emoji, colorHex: colorHex, source: .web(url: url)))
        save()
    }

    func importHTMLGame(name: String, from picked: URL, emoji: String, colorHex: String) throws {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let d = duplicate(named: clean) { throw GameStoreError.duplicate(d.name) }
        let scoped = picked.startAccessingSecurityScopedResource()
        defer { if scoped { picked.stopAccessingSecurityScopedResource() } }
        do {
            try fm.createDirectory(at: importsFolder, withIntermediateDirectories: true)
            let fileName = UUID().uuidString + ".html"
            let dest = importsFolder.appendingPathComponent(fileName)
            let data = try Data(contentsOf: picked)
            try data.write(to: dest, options: .atomic)
            games.append(Game(name: clean, emoji: emoji, colorHex: colorHex, source: .imported(fileName: fileName)))
            save()
        } catch {
            throw GameStoreError.importFailed
        }
    }

    // MARK: - Editar y borrar

    func update(_ game: Game, name: String, emoji: String, colorHex: String) throws {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let d = duplicate(named: clean, excluding: game.id) { throw GameStoreError.duplicate(d.name) }
        guard let i = games.firstIndex(where: { $0.id == game.id }) else { return }
        games[i].name = clean
        games[i].emoji = emoji
        games[i].colorHex = colorHex
        save()
    }

    func delete(_ game: Game) {
        guard !game.isBuiltIn else { return }
        if case .imported(let fileName) = game.source {
            try? fm.removeItem(at: importsFolder.appendingPathComponent(fileName))
        }
        games.removeAll { $0.id == game.id }
        save()
    }

    /// Dirección que se abre en el visor del juego.
    func launchURL(for game: Game) -> URL? {
        switch game.source {
        case .bundled(let fileName):
            return Bundle.main.url(forResource: fileName, withExtension: "html", subdirectory: "Games")
        case .imported(let fileName):
            return importsFolder.appendingPathComponent(fileName)
        case .web(let url):
            return url
        }
    }
}

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xFF) / 255,
                  green: Double((v >> 8) & 0xFF) / 255,
                  blue: Double(v & 0xFF) / 255)
    }
}

enum Palette {
    static let colors = ["#18C27A", "#FF7A18", "#2FA8FF", "#8A5CFF", "#FF3D6E", "#FFB02E", "#14B8A6", "#64748B"]
    static let emojis = ["🎮", "👾", "🕹️", "🏎️", "⚽️", "🏀", "🧩", "🎯", "🃏", "🐉", "🔫", "🏆", "🎲", "🚀", "🐍", "⭐️"]
}
