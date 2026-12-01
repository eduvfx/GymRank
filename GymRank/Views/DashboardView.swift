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

    @State private var abertos: Set<BodyPart> = []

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

    private func linhaGrupo(_ part: BodyPartRank) -> some View {
        HStack(spacing: 12) {
            BodyPartIcon(parte: part.part, size: 34)
                .frame(width: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(part.part.nome)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(part.hasData
                     ? "\(Muscle.doGrupo(part.part).count) músculos · \(summary.exerciseRanks(for: part.part).count) exercícios"
                     : "sem dados")
                    .font(.caption2).foregroundStyle(Color.gymMuted)
            }
            Spacer()
            if let p = part.position {
                VStack(alignment: .trailing, spacing: 3) {
                    RankBadge(position: p, compact: true)
                    Text("\(Progresso.lp(progresso: part.progress ?? 0)) LP")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(p.rank.color)
                }
            } else {
                Text("—").foregroundStyle(Color.gymMuted)
            }
            Image(systemName: abertos.contains(part.part) ? "chevron.up" : "chevron.down")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.gymMuted)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymCard))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.gymLine, lineWidth: 1))
    }

    private func linhaMusculo(_ musculo: Muscle, grupo: BodyPart) -> some View {
        let item = summary.rankDoMusculo(musculo)
        return HStack(spacing: 10) {
            Circle()
                .fill((item?.position?.rank.color ?? Color.gymLine).opacity(0.85))
                .frame(width: 6, height: 6)
            Text(musculo.nome)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white)
            Spacer()
            if let p = item?.position {
                Text("\(Progresso.lp(progresso: item?.progress ?? 0)) LP")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(p.rank.color)
                RankBadge(position: p, compact: true)
            } else {
                Text("sem registos")
                    .font(.system(size: 9))
                    .foregroundStyle(Color.gymMuted)
            }
        }
        .padding(.leading, 18)
        .padding(.trailing, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 11).fill(Color.gymCard2))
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
                                     points: summary.overallPoints,
                                     lp: summary.overallPosition?.isOlympia == true
                                         ? nil
                                         : Progresso.lp(progresso: summary.overallProgress))
                            if let p = summary.overallPosition {
                                Text("Top \(min(99, max(1, 100 - RankEngine.percentil(for: p, progress: summary.overallProgress))))% dos utilizadores")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.gymMuted)
                                    .accessibilityIdentifier("topPercentual")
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
                            SectionTitle(text: "Evolução do rank geral")
                            GraficoEvolucao(pontos: Progresso.evolucao(profile: profile, sets: sets, exercises: exercises))
                        }
                    }

                    SectionTitle(text: "Grupos musculares")

                    ForEach(summary.parts) { part in
                        VStack(spacing: 6) {
                            Button {
                                if abertos.contains(part.part) { abertos.remove(part.part) } else { abertos.insert(part.part) }
                            } label: {
                                linhaGrupo(part)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("parte-\(part.part.rawValue)")

                            if abertos.contains(part.part) {
                                ForEach(Muscle.doGrupo(part.part)) { musculo in
                                    NavigationLink {
                                        BodyPartView(profile: profile, part: part.part, muscle: musculo)
                                    } label: {
                                        linhaMusculo(musculo, grupo: part.part)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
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
