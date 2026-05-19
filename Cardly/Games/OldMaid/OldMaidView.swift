//
//  OldMaid.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import SwiftUI

struct OldMaidView: View {
    let difficulty: Difficulty
    @StateObject private var vm: OldMaidViewModel

    init(difficulty: Difficulty) {
        self.difficulty = difficulty
        _vm = StateObject(wrappedValue: OldMaidViewModel(difficulty: difficulty))
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Papaz Kaçtı").font(.largeTitle.bold())
            Text(vm.message).font(.callout).foregroundStyle(.secondary)

            // AI elleri
            HStack {
                ForEach(vm.seats.indices.filter { !vm.seats[$0].isHuman }, id: \.self) { i in
                    VStack {
                        Text(vm.seats[i].name).font(.subheadline)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack { ForEach(vm.seats[i].state.hand) { c in CardView(card: c, faceUp: false) } }
                        }.frame(height: 90)
                        Text("Kart: \(vm.seats[i].state.hand.count)").font(.footnote)
                    }
                }
            }.padding(.horizontal)

            Spacer()

            // İnsan eli
            Text("Elin").font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(vm.seats.first(where: { $0.isHuman })?.state.hand ?? []) { c in
                        CardView(card: c, faceUp: true)
                    }
                }
            }.frame(height: 110)

            Button("Sağdaki oyuncudan kart çek") { vm.humanDraw() }
                .buttonStyle(.borderedProminent)
                .disabled(vm.isFinished || !(vm.seats.indices.contains(vm.turnIndex) && vm.seats[vm.turnIndex].isHuman))

            Button("Yeni Oyun") { vm.start() }.padding(.top, 8)
        }
        .padding()
        .onAppear { vm.start() }
    }
}
