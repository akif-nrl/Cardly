//
//  CardTheme.swift
//  Cardly
//
//  Created by Akif Narlı on 8.10.2025.
//

import Foundation
import SwiftUI

// Tüm projede tek tip kart boyutu/oranları
public struct CardSize: Equatable {
    public var width: CGFloat
    public var height: CGFloat { width * 1.45 }
    public var cornerRadius: CGFloat { width * 0.12 }
    public var borderWidth: CGFloat { max(1, width * 0.02) }
    public var insetPadding: CGFloat { width * 0.06 }
    public var indexFont: Font { .system(size: width * 0.22, weight: .semibold, design: .rounded) }
    public var pipFont:   Font { .system(size: width * 0.28, weight: .regular) }
    public var faceFont:  Font { .system(size: width * 0.42, weight: .black, design: .rounded) }
    public init(width: CGFloat) { self.width = width }
}

// EnvironmentKey: tek yerden kart boyutu
private struct CardSizeKey: EnvironmentKey {
    static let defaultValue = CardSize(width: 96) // varsayılan genişlik
}

public extension EnvironmentValues {
    var cardSize: CardSize {
        get { self[CardSizeKey.self] }
        set { self[CardSizeKey.self] = newValue }
    }
}
