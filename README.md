# GymRank

Aplicação iOS nativa (Swift + SwiftUI + SwiftData) para registar treinos de ginásio e acompanhar a
evolução através de um sistema de ranks por exercício, por músculo e geral.

Projecto individual de **Desenvolvimento para Dispositivos Móveis** — MEI, ESTG/IPLeiria, 2026/2027.

- Autor: Eduardo Gomes — 2026165029
- iOS 17 ou superior, Xcode 16
- Versão Android equivalente: https://github.com/eduvfx/GymRank-Android

---

## 1. O que é

O GymRank responde a uma pergunta simples: quão forte sou eu neste exercício? Em vez de mostrar só
quilogramas, coloca cada marca numa escada de **22 níveis** — de Bronze 3 a Olympia — construída a
partir das tabelas de força do Strength Level, ajustadas ao peso corporal, ao sexo e à idade.

O catálogo tem **263 exercícios**, todos com limiares publicados, para que nenhum fique sem rank.
A app funciona sem rede: catálogo e tabelas vão dentro do binário.

---

## 2. Funcionalidades

**Perfil** — nome, idade, peso, altura, sexo e descanso (30–180 s). Idade e peso são obrigatórios
porque os limiares dependem do peso corporal e da idade. Interface em português e inglês.

**Workouts** — criar, editar, duplicar, reordenar e apagar. Cada exercício tem séries, repetições-alvo
e kg por série. O seletor mostra pesquisa, filtro por músculo, miniatura e o rank actual.

**Treino em tempo real** — uma linha por série com kg, repetições e o registo anterior *daquele*
workout. Marcar e desmarcar séries; a linha fica verde quando está feita. Cronómetro que sobrevive a
minimizar a janela, descanso com aviso de fim, barra compacta da sessão acessível em qualquer
separador, e possibilidade de acrescentar ou remover exercícios nesta sessão.

**Resumo do treino** — rank e LP por exercício com o ganho da sessão, LP total e ganho do rank geral,
com barras animadas.

**Ranks** — por exercício, por músculo (20) e por parte do corpo (6), com bodygraph, percentil
estimado e galeria de recordes.

**Calculadora** — calcula o rank sem guardar, ou guarda no histórico (que só mostra os cálculos
feitos nessa página).

**Progresso** — gráfico do rank geral por período, calendário de treinos e evolução por exercício.

---

## 3. Arquitetura

```
GymRank/
├── Engine/
│   ├── RankEngine.swift        escada, limiares, LP, percentis, Epley
│   ├── RankComputation.swift   agregação exercício - músculo - parte - geral
│   ├── SessionEngine.swift     sessão, progresso e temporizador de descanso
│   ├── StandardsData.swift     catálogo gerado (263 entradas, offline)
│   └── MachineDetector.swift   Vision, sugestão por fotografia
├── Models/Models.swift         UserProfile, Exercise, WorkoutSet, Routine,
│                               RoutineItem, TrainingSession, SerieSessao
├── Views/                      onboarding, workouts, treino, ranks, calculadora,
│                               exercícios, progresso, perfil
└── Assets.xcassets             ícones, bodygraph e 263 ilustrações
```

**Motor de ranks**

- 1RM estimado por Epley: `peso × (1 + reps / 30)`.
- Cinco âncoras por exercício (beginner a elite), para homem e mulher, ajustadas ao peso corporal.
- Escada: 7 ranks × 3 divisões + Olympia (divisão única, sem tecto).
- LP: 0–99 dentro de cada divisão; no Olympia cresce sem limite.
- Rank geral: média dos músculos com registo, calibrada para alinhar com a distribuição real.

**Persistência** — SwiftData. Cada série guarda a pontuação do momento do registo, para o histórico
não mudar quando o perfil muda.

**Qualidade** — 25 testes unitários e 1 teste de interface; `Tools/verify_project.py` valida catálogo,
assets e limiares; CI em GitHub Actions (macOS 15) compila, testa e publica o `.app`.

---

## 4. Instalação

Requisitos: macOS com Xcode 16.

```bash
git clone https://github.com/eduvfx/GymRank.git
cd GymRank
open GymRank.xcodeproj
```

Escolher um simulador (iPhone 15 ou superior) e correr com ⌘R. Não são necessárias chaves, contas nem
ligação à rede.

```bash
xcodebuild -project GymRank.xcodeproj -scheme GymRank \
  -destination 'platform=iOS Simulator,name=iPhone 15' build

xcodebuild -project GymRank.xcodeproj -scheme GymRank \
  -destination 'platform=iOS Simulator,name=iPhone 15' test
```

Verificação do catálogo:

```bash
python Tools/verify_project.py
```

---

## 5. Dados

- **Strength Level** — tabelas de força por exercício, sexo e peso corporal.
- **OpenPowerlifting** — distribuição real de marcas de supino, âncora do topo da escala.
- **Liftoff** — comparação entre variantes de um mesmo exercício, para os exercícios sem tabela
  própria (cable wrist curl, hack squat calf raise, low cable crossover, neutral grip lat pulldown,
  single leg extension e curls, incline iso-lateral press).

Os exercícios derivados de outro estão marcados no campo `fonte` de `Tools/standards.json`, com a
relação aplicada (por exemplo: `hack squat calf raise = sled press calf raise × 1,10`).

---

## 6. Créditos

- Ilustrações dos exercícios: RepDB (repdb.dev) e imagens públicas do Strength Level.
- Ícones de músculos e partes do corpo: pack *Muscles*, de Siwat V, via Flaticon, com cores alteradas
  para a paleta da aplicação.
- Paleta: `#0B0E14` de fundo, `#161B26` de cartão, `#4C8DFF` de destaque.

---

## 7. Framework cross-platform

O projecto é **nativo em Swift/SwiftUI**, sem Flutter, React Native ou .NET MAUI, pelo que o relatório
de framework cross-platform não se aplica. A unidade curricular exigia uma plataforma diferente da do
trabalho de grupo (Android/Kotlin), e essa exigência é cumprida com uma implementação nativa. Existe
ainda uma versão Android paralela, em repositório separado, com o mesmo motor e o mesmo catálogo.
