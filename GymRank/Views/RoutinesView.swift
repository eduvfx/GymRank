//
//  RoutinesView.swift
//  GymRank
//
//  Separação "Rotinas": lista de rotinas, criação/edição e escolha de exercícios.
//

import SwiftUI
import SwiftData

/// Uma escolha de exercício dentro do editor de rotinas (valor imutável, não um modelo).
struct Escolha: Identifiable, Hashable {
    let id = UUID()
    let nome: String
    let standardID: String
    let parte: BodyPart
}

struct RoutinesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.ordem) private var rotinas: [Routine]
    @Query(sort: \RoutineItem.ordem) private var itens: [RoutineItem]
    @Query private var sets: [WorkoutSet]
    @Query private var profiles: [UserProfile]
    @State private var criar = false
    @State private var editar: Routine?
    @State private var apagar: Routine?

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if rotinas.isEmpty {
                        GymCard {
                            VStack(alignment: .leading, spacing: 6) {
                                SectionTitle(text: Textos.t("Ainda sem workouts", "No workouts yet"))
                                Text(Textos.t("Um workout é um conjunto de exercícios com séries e repetições-alvo. Cria o primeiro e treina a partir dele.", "A workout is a set of exercises with target sets and reps. Create the first one and train from it."))
                                    .font(.caption).foregroundStyle(Color.gymMuted)
                            }
                        }
                    }
                    if !rotinas.isEmpty {
                        Button { ordenar() } label: {
                            Text(Textos.t("Ordenar exercícios por rank", "Sort exercises by rank"))
                                .font(.system(size: 13, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(rotinas) { rotina in
                        HStack(spacing: 6) {
                            NavigationLink {
                                RoutineDetailView(rotina: rotina)
                            } label: {
                                cartao(rotina)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("cartaoRotina")

                            Menu {
                                Button { editar = rotina } label: {
                                    Label(Textos.t("Editar", "Edit"), systemImage: "pencil")
                                }
                                Button { duplicar(rotina) } label: {
                                    Label(Textos.t("Duplicar", "Duplicate"), systemImage: "doc.on.doc")
                                }
                                Button { editar = rotina } label: {
                                    Label(Textos.t("Reordenar exercícios", "Reorder exercises"), systemImage: "arrow.up.arrow.down")
                                }
                                Button(role: .destructive) { apagar = rotina } label: {
                                    Label(Textos.t("Apagar", "Delete"), systemImage: "trash")
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color.gymMuted)
                                    .frame(width: 34, height: 34)
                                    .background(Circle().fill(Color.gymCard))
                            }
                            .accessibilityIdentifier("menuRotina")
                        }
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(Textos.t("Workouts", "Workouts"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { criar = true } label: { Image(systemName: "plus") }
                    .accessibilityIdentifier("novaRotina")
            }
        }
        .sheet(isPresented: $criar) {
            RoutineEditorView(rotina: nil)
        }
        .sheet(item: $editar) { escolhida in
            RoutineEditorView(rotina: escolhida)
        }
        .confirmationDialog(
            Textos.t("Apagar este workout?", "Delete this workout?"),
            isPresented: Binding(get: { apagar != nil }, set: { if !$0 { apagar = nil } }),
            titleVisibility: .visible
        ) {
            Button(Textos.t("Apagar workout", "Delete workout"), role: .destructive) {
                if let alvo = apagar { remover(alvo) }
                apagar = nil
            }
            Button(Textos.t("Cancelar", "Cancel"), role: .cancel) { apagar = nil }
        }
    }

    private func cartao(_ rotina: Routine) -> some View {
        let meus = itens.filter { $0.rotinaUID == rotina.uid }.sorted { $0.ordem < $1.ordem }
        let series = meus.reduce(0) { $0 + $1.seriesAlvo }
        let primeiros = meus.prefix(3).map(\.exercicioNome)
        return GymCard {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(rotina.nome)
                        .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    if primeiros.isEmpty {
                        Text(Textos.t("sem exercícios", "no exercises"))
                            .font(.caption).foregroundStyle(Color.gymMuted)
                    } else {
                        Text(primeiros.joined(separator: " · "))
                            .font(.caption).foregroundStyle(Color.gymMuted).lineLimit(2)
                        if meus.count > 3 {
                            Text(Textos.t("+", "+") + "\(meus.count - 3) " + Textos.t("exercícios", "exercises"))
                                .font(.caption2).foregroundStyle(Color.gymMuted)
                        }
                        Text("\(meus.count) " + Textos.t("exercícios · ", "exercises · ") + "\(series) " + Textos.t("séries", "sets"))
                            .font(.caption2).foregroundStyle(Color.gymMuted)
                    }
                    if !rotina.notas.isEmpty {
                        Text(rotina.notas).font(.caption2).foregroundStyle(Color.gymMuted).lineLimit(1)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Color.gymMuted)
            }
        }
    }

    private func pontuacao(_ standardID: String) -> Double {
        guard let perfil = profiles.first, let entry = StandardsData.porId(standardID) else { return 0 }
        let lim = RankEngine.thresholds(entry: entry, sexo: perfil.sexo,
                                        pesoKg: perfil.pesoKg, idade: perfil.idade)
        guard let melhor = sets.filter({ $0.standardID == standardID }).map(\.umRM).max() else { return 0 }
        let pos = lim.position(forUMRM: melhor)
        return Double(pos.index)
    }

    private func ordenar() {
        for rotina in rotinas {
            let meus = itens.filter { $0.rotinaUID == rotina.uid }
                .sorted { pontuacao($0.standardID) < pontuacao($1.standardID) }
            for (indice, item) in meus.enumerated() { item.ordem = indice }
        }
        try? context.save()
    }

    private func remover(_ rotina: Routine) {
        for item in itens where item.rotinaUID == rotina.uid { context.delete(item) }
        context.delete(rotina)
        try? context.save()
    }

    private func duplicar(_ rotina: Routine) {
        let copia = Routine(nome: rotina.nome + Textos.t(" (cópia)", " (copy)"), notas: rotina.notas,
                            ordem: (rotinas.map(\.ordem).max() ?? 0) + 1)
        context.insert(copia)
        for item in itens.filter({ $0.rotinaUID == rotina.uid }).sorted(by: { $0.ordem < $1.ordem }) {
            context.insert(RoutineItem(rotinaUID: copia.uid, standardID: item.standardID,
                                       exercicioNome: item.exercicioNome, parte: item.parte,
                                       ordem: item.ordem, seriesAlvo: item.seriesAlvo, repsAlvo: item.repsAlvo))
        }
        try? context.save()
    }
}

// MARK: - Editor de rotina

struct RoutineEditorView: View {
    let rotina: Routine?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var todasRotinas: [Routine]
    @Query(sort: \RoutineItem.ordem) private var todosItens: [RoutineItem]
    @Query private var profiles: [UserProfile]

    @State private var nome = ""
    @State private var notas = ""
    @State private var series = 3
    @State private var reps = 8
    @State private var escolhas: [Escolha] = []
    @State private var escolherExercicio = false
    @State private var carregado = false

    private var descanso: Int { profiles.first?.descansoSegundos ?? 90 }

    var body: some View {
        NavigationStack {
            Form {
                Section("Rotina") {
                    TextField("Nome (ex.: Peito e tríceps)", text: $nome)
                        .accessibilityIdentifier("nomeRotina")
                    TextField("Notas (opcional)", text: $notas)
                }

                Section("Séries e repetições-alvo") {
                    Stepper("Séries: \(series)", value: $series, in: 1...8)
                    Stepper("Repetições: \(reps)", value: $reps, in: 1...30)
                    LabeledContent("Descanso", value: SessionEngine.formato(descanso))
                }

                Section("Exercícios (\(escolhas.count))") {
                    ForEach(escolhas) { escolha in
                        HStack(spacing: 10) {
                            Image(ImagemExercicio.nome(escolha.standardID))
                                .resizable()
                                .scaledToFit()
                                .frame(width: 46, height: 46)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.gymCard2))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(escolha.nome).font(.system(size: 14, weight: .semibold))
                                Text(escolha.parte.nome).font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .onDelete { indices in escolhas.remove(atOffsets: indices) }
                    .onMove { origem, destino in escolhas.move(fromOffsets: origem, toOffset: destino) }

                    Button("Adicionar exercício") { escolherExercicio = true }
                        .accessibilityIdentifier("adicionarExercicioRotina")
                }
            }
            .navigationTitle(rotina == nil ? Textos.t("Novo workout", "New workout") : Textos.t("Editar workout", "Edit workout"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .disabled(nome.trimmingCharacters(in: .whitespaces).isEmpty || escolhas.isEmpty)
                        .accessibilityIdentifier("guardarRotina")
                }
            }
            .sheet(isPresented: $escolherExercicio) {
                ExercicioPickerList(
                    escolhidos: escolhas.map(\.standardID),
                    onAlternar: { exercicio in
                        if let indice = escolhas.firstIndex(where: { $0.standardID == exercicio.standardID }) {
                            escolhas.remove(at: indice)
                        } else {
                            escolhas.append(Escolha(nome: exercicio.nome, standardID: exercicio.standardID, parte: exercicio.parte))
                        }
                    },
                    onConcluir: { escolherExercicio = false }
                )
            }
            .onAppear(perform: carregar)
        }
    }

    private func carregar() {
        guard !carregado else { return }
        carregado = true
        guard let rotina else { return }
        nome = rotina.nome
        notas = rotina.notas
        let meus = todosItens.filter { $0.rotinaUID == rotina.uid }
        escolhas = meus.map { Escolha(nome: $0.exercicioNome, standardID: $0.standardID, parte: $0.parte) }
        if let primeiro = meus.first {
            series = primeiro.seriesAlvo
            reps = primeiro.repsAlvo
        }
    }

    private func guardar() {
        let alvo: Routine
        if let rotina {
            alvo = rotina
            alvo.nome = nome
            alvo.notas = notas
            for item in todosItens where item.rotinaUID == rotina.uid { context.delete(item) }
        } else {
            alvo = Routine(nome: nome, notas: notas, ordem: (todasRotinas.map(\.ordem).max() ?? 0) + 1)
            context.insert(alvo)
        }
        for (indice, escolha) in escolhas.enumerated() {
            let item = RoutineItem(rotinaUID: alvo.uid, standardID: escolha.standardID,
                                   exercicioNome: escolha.nome, parte: escolha.parte,
                                   ordem: indice, seriesAlvo: series, repsAlvo: reps)
            context.insert(item)
        }
        try? context.save()
        dismiss()
    }
}

// MARK: - Lista de exercícios do catálogo (reutilizada no treino)

struct ExercicioPickerList: View {
    let escolhidos: [String]
    let onAlternar: (Exercise) -> Void
    let onConcluir: () -> Void

    @Query(sort: \Exercise.nome) private var exercicios: [Exercise]
    @State private var busca = ""
    @State private var musculosFiltrados: Set<Muscle> = []

    private var filtrados: [Exercise] {
        var base = exercicios
        if !musculosFiltrados.isEmpty {
            base = base.filter { exercicio in
                guard let musculo = exercicio.standard?.musculo else { return false }
                return musculosFiltrados.contains(musculo)
            }
        }
        guard !busca.isEmpty else { return Popularidade.ordenar(base) }
        return Popularidade.ordenar(base.filter { $0.nome.localizedCaseInsensitiveContains(busca) })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.gymBackground.ignoresSafeArea()
                VStack(spacing: 8) {
                    BotaoFiltroMusculo(
                        musculos: $musculosFiltrados,
                        total: { escolha in
                            exercicios.filter { ex in
                                guard let m = ex.standard?.musculo else { return false }
                                return escolha.isEmpty || escolha.contains(m)
                            }.count
                        },
                        aplicar: {}
                    )
                    .padding(.top, 4)
                    .padding(.horizontal, 2)
                    List(filtrados) { ex in
                        Button {
                            onAlternar(ex)
                        } label: {
                            HStack(spacing: 12) {
                                Image(ImagemExercicio.nome(ex.standardID))
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 64, height: 64)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard2))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ex.nome)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(escolhidos.contains(ex.standardID) ? Color.gymAccent : .white)
                                    if let musculo = ex.standard?.musculo {
                                        HStack(spacing: 4) {
                                            Image("musculo-\(musculo.rawValue)")
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 12, height: 12)
                                            Text(musculo.nome)
                                                .font(.caption2)
                                                .foregroundStyle(Color(hex: "9AA6BE"))
                                        }
                                    }
                                }
                                Spacer()
                                if escolhidos.contains(ex.standardID) {
                                    Image(systemName: "checkmark").foregroundStyle(Color.gymAccent)
                                }
                            }
                        }
                        .listRowBackground(Color.gymCard)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
                .searchable(text: $busca, prompt: "Procurar exercício")
            }
            .navigationTitle(Textos.t("Adicionar exercícios (\(escolhidos.count))", "Add exercises (\(escolhidos.count))"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Textos.t("Concluir", "Done")) { onConcluir() }
                        .foregroundStyle(Color.gymAccent)
                }
            }
        }
    }
}

