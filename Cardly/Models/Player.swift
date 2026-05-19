//
//  Player.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation

struct PlayerState {
    var hand: [Card] = []
    var score: Int = 0
    var captured: [Card] = []
    mutating func remove(card: Card) {
        if let idx = hand.firstIndex(of: card) { hand.remove(at: idx) }
    }
}
