import SwiftUI
import UIKit

private func assetImage(_ name: String) -> Image? {
    #if os(iOS)
    if let ui = UIImage(named: name) { return Image(uiImage: ui) }
    #endif
    return nil
}

// Full-card PNG name helper: e.g. C7, DA, H10, SK
private func cardAssetName(_ card: Card) -> String {
    let suitPrefix: String = {
        switch card.suit {
        case .clubs: return "C"
        case .diamonds: return "D"
        case .hearts: return "H"
        case .spades: return "S"
        }
    }()
    return suitPrefix + card.rank.label
}
// MARK: - Suit helpers
extension Suit {
    var color: Color { (self == .hearts || self == .diamonds) ? Color(red: 0.82, green: 0.1, blue: 0.13) : .black }
    var sf: String {
        switch self {
        case .hearts: return "suit.heart.fill"
        case .diamonds: return "suit.diamond.fill"
        case .spades: return "suit.spade.fill"
        case .clubs: return "suit.club.fill"
        }
    }
    // İSİM STRATEJİSİ 1: ayrı light/dark dosya adları kullanacaksan (assets kısmına bu isimlerle koy)
    func assetName(for colorScheme: ColorScheme) -> String {
        let theme = (colorScheme == .dark) ? "dark" : "light"
        switch self {
        case .hearts:   return "suit_hearts_\(theme)"
        case .diamonds: return "suit_diamonds_\(theme)"
        case .spades:   return "suit_spades_\(theme)"
        case .clubs:    return "suit_clubs_\(theme)"
        }
    }
    // İSİM STRATEJİSİ 2 (alternatif): tek isim + Assets'te Appearances=Any,Dark yapacaksan
    // o zaman yukarıdaki fonksiyon yerine bunu kullan:
    /*
    func assetName(for colorScheme: ColorScheme) -> String {
        switch self {
        case .hearts: return "suit_hearts"
        case .diamonds: return "suit_diamonds"
        case .spades: return "suit_spades"
        case .clubs: return "suit_clubs"
        }
    }
    */
}

// MARK: - FlippableCard (front/back 3D flip)
struct FlippableCard: View {
    let card: Card
    var faceUp: Bool = true
    @Environment(\.cardSize) private var size
    var isSelected: Bool = false

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            // front
            Group {
                RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous)
                    .fill(.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous)
                            .stroke(.black.opacity(0.14), lineWidth: size.borderWidth)
                    )
                    .shadow(color: .black.opacity(0.16), radius: 4, x: 0, y: 2)
                if let front = assetImage("card_front_\(colorScheme == .dark ? "dark" : "light")") {
                    front
                        .resizable()
                        .scaledToFill()
                        .frame(width: size.width, height: size.height)
                        .clipShape(RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous))
                }
                if let full = assetImage(cardAssetName(card)) {
                    full
                        .resizable()
                        .scaledToFill()
                        .frame(width: size.width, height: size.height)
                        .clipShape(RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous))
                } else {
                    PlayingCardFace(card: card, size: size)
                        .padding(size.insetPadding)
                }
                // PlayingCardFace(card: card, size: size)
                //     .padding(size.insetPadding)
            }
            .opacity(faceUp ? 1 : 0)
            .rotation3DEffect(.degrees(faceUp ? 0 : 180), axis: (x: 0, y: 1, z: 0))

            // back
            Group {
                RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous)
                    .fill(.white.opacity(0.0001)) // alignment keeper
                CardBack(size: size)
                    .padding(size.insetPadding)
            }
            .opacity(faceUp ? 0 : 1)
            .rotation3DEffect(.degrees(faceUp ? -180 : 0), axis: (x: 0, y: 1, z: 0))

            if isSelected {
                RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous)
                    .stroke(Color.blue, lineWidth: 3)
            }
        }
        .frame(width: size.width, height: size.height)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: faceUp)
        .accessibilityLabel(Text("\(card.rank.label) \(card.suit.rawValue)"))
    }
}

// Backward compatible wrapper (keeps existing CardView API)
struct CardView: View {
    let card: Card
    let faceUp: Bool
    var isSelected: Bool = false
    var body: some View {
        FlippableCard(card: card, faceUp: faceUp, isSelected: isSelected)
    }
}

