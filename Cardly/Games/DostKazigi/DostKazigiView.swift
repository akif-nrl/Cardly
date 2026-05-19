//
//  DostKazigiView.swift
//  Cardly
//
//  Created by Akif Narlı on 7.10.2025.
//

import SwiftUI

struct DostKazigiView: View {
    let difficulty: Difficulty
    @StateObject private var vm: DostKazigiViewModel

    init(difficulty: Difficulty) {
        self.difficulty = difficulty
        _vm = StateObject(wrappedValue: DostKazigiViewModel(difficulty: difficulty))
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Dost Kazığı").font(.largeTitle.bold())
            Text(vm.message).font(.callout).foregroundStyle(.secondary)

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

            Text("Elin")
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
                Button("Oyna") { vm.humanPlay() }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isFinished || !(vm.seats.first?.isHuman ?? false) || vm.seats[vm.turnIndex].isHuman == false)
                Button("Pas") { vm.humanPass() }
                    .disabled(vm.isFinished || !(vm.seats.first?.isHuman ?? false) || vm.seats[vm.turnIndex].isHuman == false)
            }

            Button("Yeni Oyun") { vm.start() }.padding(.top, 8)
        }
        .padding()
        .onAppear { vm.start() }
    }
}
