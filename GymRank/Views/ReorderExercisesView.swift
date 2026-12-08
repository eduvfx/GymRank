//
//  ReorderExercisesView.swift
//  GymRank
//
//  Ecrã próprio para reordenar os exercícios de um workout.
//

import SwiftUI

struct ReorderExercisesView: View {
    @Binding var escolhas: [Escolha]
    let fechar: () -> Void

    @State private var ordem: [Escolha] = []
    @State private var modoEdicao = EditMode.active

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Button { fechar() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.gymCard))
                    }
                    Text(Textos.t("Reordenar exercícios", "Reorder Exercises"))
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 10)

                List {
                    ForEach(ordem) { escolha in
                        HStack(spacing: 12) {
                            Image(ImagemExercicio.nome(escolha.standardID))
                                .resizable()
                                .scaledToFill()
                                .frame(width: 44, height: 44)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            Text(escolha.nome)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .listRowBackground(Color.gymCard)
                        .listRowSeparator(.hidden)
                    }
                    .onMove { origem, destino in
                        ordem.move(fromOffsets: origem, toOffset: destino)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .environment(\.editMode, $modoEdicao)

                HStack {
                    Spacer()
                    Button {
                        escolhas = ordem
                        fechar()
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 19, weight: .black))
                            .foregroundStyle(Color(hex: "0B0E14"))
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.gymAccent))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
        .onAppear { ordem = escolhas }
    }
}
