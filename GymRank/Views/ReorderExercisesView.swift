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

                Button {
                    escolhas = ordem
                    fechar()
                } label: {
                    Text(Textos.t("Guardar", "Save"))
                        .font(.system(size: 16, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(RoundedRectangle(cornerRadius: 26).fill(Color.gymAccent))
                        .foregroundStyle(Color(hex: "0B0E14"))
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 14)
            }
        }
        .onAppear { ordem = escolhas }
    }
}
