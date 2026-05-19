//
//  CardlyApp.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import SwiftUI

@main
struct CardlyApp: App {
    @StateObject var coordinator = GameCoordinator()
    @AppStorage("cardWidth") private var cardWidth: Double = 96
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                GameMenuView()
                    .environmentObject(coordinator)
                    .environment(\.cardSize, CardSize(width: CGFloat(cardWidth)))
            }
          
        }
    }
}

struct GameMenuView: View {
    @EnvironmentObject var coordinator: GameCoordinator
    @State private var showSettings = false
    private let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(GameType.allCases) { type in
                    NavigationLink { GameHostView(gameType: type) } label: {
                        GameTile(type: type)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .navigationTitle("Cardly")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .presentationDetents([.medium])
        }
    }
}

private struct GameTile: View {
    let type: GameType

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: type.iconName)
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 80, height: 80)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(type.gradient)
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(.white.opacity(0.15), lineWidth: 1)
                    }
                )
                .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)

            Text(type.title)
                .font(.headline)
                .foregroundStyle(.primary)
            Text(type.subtitle)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThickMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.primary.opacity(0.08))
        )
        .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 2)
    }
}

private extension GameType {
    var title: String { rawValue }
    var subtitle: String {
        switch self {
        case .pisti: return "Eşle yakala, pişti yap!"
        case .oldMaid: return "Tek papazı elinde bırakma"
        case .bluff: return "Doğruyu söyle ya da blöf yap"
        case .dostKazigi: return "Sıralı at – geçme taktiği"
        }
    }
    var iconName: String {
        switch self {
        case .pisti: return "suit.club.fill"        // ♣️
        case .oldMaid: return "person.fill.questionmark" // Papaz kaçtı teması
        case .bluff: return "theatermasks.fill"     // blöf teması
        case .dostKazigi: return "arrow.triangle.2.circlepath" // sıralı/çevrim
        }
    }
    var gradient: LinearGradient {
        switch self {
        case .pisti:
            return LinearGradient(colors: [Color.green.opacity(0.8), Color.green], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .oldMaid:
            return LinearGradient(colors: [Color.purple.opacity(0.8), Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .bluff:
            return LinearGradient(colors: [Color.orange.opacity(0.8), Color.orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .dostKazigi:
            return LinearGradient(colors: [Color.blue.opacity(0.8), Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
struct GameHostView: View {
    let gameType: GameType
    @State private var difficulty: Difficulty = .medium
    @State private var showPicker: Bool = true

    var body: some View {
        ZStack {
            // Underlying game view; re-create when difficulty changes
            GameLauncher.view(for: gameType, difficulty: difficulty)
                .id(difficulty)
                .blur(radius: showPicker ? 3 : 0)
                .animation(.easeInOut(duration: 0.2), value: showPicker)

            if showPicker { DifficultyPopup(difficulty: $difficulty, onStart: { showPicker = false }) }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Zorluk") { showPicker = true } } }
    }
}

private struct DifficultyPopup: View {
    @Binding var difficulty: Difficulty
    var onStart: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .transition(.opacity)

            VStack(spacing: 16) {
                Text("Zorluğu Seçiniz")
                    .font(.title2.weight(.bold))

                VStack(spacing: 12) {
                    ForEach(Difficulty.allCases) { d in
                        Button {
                            difficulty = d
                        } label: {
                            DifficultyCard(difficulty: d, selected: d == difficulty)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 12) {
                    Button("İptal") { onStart() }
                        .buttonStyle(.bordered)
                    Button("Başlat") { onStart() }
                        .buttonStyle(.borderedProminent)
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThickMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(.white.opacity(0.2))
            )
            .shadow(radius: 20)
            .frame(maxWidth: 420)
            .transition(.scale.combined(with: .opacity))
        }
    }
}

private struct DifficultyCard: View {
    let difficulty: Difficulty
    let selected: Bool

    private var title: String { difficulty.rawValue }
    private var subtitle: String {
        switch difficulty {
        case .easy:   return "Yavaş düşünme, basit strateji"
        case .medium: return "Dengeli hız ve strateji"
        case .hard:   return "Hızlı ve akıllı rakip"
        }
    }
    private var icon: String {
        switch difficulty {
        case .easy: return "tortoise.fill"
        case .medium: return "gauge.with.dots.needle.33percent"
        case .hard: return "bolt.fill"
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .bold))
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.primary.opacity(0.08)))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(selected ? Color.accentColor.opacity(0.15) : Color.primary.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(selected ? Color.accentColor : Color.primary.opacity(0.15), lineWidth: selected ? 2 : 1)
        )
    }
}
enum GameLauncher {
    @ViewBuilder
    static func view(for type: GameType, difficulty: Difficulty) -> some View {
        switch type {
        case .pisti: PistiView(difficulty: difficulty)
        case .oldMaid: OldMaidView(difficulty: difficulty)
        case .bluff: BluffView(difficulty: difficulty)
        case .dostKazigi: DostKazigiView(difficulty: difficulty)
        }
    }
}

struct SettingsView: View {
    @AppStorage("cardWidth") private var cardWidth: Double = 96

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Kart Boyutu")) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Genişlik")
                            Spacer()
                            Text("\(Int(cardWidth)) pt")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $cardWidth, in: 80...120, step: 2)
                    }
                    .padding(.vertical, 4)
                }

                Section(footer: Text("Değer değiştiğinde tüm oyun ekranlarındaki kart boyutu anında güncellenir.")) {
                    EmptyView()
                }
            }
            .navigationTitle("Ayarlar")
        }
    }
}
