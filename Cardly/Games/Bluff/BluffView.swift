//
//  BluffView.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import Foundation
import SwiftUI

struct BluffView: View {
    let difficulty: Difficulty
    @StateObject private var vm: BluffViewModel

    init(difficulty: Difficulty) {
        self.difficulty = difficulty
        _vm = StateObject(wrappedValue: BluffViewModel(difficulty: difficulty))
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Blöf").font(.largeTitle.bold())
            Text(vm.message).font(.callout).foregroundStyle(.secondary)

            Text("Yığındaki kart: \(vm.pile.count)").font(.subheadline)
            if let claim = vm.lastClaim {
                Text("Son iddia: \(vm.seats[claim.index].name) \(claim.playedCards.count) kart – Rütbe: \(vm.label(claim.declaredRank))")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            // AI elleri
            HStack {
                ForEach(vm.seats.indices.filter { !vm.seats[$0].isHuman }, id: \.self) { i in
                    VStack {
                        Text(vm.seats[i].name)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack { ForEach(vm.seats[i].hand) { c in CardView(card: c, faceUp: false) } }
                        }.frame(height: 80)
                        Text("Kart: \(vm.seats[i].hand.count)").font(.footnote)
                    }
                }
            }

            Spacer()

            // İnsan eli + seçim
            Text("Elin – Deklare rütbe: \(vm.label(vm.currentRank))")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(vm.seats.first?.hand ?? []) { c in
                        CardView(card: c, faceUp: true)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(vm.selected.contains(c) ? Color.blue : Color.clear, lineWidth: 3)
                            )
                            .onTapGesture {
                                if vm.selected.contains(c) { vm.selected.remove(c) } else { vm.selected.insert(c) }
                            }
                    }
                }
            }.frame(height: 110)

            HStack {
                Button("At (\(vm.label(vm.currentRank)) diye ilan et)") { vm.humanPlay() }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isFinished || !(vm.seats.first?.isHuman ?? false) || vm.seats[vm.turnIndex].isHuman == false)

                Button("Blöf mü?") { vm.humanCallBluff() }
                    .disabled(vm.isFinished || vm.lastClaim == nil || (vm.lastClaim?.index == 0))
            }

            Button("Yeni Oyun") { vm.start() }.padding(.top, 8)
        }
        .padding()
        .onAppear { vm.start() }
    }
}
