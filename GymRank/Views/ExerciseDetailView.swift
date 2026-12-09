//
//  ExerciseDetailView.swift
//  GymRank
//
//  Detalhe do exercício: posição actual, 1RM e a escada completa de 22 níveis.
//

import SwiftUI
import SwiftData

struct ExerciseDetailView: View {
    let profile: UserProfile
    let exercise: Exercise

    @Query private var exercises: [Exercise]
    @Query private var sets: [WorkoutSet]
    @Environment(\.modelContext) private var contexto
    @State private var confirmarApagar = false
    @State private var aEditarPR = false

    private var summary: RankSummary {
        RankSummary.compute(profile: profile, sets: sets, exercises: exercises)
    }

    private var chave: String { exercise.standardID }

    private var melhorRegisto: WorkoutSet? {
        sets.filter { $0.standardID == chave }.max { $0.umRM < $1.umRM }
    }

    private var meu: ExerciseRank? { summary.exercises.first { $0.id == chave } }

    private var limiares: RankThresholds? {
        guard let standard = exercise.standard else { return nil }
        let t = RankEngine.thresholds(entry: standard,
                                      sexo: profile.sexo,
                                      pesoKg: profile.pesoKg,
                                      idade: profile.idade)
        return t.isEmpty ? nil : t
    }

    private func apagarRegistos() {
        for registo in sets where registo.standardID == chave {
            contexto.delete(registo)
        }
        try? contexto.save()
    }

    private var tituloEscada: String {
        String(format: "Escada de 22 níveis (para %.0f kg)", profile.pesoKg)
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    cabecalho
                    fotos
                    SectionTitle(text: tituloEscada)
                    escada
                }
                .padding(16)
            }
        }
        .confirmationDialog("Apagar registo?", isPresented: $confirmarApagar, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) { apagarRegistos() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text(Textos.t("Todos os registos deste exercício são apagados e o rank volta a vazio.", "Every record for this exercise is deleted and the rank resets to empty."))
        }
        .sheet(isPresented: $aEditarPR) {
            if let registo = melhorRegisto {
                EditarPRSheet(registo: registo, entry: exercise.standard, profile: profile) {
                    try? contexto.save()
                }
            }
        }
        .navigationTitle(exercise.nome)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Blocos separados (uma expressão enorme rebenta o type-checker)

    private var cabecalho: some View {
        GymCard {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    if let musculo = exercise.standard?.musculo {
                        Image("musculo-\(musculo.rawValue)")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                        SectionTitle(text: musculo.nome)
                    }
                    Spacer()
                    if melhorRegisto != nil {
                        Button {
                            aEditarPR = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.gymAccent)
                                .padding(6)
                                .background(Circle().fill(Color.gymAccent.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("editarPR")
                    }
                    if meu != nil {
                        Button {
                            confirmarApagar = true
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color(hex: "FF6B6B"))
                                .padding(6)
                                .background(Circle().fill(Color(hex: "FF6B6B").opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("apagarRankExercicio")
                    }
                }
                HStack(spacing: 8) {
                    if let posicao = meu?.position {
                        RankIcone(rank: posicao.rank, size: 34)
                    }
                    Text(meu?.position.nome ?? "Sem registos")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(estiloPosicao)
                    if let lp = meu?.lp {
                        Text("\(lp) LP")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(meu?.position.rank.gradiente ?? LinearGradient(colors: [Color.gymMuted, Color.gymMuted], startPoint: .top, endPoint: .bottom))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(meu?.position.rank.gradienteSuave ?? LinearGradient(colors: [Color.gymLine, Color.gymLine], startPoint: .top, endPoint: .bottom)))
                    }
                }
                detalhe
            }
        }
    }

    private var fotos: some View {
        Image(ImagemExercicio.nome(chave))
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.gymLine, lineWidth: 1))
            .accessibilityIdentifier("fotoExercicio")
    }

    private var corPosicao: Color {
        meu?.position.rank.color ?? Color.gymMuted
    }

    private var estiloPosicao: AnyShapeStyle {
        meu?.position.rank.estilo ?? AnyShapeStyle(Color.gymMuted)
    }

    @ViewBuilder
    private var detalhe: some View {
        if let meu {
            if !linha1RM(meu).isEmpty {
                Text(linha1RM(meu))
                    .font(.caption)
                    .foregroundStyle(Color.gymMuted)
            }
            VStack(spacing: 2) {
                if meu.position.isOlympia, PostoMundial.tem(chave),
                   let posto = PostoMundial.posto(exercicio: chave, umRM: meu.bestUMRM, pesoKg: profile.pesoKg) {
                    Text("#\(posto.pt) " + Textos.t("em Portugal", "in Portugal") + " · #\(posto.mundo) " + Textos.t("no mundo", "in the world"))
                } else {
                    Text(Textos.t("Estás no top ", "You are in the top ") + "\(RankEngine.percentilTexto(RankEngine.percentil(for: meu.position, progress: meu.progress)))%" + Textos.t(" deste exercício", " of this exercise"))
                }
            }
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
            if meu.position.isOlympia {
                Text("\(meu.lp) LP" + Textos.t(" · o Olympia não tem tecto", " · Olympia has no ceiling"))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(meu.position.rank.estilo)
                RankProgressBar(position: meu.position, progress: 1)
            } else {
                RankProgressBar(position: meu.position, progress: meu.progress)
                if let seguinte = meu.next {
                    Text("Faltam \(String(format: "%.1f", seguinte.falta)) kg para \(seguinte.next.nome)")
                        .font(.caption2)
                        .foregroundStyle(Color.gymMuted)
                }
            }
        }
    }

    private var melhorSerie: WorkoutSet? {
        sets.filter { $0.standardID == chave }.max { $0.umRM < $1.umRM }
    }

    private func linha1RM(_ posicao: ExerciseRank) -> String {
        guard let serie = melhorSerie else { return "" }
        let kg = String(format: "%g", serie.pesoKg)
        return "\(kg) kg × \(serie.reps) reps"
    }

    @ViewBuilder
    private var escada: some View {
        if let limiares {
            VStack(spacing: 4) {
                ForEach(0..<RankPosition.total, id: \.self) { index in
                    nivel(index: index, limiares: limiares)
                }
            }
        } else {
            GymCard {
                Text(Textos.t("Este exercício é de peso corporal: o rank será calculado por repetições (versão seguinte).", "This is a bodyweight exercise: the rank will be computed from reps (next version)."))
                    .font(.caption)
                    .foregroundStyle(Color.gymMuted)
            }
        }
    }

    private func nivel(index: Int, limiares: RankThresholds) -> some View {
        let posicao = RankPosition.from(index: index)
        let atual = meu?.position == posicao
        let limite = limiares.cuts[index]
        return HStack(spacing: 8) {
            RankIcone(rank: posicao.rank, size: atual ? 26 : 20)
            Text(posicao.nome)
                .font(.system(size: 11.5, weight: atual ? .heavy : .regular))
                .foregroundStyle(atual ? posicao.rank.color : .white)
            Spacer()
            Text(alvo(limite: limite, posicao: posicao))
                .font(.system(size: 11, weight: atual ? .bold : .regular))
                .foregroundStyle(atual ? posicao.rank.color : Color.gymMuted)
            if atual {
                Text("←")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(posicao.rank.estilo)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 9).fill(fundo(atual: atual, posicao: posicao)))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(borda(atual: atual, posicao: posicao), lineWidth: 1))
    }

    private func alvo(limite: Double, posicao: RankPosition) -> String {
        let paraDez = arredondar(limite / (1 + 10.0 / 30))
        let kg = String(format: "%.0f", paraDez)
        if posicao.isOlympia {
            return limite > 0 ? "≥ \(kg) kg × 10" : "—"
        }
        return "\(kg) kg × 10"
    }

    private func arredondar(_ valor: Double) -> Double {
        valor.rounded()
    }

    private func fundo(atual: Bool, posicao: RankPosition) -> Color {
        atual ? posicao.rank.color.opacity(0.12) : Color.gymCard
    }

    private func borda(atual: Bool, posicao: RankPosition) -> Color {
        atual ? posicao.rank.color.opacity(0.5) : Color.gymLine
    }

}


