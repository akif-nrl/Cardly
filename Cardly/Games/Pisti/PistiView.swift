//
//  PistiView.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import SwiftUI

struct PistiView: View {
    let difficulty: Difficulty
    @StateObject private var vm: PistiViewModel
    @Environment(\.cardSize) private var cardSize
    init(difficulty: Difficulty) {
        self.difficulty = difficulty
        _vm = StateObject(wrappedValue: PistiViewModel(difficulty: difficulty))
    }
    var body: some View {
        VStack(spacing: 12) {
            Text("Pişti").font(.largeTitle.bold())
            HStack { Text("Sen: \(vm.player.score)"); Spacer(); Text("AI: \(vm.ai.score)") }.padding(.horizontal)
            Text(vm.message).font(.callout).foregroundStyle(.secondary)
            // MASA: sadece en üst kartı göster (gerçek hayattaki gibi)
            ZStack {
                if vm.table.count >= 3, let top = vm.table.last {
                    CardView(card: top, faceUp: false)
                        .offset(x: -8, y: 8)
                        .opacity(0.6)
                }
                if vm.table.count >= 2, let top = vm.table.last {
                    CardView(card: top, faceUp: false)
                        .offset(x: -4, y: 4)
                        .opacity(0.8)
                }
                if let top = vm.table.last {
                    CardView(card: top, faceUp: true)
                } else {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.gray.opacity(0.08))
                        .overlay(
                            Text("Masa boş").font(.footnote).foregroundStyle(.secondary)
                        )
                        .frame(width: cardSize.width, height: cardSize.height)
                }
            }
            .frame(height: cardSize.height + 20)
            .padding(.vertical, 8)
            HStack { ForEach(vm.ai.hand) { c in CardView(card: c, faceUp: false) } }
                .frame(height: cardSize.height + 16)
            Spacer()
            Text("Elin").font(.headline)
            ArcHandView(cards: vm.player.hand) { card in
                vm.humanPlay(card: card)
            }
            .frame(height: cardSize.height + 20)
            HStack {
                Button("Yeni Oyun") { vm.start() }.buttonStyle(.borderedProminent)
                Spacer()
                Text(vm.deck.isEmpty ? "Deste bitti" : "Destedeki kart: \(vm.deck.cards.count)")
                    .font(.footnote).foregroundStyle(.secondary)
            }.padding(.horizontal)
        }
        .padding()
        .onAppear { vm.start() }
    }
}
