//
//  Deck.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation

struct Deck {
    var cards: [Card] = {
        var arr: [Card] = []
        for s in Suit.allCases { for r in Rank.allCases { arr.append(Card(suit: s, rank: r)) } }
        return arr
    }()

    mutating func shuffle() { cards.shuffle() }
    mutating func draw() -> Card? { cards.popLast() }
    var isEmpty: Bool { cards.isEmpty }
}