struct EditarPRSheet: View {
    @Bindable var registo: WorkoutSet
    let entry: StandardEntry?
    let profile: UserProfile
    let onGuardar: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var kg: String = ""
    @State private var reps: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(Textos.t("Peso e repetições do recorde", "Record weight and reps")) {
                    HStack {
                        Text("kg")
                        Spacer()
                        TextField("kg", text: $kg)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(.white)
                    }
                    HStack {
                        Text("reps")
                        Spacer()
                        TextField("reps", text: $reps)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(.white)
                    }
                }
                Section {
                    Text(Textos.t("O rank e o LP são recalculados com os valores novos.",
                                  "Rank and LP are recalculated with the new values."))
                        .font(.caption)
                        .foregroundStyle(Color.gymMuted)
                }
            }
            .navigationTitle(Textos.t("Editar recorde", "Edit record"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Textos.t("Cancelar", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Textos.t("Guardar", "Save")) {
                        guardar()
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                kg = String(format: "%.1f", registo.pesoKg)
                if kg.hasSuffix(".0") { kg = String(kg.dropLast(2)) }
                reps = "\(registo.reps)"
            }
        }
    }

    private func guardar() {
        guard let peso = Double(kg.replacingOccurrences(of: ",", with: ".")),
              let repet = Int(reps), repet > 0 else { return }
        registo.pesoKg = peso
        registo.reps = repet
        if let entry {
            registo.umRM = RankEngine.oneRepMax(pesoKg: peso + profile.pesoKg * entry.fracao, reps: repet)
            registo.pontuacaoGuardada = SnapshotRank.pontuacao(pesoKg: peso, reps: repet,
                                                              entry: entry, perfil: profile)
        }
        onGuardar()
    }
}
