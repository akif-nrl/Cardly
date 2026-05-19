//
//  DostKazigiViewModel.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation
import SwiftUI

@MainActor
final class DostKazigiViewModel: ObservableObject {
    let difficulty: Difficulty
    init(difficulty: Difficulty = .medium) { self.difficulty = difficulty }
    struct Seat: Identifiable { let id = UUID(); var name: String; var isHuman: Bool; var hand: [Card] }
    struct TableState { var lastRank: Rank? = nil; var lastCount: Int = 0; var passesInRow: Int = 0 }

    @Published var seats: [Seat] = []
    @Published var turnIndex: Int = 0
    @Published var table = TableState()
    @Published var message: String = "Dost Kazığı başlıyor!"
    @Published var isFinished: Bool = false

    // İnsan seçimi
    @Published var selected: Set<Card> = []

    func start() {
        isFinished = false; selected = []; table = TableState(); message = "Dağıtılıyor…"
        var deck = Deck(); deck.shuffle()
        seats = [
            Seat(name: "Sen",  isHuman: true,  hand: []),
            Seat(name: "AI 1", isHuman: false, hand: []),
            Seat(name: "AI 2", isHuman: false, hand: [])
        ]
        var i = 0
        while let c = deck.draw() { seats[i].hand.append(c); i = (i + 1) % seats.count }
        for j in seats.indices { seats[j].hand.sort { $0.rank.rawValue < $1.rank.rawValue } }
        turnIndex = 0
        message = "Sıra sende. İstediğin rütbe/çoklukla başlayabilirsin."
    }

    private func canPlay(rank: Rank, count: Int) -> Bool {
        if let lr = table.lastRank {
            if count != table.lastCount { return false }
            if lr == .two { return rank == .two }       // 2 en yüksek
            if rank == .two { return true }
            return rank.rawValue >= lr.rawValue
        }
        return true // masa boşsa serbest
    }

    func humanPlay() {
        guard seats[turnIndex].isHuman, !isFinished else { return }
        let arr = Array(selected)
        guard !arr.isEmpty else { message = "Kart seç."; return }
        let rank = arr.first!.rank
        guard arr.allSatisfy({ $0.rank == rank }) else { message = "Aynı rütbeden kart seç."; return }
        let count = arr.count
        guard canPlay(rank: rank, count: count) else { message = "Geçersiz hamle."; return }

        var me = seats[turnIndex]
        me.hand.removeAll { selected.contains($0) }
        seats[turnIndex] = me
        selected.removeAll()

        table.lastRank = rank; table.lastCount = count; table.passesInRow = 0
        if checkFinish() { return }
        advanceTurn()
    }

    func humanPass() {
        guard seats[turnIndex].isHuman, !isFinished else { return }
        passTurn()
    }

    private func passTurn() {
        table.passesInRow += 1
        if table.passesInRow >= activePlayers() - 1 {
            table = TableState()
            message = "Masa yandı. Yeni tur!"
        }
        advanceTurn()
    }

    private func advanceTurn() {
        if checkFinish() { return }
        turnIndex = (turnIndex + 1) % seats.count
        for _ in 0..<seats.count {
            if seats[turnIndex].hand.isEmpty { turnIndex = (turnIndex + 1) % seats.count } else { break }
        }
        if seats[turnIndex].isHuman {
            message = table.lastRank == nil
                ? "Sıra sende. Yeni tur aç."
                : "Sıra sende. \(table.lastCount)x \(table.lastRank!.label) veya daha yüksek."
        } else {
            message = "\(seats[turnIndex].name) düşünüyor…"
            aiTurn()
        }
    }

    private func activePlayers() -> Int { seats.filter { !$0.hand.isEmpty }.count }

    private func checkFinish() -> Bool {
        let finished = seats.enumerated().filter { $0.element.hand.isEmpty }
        if finished.count >= seats.count - 1 {
            isFinished = true
            let winner = seats.enumerated().first { $0.element.hand.isEmpty }?.element.name ?? "?"
            message = "Bitti! \(winner) ilk bitirdi."
            return true
        }
        return false
    }

    private func aiTurn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + difficulty.aiDelay) {
            guard !self.isFinished else { return }
            var me = self.seats[self.turnIndex]
            if self.table.lastRank == nil {
                if let (rank, count) = self.bestOpening(in: me.hand, difficulty: self.difficulty) {
                    _ = self.take(&me.hand, rank: rank, count: count)
                    self.table.lastRank = rank; self.table.lastCount = count; self.table.passesInRow = 0
                }
            } else {
                let need = self.table.lastCount
                let groups = Dictionary(grouping: me.hand, by: { $0.rank })
                let sorted = groups.keys.sorted { $0.rawValue < $1.rawValue }
                // Hard: en az yükseltmeyle geçen hamleyi seç, Easy: bazen pas
                if self.difficulty == .easy, Int.random(in: 0...3) == 0 {
                    self.seats[self.turnIndex] = me; self.passTurn(); return
                }
                if let r = sorted.first(where: { (groups[$0]?.count ?? 0) >= need && self.canPlay(rank: $0, count: need) }) {
                    _ = self.take(&me.hand, rank: r, count: need)
                    self.table.lastRank = r; self.table.lastCount = need; self.table.passesInRow = 0
                } else { self.seats[self.turnIndex] = me; self.passTurn(); return }
            }
            self.seats[self.turnIndex] = me
            if self.checkFinish() { return }
            self.advanceTurn()
        }
    }

    private func bestOpening(in hand: [Card], difficulty: Difficulty) -> (Rank, Int)? {
        let groups = Dictionary(grouping: hand, by: { $0.rank })
        switch difficulty {
        case .hard:
            // eldeki en zayıf grup ama >=2 ile başla
            for k in groups.keys.sorted(by: { $0.rawValue < $1.rawValue }) { if let c = groups[k]?.count, c >= 2 { return (k, min(c, 3)) } }
            if let k = groups.keys.sorted(by: { $0.rawValue < $1.rawValue }).first { return (k, 1) }
        case .medium:
            for k in groups.keys.sorted(by: { $0.rawValue < $1.rawValue }) { if let c = groups[k]?.count, c >= 2 { return (k, min(c, 3)) } }
            if let k = groups.keys.sorted(by: { $0.rawValue < $1.rawValue }).first { return (k, 1) }
        case .easy:
            // rastgele tekle başlama eğilimi
            if let k = groups.keys.shuffled().first { return (k, 1) }
        }
        return nil
    }

    @discardableResult
    private func take(_ hand: inout [Card], rank: Rank, count: Int) -> [Card] {
        var out: [Card] = []
        for c in hand where c.rank == rank { if out.count < count { out.append(c) } }
        hand.removeAll { out.contains($0) }
        return out
    }
}
