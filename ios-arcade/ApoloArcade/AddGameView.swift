import SwiftUI
import UniformTypeIdentifiers

struct AddGameView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case web = "Enlace web"
        case file = "Archivo HTML"
        var id: String { rawValue }
    }

    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    @State private var mode: Mode = .web
    @State private var name = ""
    @State private var urlText = ""
    @State private var pickedFile: URL?
    @State private var emoji = Palette.emojis[0]
    @State private var colorHex = Palette.colors[3]
    @State private var showingImporter = false
    @State private var errorText: String?

    private var canSave: Bool {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        switch mode {
        case .web: return GameStore.parseURL(urlText) != nil
        case .file: return pickedFile != nil
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tipo", selection: $mode) {
                        ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(mode == .web
                         ? "Pega el enlace de un juego web (HTML5). Se juega dentro de la app y necesita internet."
                         : "Elige un juego de un solo archivo .html desde la app Archivos. Se guarda en la app y funciona sin internet.")
                }

                Section("Juego") {
                    TextField("Nombre", text: $name)
                        .textInputAutocapitalization(.words)
                    if mode == .web {
                        TextField("https://…", text: $urlText)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        Button { showingImporter = true } label: {
                            Label(pickedFile?.lastPathComponent ?? "Elegir archivo .html", systemImage: "doc.badge.plus")
                        }
                    }
                }

                Section("Icono") {
                    IconPicker(emoji: $emoji, colorHex: $colorHex)
                }

                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle("Nuevo juego")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar", action: save).disabled(!canSave) }
            }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.html]) { result in
                switch result {
                case .success(let url):
                    pickedFile = url
                    if name.trimmingCharacters(in: .whitespaces).isEmpty {
                        name = url.deletingPathExtension().lastPathComponent
                    }
                case .failure:
                    errorText = GameStoreError.importFailed.localizedDescription
                }
            }
        }
    }

    private func save() {
        do {
            switch mode {
            case .web:
                try store.addWebGame(name: name, urlText: urlText, emoji: emoji, colorHex: colorHex)
            case .file:
                guard let pickedFile else { return }
                try store.importHTMLGame(name: name, from: pickedFile, emoji: emoji, colorHex: colorHex)
            }
            dismiss()
        } catch {
            errorText = error.localizedDescription
        }
    }
}

struct EditGameView: View {
    let game: Game
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var emoji = ""
    @State private var colorHex = ""
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Nombre") { TextField("Nombre", text: $name) }
                Section("Icono") { IconPicker(emoji: $emoji, colorHex: $colorHex) }
                if let errorText { Section { Text(errorText).foregroundStyle(.red) } }
            }
            .navigationTitle("Editar juego")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        do { try store.update(game, name: name, emoji: emoji, colorHex: colorHex); dismiss() }
                        catch { errorText = error.localizedDescription }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { name = game.name; emoji = game.emoji; colorHex = game.colorHex }
        }
    }
}

struct IconPicker: View {
    @Binding var emoji: String
    @Binding var colorHex: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(emoji)
                    .font(.system(size: 34))
                    .frame(width: 64, height: 64)
                    .background(Color(hex: colorHex), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text("Vista previa").foregroundStyle(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                ForEach(Palette.emojis, id: \.self) { e in
                    Text(e)
                        .font(.title2)
                        .frame(width: 36, height: 36)
                        .background(e == emoji ? Color.white.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        .onTapGesture { emoji = e }
                }
            }
            HStack(spacing: 10) {
                ForEach(Palette.colors, id: \.self) { c in
                    Circle()
                        .fill(Color(hex: c))
                        .frame(width: 30, height: 30)
                        .overlay(Circle().stroke(Color.white, lineWidth: c == colorHex ? 3 : 0))
                        .onTapGesture { colorHex = c }
                }
            }
        }
        .padding(.vertical, 6)
    }
}
