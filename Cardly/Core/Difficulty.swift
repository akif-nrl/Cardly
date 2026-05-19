//
//  Difficulty.swift
//  Cardly
//
//  Created by Akif Narlı on 8.10.2025.
//

import Foundation

enum Difficulty: String, CaseIterable, Identifiable {
    case easy = "Kolay"
    case medium = "Orta"
    case hard = "Zor"
    var id: String { rawValue }

    var aiDelay: Double {
        switch self { case .easy: return 0.9; case .medium: return 0.6; case .hard: return 0.35 }
    }
}
