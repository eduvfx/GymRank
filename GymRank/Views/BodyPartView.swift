//
//  BodyPartView.swift
//  GymRank
//
//  Lista dos exercícios de uma parte do corpo, cada um com a sua posição na escada.
//

import SwiftUI
import SwiftData

struct BodyPartView: View {
    let profile: UserProfile
    let part: BodyPart
    var muscle: Muscle? = nil

    @Query private var exercises: [Exercise]
    @Query private var sets: [WorkoutSet]

    private var summary: RankSummary {
        RankSummary.compute(profile: profile, sets: sets, exercises: exercises)
    }

    private var daParte: [Exercise] {
        let base = exercises.filter { $0.parte == part }
        let filtrados = muscle == nil ? base : base.filter { $0.standard?.musculo == muscle }
        return filtrados.sorted { $0.nome < $1.nome }
    }

    private var rankDeMusculo: MuscleRank? {
        muscle.flatMap { summary.rankDoMusculo($0) }
    }

    private var rankDaParte: BodyPartRank? {
        summary.parts.first { $0.part == part }
    }

    private var posicaoMostrada: RankPosition? {
        muscle == nil ? rankDaParte?.position : rankDeMusculo?.position
    }

    private var progressoMostrado: Double {
        muscle == nil ? (rankDaParte?.progress ?? 0) : (rankDeMusculo?.progress ?? 0)
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    cabecalho
                    SectionTitle(text: "Exercícios (\(daParte.count))")
                    ForEach(daParte) { exercise in
                        NavigationLink {
                            ExerciseDetailView(profile: profile, exercise: exercise)
                        } label: {
                            linha(exercise)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(muscle?.nome ?? part.nome)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Blocos separados (uma expressão enorme rebenta o type-checker)

    private var cabecalho: some View {
        GymCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: muscle == nil ? "Rank do grupo" : "Rank do músculo")
                HStack(spacing: 8) {
                    Text(posicaoMostrada?.nome ?? "Sem dados")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(estilo)
                    Text("\((muscle == nil ? rankDaParte?.lpMedio : rankDeMusculo?.lpMedio) ?? Progresso.lp(progresso: progressoMostrado)) LP")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(cor.opacity(0.9))
                    Spacer()
                    subtitulo
                }
                RankProgressBar(position: posicaoMostrada,
                                progress: progressoMostrado)
            }
        }
    }

    private var cor: Color {
        posicaoMostrada?.rank.color ?? Color.gymMuted
    }

    private var estilo: AnyShapeStyle {
        posicaoMostrada?.rank.estilo ?? AnyShapeStyle(Color.gymMuted)
    }

    @ViewBuilder
    private var subtitulo: some View {
        if let pontos = (muscle == nil ? rankDaParte?.lpMedio : rankDeMusculo?.lpMedio) {
            Text("\(max(1, pontos)) LP")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(posicaoMostrada?.rank.gradiente ?? LinearGradient(colors: [cor, cor], startPoint: .top, endPoint: .bottom))
        } else if let progresso = (muscle == nil ? rankDaParte?.progress : rankDeMusculo?.progress) {
            Text("\(Int(progresso * 100))%" + Textos.t(" para o próximo", " to next"))
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
        }
    }

    private func linha(_ exercise: Exercise) -> some View {
        let posicao = summary.rank(for: exercise.standardID)
        return HStack(spacing: 10) {
            Image(ImagemExercicio.nome(exercise.standardID))
                .resizable()
                .scaledToFit()
                .frame(width: 58, height: 58)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard2))
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.nome)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(textoDetalhe(exercise, posicao))
                    .font(.caption2)
                    .foregroundStyle(Color.gymMuted)
            }
            Spacer()
            if let posicao {
                VStack(alignment: .trailing, spacing: 3) {
                    RankBadge(position: posicao.position, compact: true)
                    Text(posicao.position.isOlympia ? "\(posicao.lp ?? 0) LP"
                                                    : "\(Progresso.lp(progresso: posicao.progress)) LP")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(posicao.position.rank.estilo)
                }
            } else {
                Text("—").foregroundStyle(Color.gymMuted)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 13).fill(Color.gymCard))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.gymLine, lineWidth: 1))
    }

    private func ultimaSerie(_ exercise: Exercise) -> WorkoutSet? {
        sets.filter { $0.standardID == exercise.standardID }.max { $0.data < $1.data }
    }

    private func textoDetalhe(_ exercise: Exercise, _ posicao: ExerciseRank?) -> String {
        guard let serie = ultimaSerie(exercise) else {
            return "sem registos · 0 kg × 0 reps"
        }
        let peso = String(format: "%.1f", serie.pesoKg)
        var base = "\(peso) kg × \(serie.reps) reps"
        guard let posicao else { return base }
        let umRM = String(format: "%.1f", posicao.bestUMRM)
        return "\(base) · 1RM \(umRM) kg"
    }

    static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd/MM"
        return f
    }()
}
