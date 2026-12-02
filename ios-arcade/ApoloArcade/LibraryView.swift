import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: GameStore
    @State private var query = ""
    @State private var showingAdd = false
    @State private var playing: Game?
    @State private var editing: Game?
    @State private var deleting: Game?

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 14)]

    private var filtered: [Game] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.games }
        return store.games.filter { $0.name.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(filtered) { game in
                        GameCard(game: game)
                            .onTapGesture { playing = game }
                            .contextMenu {
                                Button { playing = game } label: { Label("Jugar", systemImage: "play.fill") }
                                Button { editing = game } label: { Label("Editar", systemImage: "pencil") }
                                if !game.isBuiltIn {
                                    Button(role: .destructive) { deleting = game } label: { Label("Eliminar", systemImage: "trash") }
                                }
                            }
                    }
                    AddCard().onTapGesture { showingAdd = true }
                }
                .padding(16)

                if filtered.isEmpty {
                    Text("No hay juegos que coincidan.")
                        .foregroundStyle(.secondary)
                        .padding(.top, 30)
                }
            }
            .background(
                LinearGradient(colors: [Color(hex: "#0E0B1F"), Color(hex: "#1B1240")], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("Apolo Arcade")
            .searchable(text: $query, prompt: "Buscar juego")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAdd = true } label: { Image(systemName: "plus.circle.fill").font(.title2) }
                        .accessibilityLabel("Agregar juego")
                }
            }
        }
        .sheet(isPresented: $showingAdd) { AddGameView() }
        .sheet(item: $editing) { game in EditGameView(game: game) }
        .fullScreenCover(item: $playing) { game in GamePlayerView(game: game) }
        .confirmationDialog("¿Eliminar este juego?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { game in
            Button("Eliminar \(game.name)", role: .destructive) { store.delete(game); deleting = nil }
            Button("Cancelar", role: .cancel) { deleting = nil }
        }
    }
}

struct GameCard: View {
    let game: Game

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(game.emoji)
                .font(.system(size: 44))
                .frame(maxWidth: .infinity, minHeight: 86)
                .background(
                    LinearGradient(colors: [game.color, game.color.opacity(0.45)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
            Text(game.name)
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            HStack {
                Text(game.kindLabel)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(game.color.opacity(0.22), in: Capsule())
                    .foregroundStyle(game.color)
                Spacer()
                Image(systemName: "play.circle.fill")
                    .font(.title2)
                    .foregroundStyle(game.color)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.08)))
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct AddCard: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.system(size: 34, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 86)
            Text("Agregar juego")
                .font(.headline)
            Text("Enlace o archivo")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxHeight: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
            .foregroundStyle(Color.white.opacity(0.25)))
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
