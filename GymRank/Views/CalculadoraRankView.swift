import SwiftUI
import SwiftData

struct CalculadoraRankView: View {
    let profile: UserProfile
    let exercises: [Exercise]
    let preselect: Exercise?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var selecionado = ""
    @State private var peso: Double = 60
    @State private var reps: Int = 5
    @State private var mensagem: String?

    private var comStandard: [Exercise] {
        exercises.filter { $0.standard != nil }.sorted { $0.nome < $1.nome }
    }

    private var exercicio: Exercise? {
        comStandard.first { $0.standardID == selecionado }
    }

    private var umRM: Double { RankEngine.oneRepMax(pesoKg: peso, reps: reps) }

    private var limiares: RankThresholds? {
        guard let standard = exercicio?.standard else { return nil }
        let t = RankEngine.thresholds(entry: standard, sexo: profile.sexo,
                                      pesoKg: profile.pesoKg, idade: profile.idade)
        return t.isEmpty ? nil : t
    }

    private var posicao: RankPosition? {
        limiares.map { $0.position(forUMRM: umRM) }
    }

    private var pontos: Int? {
        guard let limiares, let posicao, posicao.isOlympia else { return nil }
        return limiares.olympiaPoints(forUMRM: umRM)
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    GymCard {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionTitle(text: "Exercício")
                            Picker("Exercício", selection: $selecionado) {
                                ForEach(comStandard) { ex in
                                    Text(ex.nome).tag(ex.standardID)
                                }
                            }
                            .pickerStyle(.menu)
                            .accessibilityIdentifier("pickerExercicio")
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(text: "Peso levantado")
                            Stepper(value: $peso, in: 0...500, step: 0.5) {
                                Text(String(format: "%.1f kg", peso))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .accessibilityIdentifier("stepperPeso")
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(text: "Repetições")
                            Stepper(value: $reps, in: 1...30) {
                                Text("\(reps)")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .accessibilityIdentifier("stepperReps")
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(text: "Rank calculado")
                            HStack(alignment: .firstTextBaseline) {
                                Text(String(format: "%.1f kg", umRM))
                                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                                    .foregroundStyle(.white)
                                Spacer()
                                if let posicao {
                                    RankBadge(position: posicao)
                                }
                            }
                            .accessibilityIdentifier("resultadoRank")
                            if let pontos {
                                Text("\(pontos) pontos no Olympia. A pontuação sobe sem tecto.")
                                    .font(.caption2)
                                    .foregroundStyle(Color.gymMuted)
                            } else if let limiares, let posicao, let next = limiares.kilosToNext(value: umRM) {
                                Text("Faltam \(String(format: "%.1f", next.falta)) kg para \(next.next.nome).")
                                    .font(.caption2)
                                    .foregroundStyle(Color.gymMuted)
                            }
                            Text("1RM = peso × (1 + repetições/30).")
                                .font(.caption2)
                                .foregroundStyle(Color.gymMuted)
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(text: "Queres guardar este rank?")
                            Button {
                                guardar()
                            } label: {
                                Text("Guardar rank")
                                    .font(.system(size: 16, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymAccent))
                                    .foregroundStyle(.white)
                            }
                            .disabled(exercicio == nil)
                            .accessibilityIdentifier("guardarRank")

                            Button {
                                descartar()
                            } label: {
                                Text("Não guardar")
                                    .font(.system(size: 15, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.gymBorder, lineWidth: 1))
                                    .foregroundStyle(Color.gymMuted)
                            }
                            .accessibilityIdentifier("descartarRank")

                            if let mensagem {
                                Text(mensagem)
                                    .font(.caption2)
                                    .foregroundStyle(Color.gymMuted)
                                    .accessibilityIdentifier("mensagemCalculadora")
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle("Calculadora de rank")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let preselect {
                selecionado = preselect.standardID
            } else if selecionado.isEmpty, let first = comStandard.first?.standardID {
                selecionado = first
            }
        }
    }

    private func guardar() {
        guard let exercicio else { return }
        let standardID = exercicio.standardID
        context.insert(WorkoutSet(exercicioID: standardID,
                                  standardID: standardID,
                                  pesoKg: peso,
                                  reps: reps,
                                  series: 1))
        try? context.save()
        mensagem = "Rank guardado. Já conta para o histórico e para o rank desta parte do corpo."
    }

    private func descartar() {
        mensagem = "Não guardado. Podes ajustar o peso ou as repetições e calcular outra vez."
    }
}
