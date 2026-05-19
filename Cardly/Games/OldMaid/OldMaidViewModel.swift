//
//  OldMaidViewModel.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation
import SwiftUI

@MainActor
final class OldMaidViewModel: ObservableObject {
    let difficulty: Difficulty
    init(difficulty: Difficulty = .medium) { self.difficulty = difficulty }
    struct Seat: Identifiable {
        let id = UUID()
        var name: String
        var isHuman: Bool
        var state: PlayerState
    }

    @Published var seats: [Seat] = [] // [0]=Human, [1]=AI1, [2]=AI2
    @Published var turnIndex: Int = 0
    @Published var message: String = "Papaz Kaçtı başlıyor!"
    @Published var isFinished: Bool = false

    private let uniqueRank: Rank = .king // Papaz

    func start() {
        isFinished = false
        message = "Dağıtılıyor…"

        // === Deste oluştur + 3 papazı çıkar ===
        var deck = Deck()
        var kingsRemoved = 0
        deck.cards.removeAll { card in
            if card.rank == uniqueRank && kingsRemoved < 3 { kingsRemoved += 1; return true }
            return false
        }
        deck.shuffle()

        // 3 koltuk
        seats = [
            Seat(name: "Sen", isHuman: true, state: PlayerState()),
            Seat(name: "AI 1", isHuman: false, state: PlayerState()),
            Seat(name: "AI 2", isHuman: false, state: PlayerState())
        ]

        // Sırayla dağıt
        var idx = 0
        while let c = deck.draw() {
            seats[idx].state.hand.append(c)
            idx = (idx + 1) % seats.count
        }

        // Çiftleri at
        for i in seats.indices { dropPairs(&seats[i].state.hand) }

        turnIndex = 0 // İnsan başlar
        message = "Sıra sende. Sağındaki oyuncudan 1 kart çek."
    }

    private func dropPairs(_ hand: inout [Card]) {
        var buckets: [Rank: [Card]] = [:]
        for c in hand { buckets[c.rank, default: []].append(c) }
        var newHand: [Card] = []
        for (_, arr) in buckets {
            if arr.count % 2 == 1 { newHand.append(contentsOf: arr.prefix(1)) } // çiftler gider, tek kalır
        }
        hand = newHand.shuffled()
    }

    private func activePlayerCount() -> Int { seats.filter { !$0.state.hand.isEmpty }.count }

    private func nextIndex(from i: Int) -> Int? {
        guard activePlayerCount() > 1 else { return nil }
        var n = (i + 1) % seats.count
        for _ in 0..<seats.count {
            if !seats[n].state.hand.isEmpty { return n }
            n = (n + 1) % seats.count
        }
        return nil
    }

    private func checkFinish() {
        let active = seats.enumerated().filter { !$0.element.state.hand.isEmpty }
        if active.count == 1 {
            isFinished = true
            let loser = active.first!.offset
            let loserName = seats[loser].name
            message = "Bitti! \(loserName) kaybetti (tek papaz onda kaldı)."
        }
    }

    // İnsan hamlesi: sağındaki (bir sonraki aktif) oyuncudan rastgele 1 kart çek
    func humanDraw() {
        guard !isFinished else { return }
        guard seats[turnIndex].isHuman else { return }
        guard let target = nextIndex(from: turnIndex), !seats[target].state.hand.isEmpty else { return }
        draw(from: target, to: turnIndex)
        advanceTurn()
    }

    private func draw(from src: Int, to dst: Int) {
        var sourceHand = seats[src].state.hand
        let pick = Int.random(in: 0..<sourceHand.count)
        let card = sourceHand.remove(at: pick)
        seats[src].state.hand = sourceHand
        seats[dst].state.hand.append(card)
        dropPairs(&seats[dst].state.hand)
        checkFinish()
    }

    private func advanceTurn() {
        guard !isFinished else { return }
        var n = (turnIndex + 1) % seats.count
        for _ in 0..<seats.count {
            if !seats[n].state.hand.isEmpty { turnIndex = n; break }
            n = (n + 1) % seats.count
        }
        if seats[turnIndex].isHuman {
            message = "Sıra sende. Sağından kart çek."
        } else {
            message = "\(seats[turnIndex].name) düşünüyor…"
            aiTurn()
        }
    }

    private func aiTurn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + difficulty.aiDelay) { [self] in
            guard !isFinished else { return }
            // Zorluğa göre seçim: hard → çektiği oyuncunun elinde kendisinde olan rütbeleri hedefle (basit “tahmin”)
            if let target = nextIndex(from: turnIndex), !seats[target].state.hand.isEmpty {
                var source = seats[target].state.hand
                let pickIndex: Int
                if difficulty == .hard {
                    let myRanks = Set(seats[turnIndex].state.hand.map { $0.rank })
                    if let idx = source.firstIndex(where: { myRanks.contains($0.rank) }) { pickIndex = idx }
                    else { pickIndex = Int.random(in: 0..<source.count) }
                } else if difficulty == .easy {
                    pickIndex = Int.random(in: 0..<source.count)
                } else {
                    pickIndex = min(source.count - 1, Int.random(in: 0..<source.count))
                }
                let card = source.remove(at: pickIndex)
                seats[target].state.hand = source
                seats[turnIndex].state.hand.append(card)
                dropPairs(&seats[turnIndex].state.hand)
                checkFinish()
                advanceTurn()
            } else { advanceTurn() }
        }
    }
}
