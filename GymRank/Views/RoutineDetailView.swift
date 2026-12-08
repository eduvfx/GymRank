//
//  RoutineDetailView.swift
//  GymRank
//
//  Detalhe de uma rotina e arranque do treino em tempo real.
//

import SwiftUI
import SwiftData

struct CorpoDoWorkout: View {
    let musculos: [Muscle]

    var body: some View {
        ZStack {
            Image("corpo2-base")
                .resizable()
                .scaledToFit()
            ForEach(musculos, id: \.self) { musculo in
                Image("corpo2-\(musculo.rawValue)")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(Color.gymAccent)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 210)
    }
}

struct RoutineDetailView: View {
    let rotina: Routine

    @Environment(\.modelContext) private var context
    @Query(sort: \RoutineItem.ordem) private var todosItens: [RoutineItem]
    @Query private var profiles: [UserProfile]
    @Query(sort: \WorkoutSet.data) private var todasSeries: [WorkoutSet]
    @Environment(\.dismiss) private var dismiss
    @Query private var catalogo: [Exercise]

    private var resumo: RankSummary? {
        guard let perfil = profiles.first else { return nil }
        return RankSummary.compute(profile: perfil, sets: todasSeries, exercises: catalogo)
    }

    @State private var sessaoAtiva: TrainingSession?
    @State private var editar = false
    @State private var confirmarApagar = false

    private var itens: [RoutineItem] { todosItens.filter { $0.rotinaUID == rotina.uid } }
    private var descanso: Int { profiles.first?.descansoSegundos ?? 90 }
    private var totalSeries: Int { itens.reduce(0) { $0 + $1.seriesAlvo } }
    private var musculos: [Muscle] {
        Array(Set(itens.compactMap { StandardsData.porId($0.standardID)?.musculo })).sorted { $0.rawValue < $1.rawValue }
    }

    /// Séries do último treino deste workout; sem historico dele, as mais recentes de outros.
    private func anteriores(_ standardID: String, total: Int) -> [WorkoutSet] {
        let todas = todasSeries.filter { $0.exercicioID == standardID }
        let deste = todas.filter { $0.rotinaUID == rotina.uid.uuidString }
        let base = deste.isEmpty ? todas : deste
        guard let ultima = base.map({ $0.data }).max() else { return [] }
        let cal = Calendar.current
        let dia = base.filter { cal.isDate($0.data, inSameDayAs: ultima) }.sorted { $0.data < $1.data }
        return Array(dia.suffix(max(1, total)))
    }

    private func recorde(_ standardID: String) -> (String, RankPosition, String)? {
        let minhas = todasSeries.filter { $0.exercicioID == standardID }
        guard let melhor = minhas.max(by: { RankEngine.oneRepMax(pesoKg: $0.pesoKg, reps: $0.reps) < RankEngine.oneRepMax(pesoKg: $1.pesoKg, reps: $1.reps) }),
              let item = resumo?.rank(for: standardID) else { return nil }
        let peso = String(format: "%.1f", melhor.pesoKg).replacingOccurrences(of: ".0", with: "")
        let um = String(format: "%.1f", RankEngine.oneRepMax(pesoKg: melhor.pesoKg, reps: melhor.reps)).replacingOccurrences(of: ".0", with: "")
        return ("\(peso) × \(melhor.reps)  ·  \(um) kg", item.position, String(item.lp))
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(rotina.nome)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                    Text("\(itens.count) " + Textos.t("exercícios", "exercises") + " · \(totalSeries) " + Textos.t("séries", "sets") + " · " + Textos.t("descanso ", "rest ") + SessionEngine.formato(descanso))
                        .font(.system(size: 14))
                        .foregroundStyle(Color.gymMuted)

                    Text(Textos.t("Visão geral", "Overview"))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    if musculos.isEmpty {
                        Text(Textos.t("Adiciona exercícios para ver os músculos.", "Add exercises to see the muscles."))
                            .font(.caption)
                            .foregroundStyle(Color.gymMuted)
                    } else {
                        CorpoDoWorkout(musculos: musculos)
                    }

                    Text(Textos.t("Conteúdo do workout", "Workout content"))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)

