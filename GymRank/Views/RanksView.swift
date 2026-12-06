//
//  RanksView.swift
//  GymRank
//
//  Explicação da escada: 7 ranks com três divisões cada + Olympia com pontos infinitos.
//

import SwiftUI

struct RanksView: View {
    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "A escada: 22 níveis")

                    VStack(spacing: 6) {
                        ForEach(Rank.allCases) { rank in
                            HStack(spacing: 10) {
                                RankIcone(rank: rank, size: 26)
                                Text(rank.nome)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(rank.color)
                                Spacer()
                                if rank == .olympia {
                                    Text("∞ pontos")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(rank.color)
                                        .accessibilityIdentifier("pontosInfinitos")
                                } else {
                                    HStack(spacing: 4) {
                                        ForEach(1...3, id: \.self) { d in
                                            Text("\(d)")
                                                .font(.system(size: 9, weight: .bold))
                                                .frame(width: 16, height: 16)
                                                .background(Circle().fill(rank.color.opacity(0.16)))
                                                .foregroundStyle(rank.color)
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 11).fill(Color.gymCard))
                            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.gymLine, lineWidth: 1))
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionTitle(text: "Como funciona")
                            Text(Textos.t("• Cada um dos sete primeiros ranks divide-se em três divisões: Bronze 1 a 3, Prata 1 a 3, e assim por diante até Titã 3 (21 níveis).", "• Each of the first seven ranks splits into three divisions: Bronze 1 to 3, Silver 1 to 3, and so on up to Titan 3 (21 levels)."))
                                .font(.caption).foregroundStyle(Color.gymMuted)
                            Text(Textos.t("• O Olympia é um nível único, sem divisões: a partir do limiar de Elite os pontos sobem sem tecto.", "• Olympia is a single level with no divisions: past the elite threshold LP keeps climbing with no ceiling."))
                                .font(.caption).foregroundStyle(Color.gymMuted)
                            Text(Textos.t("• Os limites vêm dos standards de força por peso corporal do Strength Level; as divisões e as posições intermédias dividem o intervalo publicado em três partes iguais.", "• Limits come from Strength Level bodyweight standards; divisions split the published range into three equal parts."))
                                .font(.caption).foregroundStyle(Color.gymMuted)
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 5) {
                            SectionTitle(text: "Fontes")
                            Text(Textos.t("Standards de força: Strength Level (edição 2026).", "Strength standards: Strength Level (2026 edition)."))
                                .font(.caption2).foregroundStyle(Color.gymMuted)
                            Text(Textos.t("Catálogo: ", "Catalogue: ") + "\(StandardsData.all.count) " + Textos.t("exercícios com limiares de força publicados (Strength Level, 2026).", "exercises with published strength standards (Strength Level, 2026)."))
                                .font(.caption2).foregroundStyle(Color.gymMuted)
                            Text(Textos.t("1RM estimado pela fórmula de Epley.", "1RM estimated with the Epley formula."))
                                .font(.caption2).foregroundStyle(Color.gymMuted)
                        }
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle("Ranks")
        .navigationBarTitleDisplayMode(.inline)
    }
}