// MARK: - Card Front
struct PlayingCardFace: View {
    @Environment(\.colorScheme) private var colorScheme
    let card: Card
    let size: CardSize

    var body: some View {
        ZStack {
            CornerIndex(card: card, size: size, alignment: .topLeading)
            CornerIndex(card: card, size: size, alignment: .bottomTrailing, flipped: true)

            Group {
                switch card.rank {
                case .jack:   FaceArtJack(card: card, size: size)
                case .queen:  FaceArtQueen(card: card, size: size)
                case .king:   FaceArtKing(card: card, size: size)
                case .ace:    FaceArtAce(card: card, size: size)
                default:      PipLayout(card: card, size: size)
                }
            }
            .padding(.horizontal, size.width * 0.04)
        }
    }
}

// MARK: - Corners
struct CornerIndex: View {
    
    let card: Card
    let size: CardSize
    let alignment: Alignment
    var flipped: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .center, spacing: size.width * 0.02) {
            Text(card.rank.label)
                .font(size.indexFont)
                .foregroundStyle(card.suit.color)
                .minimumScaleFactor(0.6)
            (assetImage(card.suit.assetName(for: colorScheme)) ?? Image(systemName: card.suit.sf))
                .resizable()
                .scaledToFit()
                .frame(width: size.width * 0.18)
                .foregroundStyle(card.suit.color)
        }
        .frame(width: size.width * 0.28)
        .rotationEffect(flipped ? .degrees(180) : .degrees(0))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
        .padding(size.width * 0.06)
    }
}

// MARK: - Face arts
struct FaceArtBase: View {
    let card: Card
    let size: CardSize
    let glyph: String
    let accessory: String? // crown/shield

    var body: some View {
        VStack(spacing: size.width * 0.06) {
            HStack(spacing: size.width * 0.04) {
                Text(card.rank.label)
                    .font(size.faceFont)
                    .foregroundStyle(card.suit.color)
                if let accessory {
                    Image(systemName: accessory)
                        .font(.system(size: size.width * 0.22, weight: .semibold))
                        .foregroundStyle(card.suit.color)
                }
            }
            Image(systemName: glyph)
                .font(.system(size: size.width * 0.42, weight: .regular))
                .foregroundStyle(card.suit.color)
        }
    }
}

struct FaceArtKing: View {
    let card: Card; let size: CardSize
    var body: some View { FaceArtBase(card: card, size: size, glyph: card.suit.sf, accessory: "crown.fill") }
}
struct FaceArtQueen: View {
    let card: Card; let size: CardSize
    var body: some View { FaceArtBase(card: card, size: size, glyph: card.suit.sf, accessory: "crown.fill") }
}
struct FaceArtJack: View {
    let card: Card; let size: CardSize
    var body: some View { FaceArtBase(card: card, size: size, glyph: card.suit.sf, accessory: "shield.fill") }
}
struct FaceArtAce: View {
    let card: Card; let size: CardSize
    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        VStack(spacing: size.width * 0.06) {
            Text("A")
                .font(size.faceFont)
                .foregroundStyle(card.suit.color)
            (assetImage(card.suit.assetName(for: colorScheme)) ?? Image(systemName: card.suit.sf))
                .resizable()
                .scaledToFit()
                .frame(width: size.width * 0.50)
                .foregroundStyle(card.suit.color)
        }
    }
}

// MARK: - Pips for 2–10
struct PipLayout: View {
    let card: Card
    let size: CardSize
    @Environment(\.colorScheme) private var colorScheme

    private var rows: [[Bool]] {
        switch card.rank {
        case .two:   return [[true,  false, false], [false, false, false], [false, false, true]]
        case .three: return [[true,  false, false], [false, true,  false], [false, false, true]]
        case .four:  return [[true,  false, true ], [false, false, false], [true,  false, true ]]
        case .five:  return [[true,  false, true ], [false, true,  false], [true,  false, true ]]
        case .six:   return [[true,  false, true ], [true,  false, true ], [true,  false, true ]]
        case .seven: return [[true,  false, true ], [true,  true,  true ], [true,  false, true ]]
        case .eight: return [[true,  true,  true ], [true,  false, true ], [true,  true,  true ]]
        case .nine:  return [[true,  true,  true ], [true,  true,  true ], [true,  true,  true ]]
        case .ten:   return [[true,  true,  true ], [true,  true,  true ], [true,  true,  true ]]
        default:     return [[true]]
        }
    }

