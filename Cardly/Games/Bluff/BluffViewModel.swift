//
//  BluffViewModel.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation
import SwiftUI

@MainActor
final class BluffViewModel: ObservableObject {
    let difficulty: Difficulty
    init(difficulty: Difficulty = .medium) { self.difficulty = difficulty }
    struct Seat: Identifiable { let id = UUID(); var name: String; var isHuman: Bool; var hand: [Card] }
    struct Claim { var index: Int; var declaredRank: Rank; var playedCards: [Card] }

    @Published var seats: [Seat] = [] // [0]=Human, [1]=AI1, [2]=AI2
    @Published var turnIndex: Int = 0
    @Published var currentRank: Rank = .two
    @Published var pile: [Card] = []             // kapalı yığın
    @Published var lastClaim: Claim? = nil
    @Published var message: String = "Blöf başlıyor!"
    @Published var isFinished: Bool = false

    // İnsan seçimleri
    @Published var selected: Set<Card> = []

    func start() {
        isFinished = false; message = "Dağıtılıyor…"; selected = []
        var deck = Deck(); deck.shuffle()

        // 3 oyuncuya dağıt
        seats = [
            Seat(name: "Sen",  isHuman: true,  hand: []),
            Seat(name: "AI 1", isHuman: false, hand: []),
            Seat(name: "AI 2", isHuman: false, hand: [])
        ]
        var i = 0
        while let c = deck.draw() { seats[i].hand.append(c); i = (i + 1) % seats.count }
        for j in seats.indices { seats[j].hand.shuffle() }

        pile = []; lastClaim = nil; turnIndex = 0; currentRank = .two
        message = "Sıra sende. Rütbe: \(label(currentRank))"
    }

    func label(_ r: Rank) -> String { r.label }

    private func advanceTurn() {
        if checkFinish() { return }
        turnIndex = (turnIndex + 1) % seats.count
        // elinde kart kalmayanı atla
        for _ in 0..<seats.count {
            if seats[turnIndex].hand.isEmpty { turnIndex = (turnIndex + 1) % seats.count } else { break }
        }
        // her tur rütbe ilerler
        currentRank = nextRank(after: currentRank)
        if seats[turnIndex].isHuman {
            message = "Sıra sende. Rütbe: \(label(currentRank))"
        } else {
            message = "\(seats[turnIndex].name) düşünüyor…"
            aiTurn()
        }
    }

    private func nextRank(after r: Rank) -> Rank {
        switch r {
        case .two: return .three
        case .three: return .four
        case .four: return .five
        case .five: return .six
        case .six: return .seven
        case .seven: return .eight
        case .eight: return .nine
        case .nine: return .ten
        case .ten: return .jack
        case .jack: return .queen
        case .queen: return .king
        case .king: return .ace
        case .ace: return .two
        }
    }

    private func checkFinish() -> Bool {
        // tek kişi kalınca biter
        let winners = seats.enumerated().filter { $0.element.hand.isEmpty }
        if winners.count >= seats.count - 1 {
            isFinished = true
            let loser = seats.enumerated().first { !$0.element.hand.isEmpty }?.element.name ?? "?"
            message = "Bitti! \(loser) kartlarla kaldı."
            return true
        }
        return false
    }

    // İnsan oynar: seçilen kartları kapalı at ve currentRank diye ilan et
    func humanPlay() {
        guard seats[turnIndex].isHuman, !isFinished else { return }
        guard !selected.isEmpty else { message = "En az bir kart seç."; return }
        var me = seats[0]
        let play = me.hand.filter { selected.contains($0) }
        guard !play.isEmpty else { return }
        me.hand.removeAll { selected.contains($0) }
        seats[0] = me
        pile.append(contentsOf: play)
        lastClaim = Claim(index: 0, declaredRank: currentRank, playedCards: play)
        selected.removeAll()
        advanceTurn()
    }

    // İnsan son iddiaya "Blöf!" der
    func humanCallBluff() {
        guard seats[0].isHuman, !isFinished, let claim = lastClaim, claim.index != 0 else { return }
        resolveBluff(caller: 0, claim: claim)
    }

    private func resolveBluff(caller: Int, claim: Claim) {
        // oynanan kartların hepsi gerçekten declaredRank mı?
        let truthful = claim.playedCards.allSatisfy { $0.rank == claim.declaredRank }
        let taker = truthful ? caller : claim.index // yanlış çağrıysa caller alır; doğruysa blöf yapan alır
        seats[taker].hand.append(contentsOf: pile)
        pile.removeAll(); lastClaim = nil
        message = truthful
            ? "Blöf çağrısı YANLIŞ! \(seats[taker].name) yığını aldı."
            : "Blöf yakalandı! \(seats[taker].name) yığını aldı."
        // yığını alan oynar, rütbe aynı kalır
        turnIndex = taker
        if seats[turnIndex].isHuman { message += " Sıra sende. Rütbe: \(label(currentRank))" } else { aiTurn() }
    }

    private func aiTurn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + difficulty.aiDelay) {
            guard !self.isFinished else { return }
            var me = self.seats[self.turnIndex]
            let truthfulCards = me.hand.filter { $0.rank == self.currentRank }

            // Zorluk bazlı strateji
            let honesty: Double = {
                switch self.difficulty { case .easy: return 0.35; case .medium: return 0.6; case .hard: return 0.8 }
            }()
            let willTellTruth = !truthfulCards.isEmpty && Double.random(in: 0...1) < honesty

            let play: [Card]
            if willTellTruth {
                let count = min(truthfulCards.count, Int.random(in: 1...min(3, truthfulCards.count)))
                play = Array(truthfulCards.shuffled().prefix(count))
            } else {
                let maxBluff = (self.difficulty == .hard) ? 3 : 2
                let count = min(maxBluff, max(1, Int.random(in: 1...maxBluff)))
                play = Array(me.hand.shuffled().prefix(count))
            }
            me.hand.removeAll { play.contains($0) }
            self.seats[self.turnIndex] = me
            self.pile.append(contentsOf: play)
            self.lastClaim = Claim(index: self.turnIndex, declaredRank: self.currentRank, playedCards: play)
            self.maybeCallBluff()
        }
    }

    private func maybeCallBluff() {
        // sıradaki oyuncu çağıracak mı?
        let caller = (turnIndex + 1) % seats.count
        guard let claim = lastClaim else { advanceTurn(); return }
        let callerHas = seats[caller].hand.filter { $0.rank == claim.declaredRank }.count
        // Zorluk bazlı çağrı agresifliği
        let aggressiveness: Int = { switch difficulty { case .easy: return 3; case .medium: return 2; case .hard: return 1 } }()
        let willCall = (callerHas == 0) || Int.random(in: 0...aggressiveness) == 0
        if willCall { resolveBluff(caller: caller, claim: claim) } else { advanceTurn() }
    }
}
