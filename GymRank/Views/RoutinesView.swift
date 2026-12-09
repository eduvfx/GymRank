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
    var series: Int = 2
    var reps: Int = 10
    var kgPorSerie: [String] = []
    var repsPorSerie: [String] = []

    func kg(_ indice: Int) -> String { indice < kgPorSerie.count ? kgPorSerie[indice] : "" }
    func repsDaSerie(_ indice: Int) -> String {
        indice < repsPorSerie.count && !repsPorSerie[indice].isEmpty ? repsPorSerie[indice] : "\(reps)"
    }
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
        let imagens = meus.prefix(3).map(\.standardID)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(rotina.nome)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                    Text("\(meus.count) " + Textos.t("exercícios", "exercises") + " · \(series) " + Textos.t("séries", "sets"))
                        .font(.system(size: 14))
                        .foregroundStyle(Color.gymMuted)
                }
                Spacer(minLength: 4)
                HStack(spacing: -14) {
                    ForEach(Array(imagens.enumerated()), id: \.offset) { _, id in
                        Image(ImagemExercicio.nome(id))
                            .resizable()
                            .scaledToFill()
                            .frame(width: 46, height: 46)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.gymCard, lineWidth: 2))
                    }
                }
            }
            Text(Textos.t("COMEÇAR", "START") + "  ▶")
                .font(.system(size: 16, weight: .black))
                .tracking(1)
                .foregroundStyle(Color(hex: "0B0E14"))
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(RoundedRectangle(cornerRadius: 26).fill(Color.gymAccent))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.gymCard))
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
    @Query private var todasSeries: [WorkoutSet]
    @Query private var catalogo: [Exercise]

    private var resumo: RankSummary? {
        guard let perfil = profiles.first else { return nil }
        return RankSummary.compute(profile: perfil, sets: todasSeries, exercises: catalogo)
    }

    @State private var nome = ""
    @State private var notas = ""
    @State private var series = 2
    @State private var reps = 10
    @State private var escolhas: [Escolha] = []
    @State private var escolherExercicio = false
    @State private var aReordenar = false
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
                    Stepper(Textos.t("Séries: ", "Sets: ") + "\(series)", value: $series, in: 1...10)
                    Stepper(Textos.t("Repetições: ", "Reps: ") + "\(reps)", value: $reps, in: 1...30)
                    LabeledContent("Descanso", value: SessionEngine.formato(descanso))
                }

                Section("Exercícios (\(escolhas.count))") {
                    ForEach(escolhas) { escolha in
                        VStack(alignment: .leading, spacing: 8) {
                            if let perfil = profiles.first,
                               let exercicio = catalogo.first(where: { $0.standardID == escolha.standardID }) {
                                NavigationLink {
                                    ExerciseDetailView(profile: perfil, exercise: exercicio)
                                } label: {
                                    cabecalhoEscolha(escolha)
                                }
                                .buttonStyle(.plain)
                            } else {
                                cabecalhoEscolha(escolha)
                            }
                            HStack(spacing: 6) {
                                Text(Textos.t("SÉRIE", "SET"))
                                    .frame(width: 34, alignment: .leading)
                                Text(Textos.t("ANTERIOR", "PREV")).frame(width: 62, alignment: .center)
                                Text("KG").frame(maxWidth: .infinity, alignment: .leading)
                                Text("REPS").frame(maxWidth: .infinity, alignment: .leading)
                                Spacer().frame(width: 28)
                            }
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Color.gymMuted)

                            ForEach(0..<max(1, escolha.series), id: \.self) { numero in
                                HStack(spacing: 6) {
                                    Text("\(numero + 1)")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.white)
                                        .frame(width: 34, height: 34)
                                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: "0F1420")))
                                    Text(anteriorTexto(escolha.standardID, numero, escolha.series))
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color.gymMuted)
                                        .frame(width: 62, alignment: .center)
                                    campoNumero(escolha.kg(numero), dica: "—") { texto in
                                        mudar(escolha.id) { alvo in
                                            var lista = alvo.kgPorSerie
                                            while lista.count <= numero { lista.append("") }
                                            lista[numero] = texto
                                            alvo.kgPorSerie = lista
                                        }
                                    }
                                    campoNumero(escolha.repsDaSerie(numero), dica: "\(escolha.reps)") { texto in
                                        mudar(escolha.id) { alvo in
                                            var lista = alvo.repsPorSerie
                                            while lista.count <= numero { lista.append("") }
                                            lista[numero] = texto
                                            alvo.repsPorSerie = lista
                                        }
                                    }
                                    Button {
                                        mudar(escolha.id) { alvo in
                                            alvo.series = max(1, alvo.series - 1)
                                        }
                                    } label: {
                                        Image(systemName: "minus")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(.white)
                                            .frame(width: 28, height: 28)
                                            .background(Circle().fill(Color(hex: "E5484D")))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Button {
                                mudar(escolha.id) { alvo in
                                    alvo.series = min(10, alvo.series + 1)
                                }
                            } label: {
                                Text("＋ " + Textos.t("ADICIONAR SÉRIE", "ADD SET"))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Color.gymAccent)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard))
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 10)

                            HStack(spacing: 14) {
                                Spacer()
                                Menu {
                                    Button { aReordenar = true } label: {
                                        Label(Textos.t("Reordenar", "Reorder"), systemImage: "arrow.up.arrow.down")
                                    }
                                    Button(role: .destructive) {
                                        escolhas.removeAll { $0.id == escolha.id }
                                    } label: {
                                        Label(Textos.t("Remover", "Remove"), systemImage: "trash")
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .foregroundStyle(Color.gymMuted)
                                }
                            }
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
            .sheet(isPresented: $aReordenar) {
                ReorderExercisesView(escolhas: $escolhas) { aReordenar = false }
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
                    onConcluir: { escolherExercicio = false },
                    resumo: resumo
                )
            }
            .onAppear(perform: carregar)
        }
    }


    private func cabecalhoEscolha(_ escolha: Escolha) -> some View {
        HStack(spacing: 12) {
            Image(ImagemExercicio.nome(escolha.standardID))
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(escolha.nome).font(.system(size: 14, weight: .semibold))
                Text(escolha.parte.nome).font(.caption2).foregroundStyle(.secondary)
                if let (texto, rank, lp) = recorde(escolha.standardID) {
                    HStack(spacing: 4) {
                        RankBadge(position: rank, compact: true)
                        Text(texto)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(estilo(rank))
                        Text(rank.nome + " · " + lp + " LP")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(estilo(rank))
                    }
                }
            }
            Spacer()
        }
    }

    private func mudar(_ id: UUID, _ alterar: (inout Escolha) -> Void) {
        guard let indice = escolhas.firstIndex(where: { $0.id == id }) else { return }
        alterar(&escolhas[indice])
    }

    private func campoNumero(_ valor: String, dica: String, mudar: @escaping (String) -> Void) -> some View {
        CampoNumerico(valor: valor, dica: dica, mudar: mudar)
            .frame(maxWidth: .infinity)
            .frame(height: 34)
    }

    private func recorde(_ standardID: String) -> (String, RankPosition, String)? {
        let minhas = todasSeries.filter { $0.exercicioID == standardID }
        guard let melhor = minhas.max(by: {
            RankEngine.oneRepMax(pesoKg: $0.pesoKg, reps: $0.reps) < RankEngine.oneRepMax(pesoKg: $1.pesoKg, reps: $1.reps)
        }), let item = resumo?.rank(for: standardID) else { return nil }
        let peso = String(format: "%.1f", melhor.pesoKg).replacingOccurrences(of: ".0", with: "")
        let um = String(format: "%.1f", RankEngine.oneRepMax(pesoKg: melhor.pesoKg, reps: melhor.reps))
            .replacingOccurrences(of: ".0", with: "")
        let lp = String(item.lp)
        return ("\(peso) × \(melhor.reps)  ·  \(um) kg", item.position, lp)
    }

    private func estilo(_ posicao: RankPosition) -> AnyShapeStyle {
        posicao.rank == .olympia ? AnyShapeStyle(posicao.rank.gradiente) : AnyShapeStyle(posicao.rank.color)
    }


    private func anteriorTexto(_ standardID: String, _ numero: Int, _ total: Int) -> String {
        let minhas = todasSeries
            .filter { $0.exercicioID == standardID }
            .sorted { $0.data < $1.data }
        let ultimas = Array(minhas.suffix(max(1, total)))
        guard numero < ultimas.count else { return "—" }
        let serie = ultimas[numero]
        let peso = String(format: "%.1f", serie.pesoKg).replacingOccurrences(of: ".0", with: "")
        return "\(peso) × \(serie.reps)"
    }

    private func carregar() {
        guard !carregado else { return }
        carregado = true
        guard let rotina else { return }
        nome = rotina.nome
        notas = rotina.notas
        let meus = todosItens.filter { $0.rotinaUID == rotina.uid }
        escolhas = meus.map { item in
            Escolha(nome: item.exercicioNome, standardID: item.standardID, parte: item.parte,
                    series: item.seriesAlvo, reps: item.repsAlvo,
                    kgPorSerie: item.kgPorSerie.isEmpty ? [] : item.kgPorSerie.components(separatedBy: ","),
                    repsPorSerie: item.repsPorSerie.isEmpty ? [] : item.repsPorSerie.components(separatedBy: ","))
        }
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
                                   ordem: indice, seriesAlvo: escolha.series, repsAlvo: escolha.reps,
                                   kgPorSerie: escolha.kgPorSerie.joined(separator: ","),
                                   repsPorSerie: escolha.repsPorSerie.joined(separator: ","))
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
    var resumo: RankSummary? = nil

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
                                if let item = resumo?.rank(for: ex.standardID) {
                                    HStack(spacing: 5) {
                                        RankBadge(position: item.position, compact: true)
                                        Text("\(Progresso.lp(progresso: item.progress)) LP")
                                            .font(.system(size: 9, weight: .bold, design: .rounded))
                                            .foregroundStyle(item.position.rank.estilo)
                                    }
                                }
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

    private func contador(_ rotulo: String, valor: Int, minimo: Int, maximo: Int, mudar: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 6) {
            Text(rotulo)
                .font(.system(size: 10))
                .foregroundStyle(Color.gymMuted)
            Button { mudar(max(minimo, valor - 1)) } label: {
                Text("−").font(.system(size: 15, weight: .bold))
                    .foregroundStyle(valor > minimo ? Color.gymAccent : Color.gymMuted)
            }
            .buttonStyle(.plain)
            Text("\(valor)").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
            Button { mudar(min(maximo, valor + 1)) } label: {
                Text("+").font(.system(size: 15, weight: .bold))
                    .foregroundStyle(valor < maximo ? Color.gymAccent : Color.gymMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color(hex: "0F1420")))
    }