                    ForEach(itens) { item in
                        GymCard {
                            VStack(alignment: .leading, spacing: 10) {
                                if let perfil = profiles.first,
                                   let exercicio = catalogo.first(where: { $0.standardID == item.standardID }) {
                                    NavigationLink {
                                        ExerciseDetailView(profile: perfil, exercise: exercicio)
                                    } label: {
                                        cabecalho(item)
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    cabecalho(item)
                                }

                                HStack(spacing: 6) {
                                    Text(Textos.t("SÉRIE", "SET")).frame(width: 44, alignment: .center)
                                    Text(Textos.t("ANTERIOR", "PREV")).frame(maxWidth: .infinity, alignment: .center)
                                    Text("KG").frame(width: 62)
                                    Text("REPS").frame(width: 62)
                                }
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(Color.gymMuted)

                                ForEach(1...max(1, item.seriesAlvo), id: \.self) { numero in
                                    HStack(spacing: 6) {
                                        Text("\(numero)")
                                            .font(.system(size: 13))
                                            .foregroundStyle(.white)
                                            .frame(width: 44, alignment: .center)
                                        Text(anteriorTexto(item.standardID, numero - 1, item.seriesAlvo))
                                            .font(.system(size: 12))
                                            .foregroundStyle(Color.gymMuted)
                                            .frame(maxWidth: .infinity, alignment: .center)
                                        campo("-").frame(width: 62)
                                        campo("-").frame(width: 62)
                                    }
                                }
                            }
                        }
                    }

                }
                .padding(16)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button { comecar() } label: {
                Text(Textos.t("COMEÇAR TREINO", "START ROUTINE") + "  ▶")
                    .font(.system(size: 16, weight: .black))
                    .tracking(1)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 26).fill(Color.gymAccent))
                    .foregroundStyle(Color(hex: "0B0E14"))
            }
            .disabled(itens.isEmpty)
            .accessibilityIdentifier("comecarTreino")
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.gymBackground)
        }
        .navigationTitle(Textos.t("Rotina", "Routine"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { editar = true } label: {
                        Label(Textos.t("Editar", "Edit"), systemImage: "pencil")
                    }
                    Button(role: .destructive) { confirmarApagar = true } label: {
                        Label(Textos.t("Apagar", "Delete"), systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityIdentifier("menuDetalheRotina")
            }
        }
        .sheet(isPresented: $editar) { RoutineEditorView(rotina: rotina) }
        .fullScreenCover(item: $sessaoAtiva) { sessao in
            ActiveWorkoutView(sessao: sessao)
        }
        .confirmationDialog(
            Textos.t("Apagar este workout?", "Delete this workout?"),
            isPresented: $confirmarApagar,
            titleVisibility: .visible
        ) {
            Button(Textos.t("Apagar workout", "Delete workout"), role: .destructive) { apagar() }
            Button(Textos.t("Cancelar", "Cancel"), role: .cancel) {}
        }
    }

    private func apagar() {
        for item in itens { context.delete(item) }
        context.delete(rotina)
        try? context.save()
        dismiss()
    }


    private func cabecalho(_ item: RoutineItem) -> some View {
        HStack(spacing: 12) {
            Image(ImagemExercicio.nome(item.standardID))
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.exercicioNome)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text("\(item.seriesAlvo) " + Textos.t("séries", "sets"))
                    .font(.caption2)
                    .foregroundStyle(Color.gymMuted)
                if let (texto, posicao, lp) = recorde(item.standardID) {
                    HStack(spacing: 4) {
                        RankBadge(position: posicao, compact: true)
                        Text(texto)
                            .font(.system(size: 10, weight: .semibold))
                        Text(posicao.nome + " · " + lp + " LP")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(posicao.rank == .olympia ? AnyShapeStyle(posicao.rank.gradiente) : AnyShapeStyle(posicao.rank.color))
                }
            }
            Spacer()
        }
    }

    private func campo(_ texto: String) -> some View {
        Text(texto)
            .font(.system(size: 12))
            .foregroundStyle(Color.gymMuted)
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: "0F1420")))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "2A3345"), lineWidth: 1))
    }

    private func anteriorTexto(_ standardID: String, _ numero: Int, _ total: Int) -> String {
        let lista = anteriores(standardID, total: total)
        guard numero < lista.count else { return "—" }
        let serie = lista[numero]
        return "\(String(format: "%.1f", serie.pesoKg).replacingOccurrences(of: ".0", with: "")) × \(serie.reps)"
    }

    /// Cria a sessão e uma linha por série-alvo, para o registo em tempo real.
    private func comecar() {
        let sessao = TrainingSession(rotinaNome: rotina.nome, rotinaUID: rotina.uid.uuidString)
        context.insert(sessao)
        var ordem = 0
        for item in itens {
            for numero in 1...max(1, item.seriesAlvo) {
                ordem += 1
                context.insert(SerieSessao(sessaoUID: sessao.uid,
                                           standardID: item.standardID,
                                           exercicioNome: item.exercicioNome,
                                           parte: item.parte,
                                           ordem: ordem,
                                           numero: numero))
            }
        }
        try? context.save()
        sessaoAtiva = sessao
    }
}
