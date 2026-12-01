//
//  DashboardView.swift
//  GymRank
//
//  Painel: rank geral do corpo e rank de cada parte, com o objectivo mais próximo.
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    let profile: UserProfile

    @Query private var exercises: [Exercise]
    @Query private var sets: [WorkoutSet]

    private var summary: RankSummary {
        RankSummary.compute(profile: profile, sets: sets, exercises: exercises)
    }

    private var proximoObjetivo: String? {
        let comDados = summary.exercises.compactMap { ex -> (String, RankPosition, Double)? in
            guard let next = ex.next else { return nil }
            return (ex.exercise.nome, next.next, next.falta)
        }
        guard let melhor = comDados.min(by: { $0.2 < $1.2 }) else { return nil }
        return "Faltam \(String(format: "%.1f", melhor.2)) kg no \(melhor.0) para \(melhor.1.nome)"
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Olá, \(profile.nome.isEmpty ? "atleta" : profile.nome)")
                                .font(.system(size: 22, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                            Text("\(profile.idade) anos · \(String(format: "%.1f", profile.pesoKg)) kg")
                                .font(.caption).foregroundStyle(Color.gymMuted)
                        }
                        Spacer()
                        VStack(spacing: 6) {
                            StreakChip(dias: Progresso.streak(sets))
                            if let p = summary.overallPosition { RankBadge(position: p, compact: true) }
                        }
                    }

                    GymCard {
                        VStack(spacing: 10) {
                            RankRing(position: summary.overallPosition,
                                     progress: summary.overallProgress,
                                     points: summary.overallPoints)
                            if let p = summary.overallPosition {
                                Text("Top \(100 - RankEngine.percentil(for: p, progress: summary.overallProgress))% dos utilizadores")
                                    .font(.caption2)
                                    .foregroundStyle(Color.gymMuted)
                            }
                            if let objetivo = proximoObjetivo {
                                Text(objetivo)
                                    .font(.caption)
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(Color.gymMuted)
                            } else if summary.overallPosition?.isOlympia == true {
                                Text("Estás no Olympia: os pontos continuam a subir sem tecto.")
                                    .font(.caption)
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(Color.gymMuted)
                            } else {
                                Text("Regista um treino para começares a subir de rank")
                                    .font(.caption)
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(Color.gymMuted)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(text: "Corpo por rank")
                            BodyGraph(partes: summary.parts)
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(text: "Dias de treino")
                            CalendarioTreinos(dias: Progresso.diasComTreino(sets))
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(text: "Evolução do rank geral")
                            GraficoEvolucao(pontos: Progresso.evolucao(profile: profile, sets: sets, exercises: exercises))
                        }
                    }

                    SectionTitle(text: "Rank por parte do corpo")

                    ForEach(summary.parts) { part in
                        NavigationLink {
                            BodyPartView(profile: profile, part: part.part)
                        } label: {
                            HStack(spacing: 12) {
                                BodyPartIcon(parte: part.part, size: 34)
                                    .frame(width: 44)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(part.part.nome)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(.white)
                                    Text(part.hasData
                                         ? "\(summary.exerciseRanks(for: part.part).count) exercício(s) · \(part.position?.isOlympia == true ? "\(part.olympiaPoints ?? 0) pts" : "\(Progresso.lp(progresso: part.progress ?? 0)) LP")"
                                         : "sem dados")
                                        .font(.caption2).foregroundStyle(Color.gymMuted)
                                }
                                Spacer()
                                if let p = part.position {
                                    RankBadge(position: p, compact: true)
                                } else {
                                    Text("—").foregroundStyle(Color.gymMuted)
                                }
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymCard))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.gymLine, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("parte-\(part.part.rawValue)")
                    }

                    NavigationLink {
                        CalculadoraRankView(profile: profile, exercises: exercises, preselect: nil)
                    } label: {
                        Text("＋  Calculadora de rank")
                            .font(.system(size: 16, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymAccent))
                            .foregroundStyle(.white)
                    }
                    .accessibilityIdentifier("abrirCalculadora")
                    .padding(.top, 6)
                }
                .padding(16)
            }
        }
        .navigationTitle("Painel")
        .navigationBarTitleDisplayMode(.inline)
    }
}
