//
//  ProfileView.swift
//  GymRank
//
//  Perfil: dados que alimentam o cálculo, estado do catálogo e créditos.
//

import SwiftUI
import SwiftData

struct ProfileView: View {
    @Bindable var profile: UserProfile

    @Query private var exercises: [Exercise]
    @Query private var sets: [WorkoutSet]
    @AppStorage("idioma") private var idioma = "pt"
    @Environment(\.modelContext) private var contexto

    @State private var recalculados = 0

    private func recalcularTudo() {
        var total = 0
        for registo in sets {
            guard let id = registo.standardID, let entry = StandardsData.porId(id) else { continue }
            registo.pontuacaoGuardada = SnapshotRank.pontuacao(pesoKg: registo.pesoKg,
                                                              reps: max(1, registo.reps),
                                                              entry: entry, perfil: profile)
            total += 1
        }
        try? contexto.save()
        recalculados = total
    }

    private func campo(_ titulo: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(titulo)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color.gymMuted)
            Text(valor)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.gymCard2))
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    GymCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(text: Textos.t("Perfil", "Profile"))
                            HStack(spacing: 8) {
                                campo("Nome", profile.nome.isEmpty ? "—" : profile.nome)
                                campo("Sexo", profile.sexo.nome)
                            }
                            HStack(spacing: 8) {
                                campo(Textos.t("Idade", "Age"), "\(profile.idade) " + Textos.t("anos", "yrs"))
                                campo(Textos.t("Peso", "Weight"), String(format: "%.1f kg", profile.pesoKg))
                                campo(Textos.t("Altura", "Height"), String(format: "%.0f cm", profile.alturaCm))
                            }
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(Textos.t("Descanso entre exercícios", "Rest between exercises"))
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.gymMuted)
                                    Text(Textos.t("tempo de pausa entre séries", "pause between sets"))
                                        .font(.system(size: 8))
                                        .foregroundStyle(Color.gymMuted.opacity(0.7))
                                }
                                Spacer()
                                HStack(spacing: 8) {
                                    botaoDescanso(sistema: "minus", delta: -15)
                                    Text(SessionEngine.formato(profile.descansoSegundos))
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(minWidth: 44)
                                    botaoDescanso(sistema: "plus", delta: 15)
                                }
                            }
                            .accessibilityIdentifier("descansoPerfil")

                            HStack(spacing: 8) {
                                Text(Textos.t("Idioma", "Language"))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.gymMuted)
                                Spacer()
                                Picker("", selection: $idioma) {
                                    ForEach(Idioma.allCases) { opcao in
                                        Text(opcao.nome).tag(opcao.rawValue)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 170)
                                .accessibilityIdentifier("seletorIdioma")
                            }
                        }
                    }

                    NavigationLink {
                        OnboardingView(existing: profile)
                    } label: {
                        Text(Textos.t("Editar perfil", "Edit profile"))
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 13).fill(Color.gymCard))
                            .foregroundStyle(.white)
                    }
                    .accessibilityIdentifier("editarPerfil")

                    Button {
                        recalcularTudo()
                    } label: {
                        Text(recalculados > 0
                             ? Textos.t("Recalculadas \(recalculados) séries", "Recalculated \(recalculados) sets")
                             : Textos.t("Recalcular pontuações", "Recalculate scores"))
                            .font(.system(size: 14, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 13).fill(Color.gymAccent.opacity(0.18)))
                            .foregroundStyle(Color.gymAccent)
                    }
                    .accessibilityIdentifier("recalcularPontuacoes")

                    GymCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(text: Textos.t("Dias de treino", "Training days"))
                            CalendarioTreinos(dias: Progresso.diasComTreino(sets),
                                              registos: sets,
                                              nome: { id in
                                                  exercises.first { $0.standardID == id }?.nome ?? id
                                              },
                                              perfil: profile)
                        }
                    }

                    GymCard {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionTitle(text: Textos.t("Catálogo", "Catalogue"))
                            Text("\(exercises.count) " + Textos.t("exercícios, todos com rank publicado.", "exercises, all with published ranks."))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                            Text(Textos.t("O catálogo vem incluído na app: sem API externa e sem rede. Só entram exercícios com limiares de força publicados, para que todos tenham rank.", "The catalogue ships inside the app: no external API, no network. Only exercises with published strength standards are included, so every one has a rank."))
                                .font(.caption)
                                .foregroundStyle(Color.gymMuted)
                        }
                    }

                    Text(Textos.t("Ilustrações: RepDB (repdb.dev) · Ranks: Strength Level (2026) · 1RM: Epley", "Illustrations: RepDB (repdb.dev) · Ranks: Strength Level (2026) · 1RM: Epley"))
                        .font(.system(size: 9))
                        .foregroundStyle(Color.gymMuted.opacity(0.75))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 2)

                }
                .padding(16)
            }
        }
        .navigationTitle(Textos.t("Perfil", "Profile"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func botaoDescanso(sistema: String, delta: Int) -> some View {
        Button {
            let novo = profile.descansoSegundos + delta
            profile.descansoSegundos = min(180, max(30, novo))
        } label: {
            Image(systemName: sistema)
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Color.gymAccent)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Color.gymCard2))
                .overlay(Circle().stroke(Color.gymLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func linha(_ titulo: String, _ valor: String) -> some View {
        HStack {
            Text(titulo).font(.caption).foregroundStyle(Color.gymMuted)
            Spacer()
            Text(valor).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
        }
    }
}
