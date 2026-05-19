//
//  Card.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation

enum Suit: String, CaseIterable { case clubs = "♣︎", diamonds = "♦︎", hearts = "♥︎", spades = "♠︎" }
enum Rank: Int, CaseIterable {
    case two = 2, three, four, five, six, seven, eight, nine, ten
    case jack = 11, queen, king, ace
    var label: String {
        switch self {
        case .jack: return "J"
        case .queen: return "Q"
        case .king: return "K"
        case .ace: return "A"
        default: return String(self.rawValue)
        }
    }
}

struct Card: Identifiable, Equatable, Hashable {
    let id = UUID()
    let suit: Suit
    let rank: Rank
    var label: String { "\(rank.label)\(suit.rawValue)" }
}
