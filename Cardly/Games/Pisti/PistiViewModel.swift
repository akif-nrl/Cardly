//
//  PistiViewModel.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation
import SwiftUI

@MainActor
final class PistiViewModel: ObservableObject {
    enum Turn { case human, ai }
    let difficulty: Difficulty
    init(difficulty: Difficulty = .medium) { self.difficulty = difficulty }
    @Published var player = PlayerState()
    @Published var ai = PlayerState()
    @Published var table: [Card] = []
    @Published var deck = Deck()
    @Published var turn: Turn = .human
    @Published var lastCapturer: Turn? = nil
    @Published var message: String = "Pişti başlıyor!"
    @Published var isFinished = false

    func start() {
        deck = Deck(); deck.shuffle()
        player = PlayerState(); ai = PlayerState()
        table = []; lastCapturer = nil; isFinished = false
        for _ in 0..<4 { if let c = deck.draw() { table.append(c) } }
        dealHands(); turn = .human
        message = "Sıra sende."
    }

    private func dealHands() {
        for _ in 0..<4 { if let c = deck.draw() { player.hand.append(c) }
                         if let c = deck.draw() { ai.hand.append(c) } }
    }

    private func scoreBonus(for cards: [Card]) -> Int {
        var s = 0
        for c in cards {
            if c.suit == .diamonds && c.rank == .two { s += 2 }
            if c.suit == .clubs && c.rank == .ten { s += 3 }
        }
        return s
    }

    private func finalize() {
        if !table.isEmpty, let last = lastCapturer {
            if last == .human { player.captured += table } else { ai.captured += table }
            table.removeAll()
        }
        let humanCards = player.captured.count
        let aiCards = ai.captured.count
        if humanCards > aiCards { player.score += 3 }
        else if aiCards > humanCards { ai.score += 3 }
        player.score += scoreBonus(for: player.captured)
        ai.score += scoreBonus(for: ai.captured)
        isFinished = true
        message = "Bitti! Sen: \(player.score) – AI: \(ai.score)"
    }

    private func capture(by who: Turn, pişti: Bool) {
        if who == .human { player.captured += table; player.score += pişti ? 10 : 0 }
        else { ai.captured += table; ai.score += pişti ? 10 : 0 }
        table.removeAll(); lastCapturer = who
    }

    private func play(_ card: Card, by who: Turn) {
        if card.rank == .jack && !table.isEmpty { table.append(card); capture(by: who, pişti: false); return }
        if let top = table.last, top.rank == card.rank { let wasSingle = (table.count == 1)
            table.append(card); capture(by: who, pişti: wasSingle); return }
        table.append(card)
    }

    func humanPlay(card: Card) {
        guard !isFinished, turn == .human else { return }
        player.remove(card: card); play(card, by: .human); advanceTurn()
    }

    private func advanceTurn() {
        if player.hand.isEmpty && ai.hand.isEmpty && deck.isEmpty { finalize(); return }
        if player.hand.isEmpty && ai.hand.isEmpty { dealHands() }
        turn = (turn == .human) ? .ai : .human
        message = (turn == .human) ? "Sıra sende." : "AI düşünüyor…"
        if turn == .ai { aiTurn() }
    }

    private func aiTurn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + difficulty.aiDelay) {
            guard !self.ai.hand.isEmpty else { self.advanceTurn(); return }
            // AI stratejisi zorluğa göre
            if let top = self.table.last {
                switch self.difficulty {
                case .hard:
                    // Önce pişti (tek kart üstüne eş), sonra eş, sonra vale, sonra en düşük
                    if self.table.count == 1, let idx = self.ai.hand.firstIndex(where: { $0.rank == top.rank }) {
                        let card = self.ai.hand.remove(at: idx)
                        self.play(card, by: .ai)
                        self.advanceTurn(); return
                    }
                    if let idx = self.ai.hand.firstIndex(where: { $0.rank == top.rank }) {
                        let card = self.ai.hand.remove(at: idx)
                        self.play(card, by: .ai)
                        self.advanceTurn(); return
                    }
                    if !self.table.isEmpty, let idx = self.ai.hand.firstIndex(where: { $0.rank == .jack }) {
                        let card = self.ai.hand.remove(at: idx)
                        self.play(card, by: .ai)
                        self.advanceTurn(); return
                    }
                case .medium:
                    // Mevcut davranış (eş -> vale -> düşük)
                    if self.table.count == 1, let idx = self.ai.hand.firstIndex(where: { $0.rank == top.rank }) {
                        let card = self.ai.hand.remove(at: idx)
                        self.play(card, by: .ai)
                        self.advanceTurn(); return
                    }
                    if let idx = self.ai.hand.firstIndex(where: { $0.rank == top.rank }) {
                        let card = self.ai.hand.remove(at: idx)
                        self.play(card, by: .ai)
                        self.advanceTurn(); return
                    }
                    if !self.table.isEmpty, let idx = self.ai.hand.firstIndex(where: { $0.rank == .jack }) {
                        let card = self.ai.hand.remove(at: idx)
                        self.play(card, by: .ai)
                        self.advanceTurn(); return
                    }
                case .easy:
                    // Daha rastgele: mümkünse düşük bir kart at, eş/vale aramayı öncelik yapma
                    if let low = self.ai.hand.sorted(by: { $0.rank.rawValue < $1.rank.rawValue }).first {
                        self.ai.remove(card: low)
                        self.play(low, by: .ai)
                        self.advanceTurn(); return
                    }
                }
            }
            // Fallback: en düşük kart
            if let card = self.ai.hand.sorted(by: { $0.rank.rawValue < $1.rank.rawValue }).first {
                self.ai.remove(card: card)
                self.play(card, by: .ai)
            }
            self.advanceTurn()
        }
    }
}