//  RoutinesView.swift
//  GymRank
//
//  Separação "Rotinas": lista de rotinas, criação/edição e escolha de exercícios.
//

import SwiftUI
import SwiftData

/// Uma escolha de exercício dentro do editor de rotinas (valor imutável, não um modelo).
struct Escolha: Identifiable, Hashable {
    let id = UUID()
    let nome: String
    let standardID: String
    let parte: BodyPart
}

struct RoutinesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.ordem) private var rotinas: [Routine]
    @Query(sort: \RoutineItem.ordem) private var itens: [RoutineItem]
    @Query private var sets: [WorkoutSet]
    @Query private var profiles: [UserProfile]
    @State private var criar = false
    @State private var editar: Routine?
    @State private var apagar: Routine?

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if rotinas.isEmpty {
                        GymCard {
                            VStack(alignment: .leading, spacing: 6) {
                                SectionTitle(text: Textos.t("Ainda sem workouts", "No workouts yet"))
                                Text(Textos.t("Um workout é um conjunto de exercícios com séries e repetições-alvo. Cria o primeiro e treina a partir dele.", "A workout is a set of exercises with target sets and reps. Create the first one and train from it."))
                                    .font(.caption).foregroundStyle(Color.gymMuted)
                            }
                        }
                    }
                    if !rotinas.isEmpty {
                        Button { ordenar() } label: {
                            Text(Textos.t("Ordenar exercícios por rank", "Sort exercises by rank"))
                                .font(.system(size: 13, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(rotinas) { rotina in
                        HStack(spacing: 6) {
                            NavigationLink {
                                RoutineDetailView(rotina: rotina)
                            } label: {
                                cartao(rotina)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("cartaoRotina")

                            Menu {
                                Button { editar = rotina } label: {
                                    Label(Textos.t("Editar", "Edit"), systemImage: "pencil")
                                }
                                Button { duplicar(rotina) } label: {
                                    Label(Textos.t("Duplicar", "Duplicate"), systemImage: "doc.on.doc")
                                }
                                Button { editar = rotina } label: {
                                    Label(Textos.t("Reordenar exercícios", "Reorder exercises"), systemImage: "arrow.up.arrow.down")
                                }
                                Button(role: .destructive) { apagar = rotina } label: {
                                    Label(Textos.t("Apagar", "Delete"), systemImage: "trash")
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color.gymMuted)
                                    .frame(width: 34, height: 34)
                                    .background(Circle().fill(Color.gymCard))
                            }
                            .accessibilityIdentifier("menuRotina")
                        }
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(Textos.t("Workouts", "Workouts"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { criar = true } label: { Image(systemName: "plus") }
                    .accessibilityIdentifier("novaRotina")
            }
        }
        .sheet(isPresented: $criar) {
            RoutineEditorView(rotina: nil)
        }
        .sheet(item: $editar) { escolhida in
            RoutineEditorView(rotina: escolhida)
        }
        .confirmationDialog(
            Textos.t("Apagar este workout?", "Delete this workout?"),
            isPresented: Binding(get: { apagar != nil }, set: { if !$0 { apagar = nil } }),
            titleVisibility: .visible
        ) {
            Button(Textos.t("Apagar workout", "Delete workout"), role: .destructive) {
                if let alvo = apagar { remover(alvo) }
                apagar = nil
            }
            Button(Textos.t("Cancelar", "Cancel"), role: .cancel) { apagar = nil }
        }
    }

    private func cartao(_ rotina: Routine) -> some View {
        let meus = itens.filter { $0.rotinaUID == rotina.uid }.sorted { $0.ordem < $1.ordem }
        let series = meus.reduce(0) { $0 + $1.seriesAlvo }
        let primeiros = meus.prefix(3).map(\.exercicioNome)
        return GymCard {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(rotina.nome)
                        .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    if primeiros.isEmpty {
                        Text(Textos.t("sem exercícios", "no exercises"))
                            .font(.caption).foregroundStyle(Color.gymMuted)
                    } else {
                        Text(primeiros.joined(separator: " · "))
                            .font(.caption).foregroundStyle(Color.gymMuted).lineLimit(2)
                        if meus.count > 3 {
                            Text(Textos.t("+", "+") + "\(meus.count - 3) " + Textos.t("exercícios", "exercises"))
                                .font(.caption2).foregroundStyle(Color.gymMuted)
                        }
                        Text("\(meus.count) " + Textos.t("exercícios · ", "exercises · ") + "\(series) " + Textos.t("séries", "sets"))
                            .font(.caption2).foregroundStyle(Color.gymMuted)
                    }
                    if !rotina.notas.isEmpty {
                        Text(rotina.notas).font(.caption2).foregroundStyle(Color.gymMuted).lineLimit(1)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Color.gymMuted)
            }
        }
    }

    private func pontuacao(_ standardID: String) -> Double {
        guard let perfil = profiles.first, let entry = StandardsData.porId(standardID) else { return 0 }
        let lim = RankEngine.thresholds(entry: entry, sexo: perfil.sexo,
                                        pesoKg: perfil.pesoKg, idade: perfil.idade)
        guard let melhor = sets.filter({ $0.standardID == standardID }).map(\.umRM).max() else { return 0 }
        let pos = lim.position(forUMRM: melhor)
        return Double(pos.index)
    }

    private func ordenar() {
        for rotina in rotinas {
            let meus = itens.filter { $0.rotinaUID == rotina.uid }
                .sorted { pontuacao($0.standardID) < pontuacao($1.standardID) }
            for (indice, item) in meus.enumerated() { item.ordem = indice }
        }
        try? context.save()
    }

    private func remover(_ rotina: Routine) {
        for item in itens where item.rotinaUID == rotina.uid { context.delete(item) }
        context.delete(rotina)
        try? context.save()
    }

    private func duplicar(_ rotina: Routine) {
        let copia = Routine(nome: rotina.nome + Textos.t(" (cópia)", " (copy)"), notas: rotina.notas,
                            ordem: (rotinas.map(\.ordem).max() ?? 0) + 1)
        context.insert(copia)
        for item in itens.filter({ $0.rotinaUID == rotina.uid }).sorted(by: { $0.ordem < $1.ordem }) {
            context.insert(RoutineItem(rotinaUID: copia.uid, standardID: item.standardID,
                                       exercicioNome: item.exercicioNome, parte: item.parte,
                                       ordem: item.ordem, seriesAlvo: item.seriesAlvo, repsAlvo: item.repsAlvo))
        }
        try? context.save()
    }
}

// MARK: - Editor de rotina

struct RoutineEditorView: View {
    let rotina: Routine?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var todasRotinas: [Routine]
    @Query(sort: \RoutineItem.ordem) private var todosItens: [RoutineItem]
    @Query private var profiles: [UserProfile]

    @State private var nome = ""
    @State private var notas = ""
    @State private var series = 3
    @State private var reps = 8
    @State private var escolhas: [Escolha] = []
    @State private var escolherExercicio = false
    @State private var carregado = false

    private var descanso: Int { profiles.first?.descansoSegundos ?? 90 }

    var body: some View {
        NavigationStack {
            Form {
                Section("Rotina") {
                    TextField("Nome (ex.: Peito e tríceps)", text: $nome)
                        .accessibilityIdentifier("nomeRotina")
                    TextField("Notas (opcional)", text: $notas)
                }

                Section("Séries e repetições-alvo") {
                    Stepper("Séries: \(series)", value: $series, in: 1...8)
                    Stepper("Repetições: \(reps)", value: $reps, in: 1...30)
                    LabeledContent("Descanso", value: SessionEngine.formato(descanso))
                }

                Section("Exercícios (\(escolhas.count))") {
                    ForEach(escolhas) { escolha in
                        HStack(spacing: 10) {
                            Image(ImagemExercicio.nome(escolha.standardID))
                                .resizable()
                                .scaledToFit()
                                .frame(width: 46, height: 46)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.gymCard2))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(escolha.nome).font(.system(size: 14, weight: .semibold))
                                Text(escolha.parte.nome).font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .onDelete { indices in escolhas.remove(atOffsets: indices) }
                    .onMove { origem, destino in escolhas.move(fromOffsets: origem, toOffset: destino) }

                    Button("Adicionar exercício") { escolherExercicio = true }
                        .accessibilityIdentifier("adicionarExercicioRotina")
                }
            }
            .navigationTitle(rotina == nil ? Textos.t("Novo workout", "New workout") : Textos.t("Editar workout", "Edit workout"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .disabled(nome.trimmingCharacters(in: .whitespaces).isEmpty || escolhas.isEmpty)
                        .accessibilityIdentifier("guardarRotina")
                }
            }
            .sheet(isPresented: $escolherExercicio) {
                ExercicioPickerList(
                    escolhidos: escolhas.map(\.standardID),
                    onAlternar: { exercicio in
                        if let indice = escolhas.firstIndex(where: { $0.standardID == exercicio.standardID }) {
                            escolhas.remove(at: indice)
                        } else {
                            escolhas.append(Escolha(nome: exercicio.nome, standardID: exercicio.standardID, parte: exercicio.parte))
                        }
                    },
                    onConcluir: { escolherExercicio = false }
                )
            }
            .onAppear(perform: carregar)
        }
    }

    private func carregar() {
        guard !carregado else { return }
        carregado = true
        guard let rotina else { return }
        nome = rotina.nome
        notas = rotina.notas
        let meus = todosItens.filter { $0.rotinaUID == rotina.uid }
        escolhas = meus.map { Escolha(nome: $0.exercicioNome, standardID: $0.standardID, parte: $0.parte) }
        if let primeiro = meus.first {
            series = primeiro.seriesAlvo
            reps = primeiro.repsAlvo
        }
    }

    private func guardar() {
        let alvo: Routine
        if let rotina {
            alvo = rotina
            alvo.nome = nome
            alvo.notas = notas
            for item in todosItens where item.rotinaUID == rotina.uid { context.delete(item) }
        } else {
            alvo = Routine(nome: nome, notas: notas, ordem: (todasRotinas.map(\.ordem).max() ?? 0) + 1)
            context.insert(alvo)
        }
        for (indice, escolha) in escolhas.enumerated() {
            let item = RoutineItem(rotinaUID: alvo.uid, standardID: escolha.standardID,
                                   exercicioNome: escolha.nome, parte: escolha.parte,
                                   ordem: indice, seriesAlvo: series, repsAlvo: reps)
            context.insert(item)
        }
        try? context.save()
        dismiss()
    }
}

// MARK: - Lista de exercícios do catálogo (reutilizada no treino)