struct CampoNumerico: UIViewRepresentable {
    let valor: String
    let dica: String
    let mudar: (String) -> Void

    func makeCoordinator() -> Coordenador { Coordenador(self) }

    func makeUIView(context: Context) -> UITextField {
        let campo = UITextField()
        campo.delegate = context.coordinator
        campo.textAlignment = .center
        campo.keyboardType = .decimalPad
        campo.textColor = .white
        campo.font = .systemFont(ofSize: 15)
        campo.backgroundColor = UIColor(Color(hex: "0F1420"))
        campo.layer.cornerRadius = 8
        campo.layer.borderWidth = 1
        campo.layer.borderColor = UIColor(Color(hex: "2A3345")).cgColor
        campo.attributedPlaceholder = NSAttributedString(
            string: dica,
            attributes: [.foregroundColor: UIColor(Color(hex: "93A0B5"))]
        )
        campo.text = valor
        campo.addTarget(context.coordinator, action: #selector(Coordenador.mudou(_:)), for: .editingChanged)
        return campo
    }

    func updateUIView(_ campo: UITextField, context: Context) {
        if !campo.isFirstResponder, campo.text != valor {
            campo.text = valor
        }
    }

    final class Coordenador: NSObject, UITextFieldDelegate {
        var pai: CampoNumerico
        init(_ pai: CampoNumerico) { self.pai = pai }

        @objc func mudou(_ campo: UITextField) {
            let bruto = campo.text ?? ""
            if bruto.contains(",") {
                let limpo = bruto.replacingOccurrences(of: ",", with: ".")
                campo.text = limpo
                pai.mudar(limpo)
                return
            }
            pai.mudar(bruto)
        }


    }
}
