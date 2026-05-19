//
//  GameType.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation

enum GameType: String, CaseIterable, Identifiable {
    case pisti = "Pişti"
    case oldMaid = "Papaz Kaçtı"
    case bluff = "Blöf"
    case dostKazigi = "Dost Kazığı"
    var id: String { rawValue }
}