    var body: some View {
        VStack(spacing: size.width * 0.06) {
            ForEach(0..<rows.count, id: \.self) { r in
                HStack(spacing: size.width * 0.08) {
                    ForEach(0..<rows[r].count, id: \.self) { c in
                        if rows[r][c] {
                            (assetImage(card.suit.assetName(for: colorScheme)) ?? Image(systemName: card.suit.sf))
                                .resizable()
                                .scaledToFit()
                                .frame(width: size.width * 0.24)
                                .foregroundStyle(card.suit.color)
                        } else {
                            Color.clear.frame(width: size.width * 0.18, height: size.width * 0.18)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Card Back (dark-mode aware)
    struct CardBack: View {
        let size: CardSize
        @Environment(\.colorScheme) private var colorScheme

        var body: some View {
            if let back = assetImage("Back_Blue") {
                back
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .clipShape(RoundedRectangle(cornerRadius: size.cornerRadius - 2, style: .continuous))
            } else {
                // Fallback (eski vektör desenin kalsın)
                ZStack {
                    RoundedRectangle(cornerRadius: size.cornerRadius - 2)
                        .fill(LinearGradient(colors: [Color(red:0.98,green:0.97,blue:0.95),
                                                      Color(red:0.96,green:0.95,blue:0.93)],
                                             startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: size.cornerRadius - 6)
                        .fill(Color.blue)
                        .padding(size.width * 0.06)
                        .overlay(BackPattern().stroke(Color.white.opacity(0.35), lineWidth: 1).padding(size.width * 0.1))
                        .overlay(Text("CARDLY")
                            .font(.system(size: size.width * 0.24, weight: .black, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                        )
                }
            }
        }
    }
struct BackPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let step: CGFloat = max(6, min(rect.width, rect.height) / 12)
        var x: CGFloat = rect.minX
        while x <= rect.maxX + rect.height {
            p.move(to: CGPoint(x: x, y: rect.minY))
            p.addLine(to: CGPoint(x: x - rect.height, y: rect.maxY))
            x += step
        }
        var x2: CGFloat = rect.minX
        while x2 <= rect.maxX + rect.height {
            p.move(to: CGPoint(x: x2, y: rect.maxY))
            p.addLine(to: CGPoint(x: x2 - rect.height, y: rect.minY))
            x2 += step
        }
        return p
    }
}
// MARK: - Arc / Fan Style Hand Layout (Yay şeklinde kart dizilimi)
struct ArcHandView: View {
    let cards: [Card]
    var onSelect: ((Card) -> Void)? = nil
    
    var maxAngle: CGFloat = 18
    var radius: CGFloat = 120
    var liftAmount: CGFloat = 14
    
    @Environment(\.cardSize) private var size
    @State private var hoveredIndex: Int? = nil

    var body: some View {
        ZStack {
            ForEach(cards.indices, id: \.self) { i in
                let count = cards.count

                // --- CRASH FIX ---
                var mid = CGFloat(max(count - 1, 1)) / 2    // count=1 → mid=0.5
                let relative = CGFloat(i) - mid
                let angle = (relative / mid) * maxAngle     // artık NaN üretmez
                // -----------------

                let rad = angle * .pi / 180
                let x = sin(rad) * radius
                let y = cos(rad) * radius * -0.18

                CardView(card: cards[i], faceUp: true)
                    .rotationEffect(.degrees(angle))
                    .offset(x: x, y: y - (hoveredIndex == i ? liftAmount : 0))
                    .scaleEffect(hoveredIndex == i ? 1.08 : 1)
                    .shadow(color: .black.opacity(0.25), radius: 6)
                    .zIndex(Double(i))
                    .onTapGesture {
                        hoveredIndex = i
                        onSelect?(cards[i])
                    }
            }
        }
        .frame(height: radius / 1.4)
    }
}
