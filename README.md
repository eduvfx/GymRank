# GymRank — registo de treinos com ranks

App iOS nativa em Swift/SwiftUI para treinar no ginásio com um sistema de ranks. Projecto individual de
**Desenvolvimento para Dispositivos Móveis** (MEI, ESTG/IPLeiria, 2026/2027).

## Creditos

Ilustracoes dos exercicios: Everkinetic (CC BY-SA 4.0), https://github.com/everkinetic/data.
Fotografia do Hip Thrust: free-exercise-db (Unlicense), https://github.com/yuhonas/free-exercise-db.


Icones das partes do corpo: pack «Muscles», de Siwat V, via Flaticon
(https://www.flaticon.com/packs/muscles-14228732). Licenca gratuita com atribuicao;
as cores originais foram alteradas para a paleta da aplicacao.

## O que faz

- **Perfil** com nome, idade, peso, altura, sexo e descanso padrão. Idade e peso são obrigatórios: os
  limites de rank são relativos ao peso corporal e ajustados à faixa de idade.
- **Rotinas**: conjuntos ordenados de exercícios com séries e repetições-alvo. Criar, editar, remover.
- **Treino em tempo real**: a rotina cria uma sessão com uma linha por série, já no modelo persistente.
  Peso e repetições por série, 1RM ao vivo, 1RM do bloco, cronómetro e progresso.
- **Descanso configurável** (30–180 s): contagem com anel, +15 s e saltar, arranca ao concluir a série.
- **Exercícios a meio do treino**: o catálogo pode acrescentar séries no fim da sessão.
- **Por fotografia**: o classificador do sistema (Vision) sugere até três exercícios a partir da foto da
  máquina; o utilizador confirma.
- **Submeter** converte as séries concluídas em registos e recalcula os três ranks.
- **Ranks**: por exercício, por parte do corpo e geral, com percentil estimado.

## A escada (22 níveis)

| Ranks | Divisões | Notas |
|---|---|---|
| Bronze, Prata, Ouro, Platina, Diamante, Campeão, Titã | 1, 2 e 3 | 7 × 3 = 21 níveis |
| Olympia | nível único | pontos sem tecto: 1000 na entrada, +1000 por cada duplicação do 1RM |

Os cinco limiares publicados (Beginner…Elite = 5/20/50/80/95%) são as âncoras; dois pontos médios dão os
oito ranks e cada um dos primeiros sete divide-se em três partes iguais.

## Correr

Requisitos: Xcode 16+, iOS 17+ (SwiftData).

```bash
open GymRank.xcodeproj
```

Sem Mac, o CI em `.github/workflows/ios-simulator.yml` compila, arranca a app num simulador de iPhone,
corre os testes unitários e de interface e publica capturas e o `.app` empacotado.

## Estrutura

```
GymRank/
  GymRankApp.swift          ponto de entrada + contentor SwiftData (7 modelos)
  Engine/
    RankEngine.swift        escada, pontos, Epley, idade, percentil
    RankComputation.swift   agregação exercício -> parte -> corpo
    SessionEngine.swift     volume, progresso, tempos e o temporizador de descanso
    MachineDetector.swift   Vision, etiquetas e exercícios do catálogo
    StandardsData.swift     limiares gerados a partir de Tools/standards.json
  Models/Models.swift       UserProfile, Exercise, WorkoutSet, Routine, RoutineItem,
                            TrainingSession, SerieSessao
  Views/                    onboarding, painel, parte, exercício, registo, histórico,
                            progresso, ranks, perfil, rotinas, treino em tempo real, foto
GymRankTests/               motor, sessão e detecção (18 testes)
GymRankUITests/             fluxos no simulador (5 testes)
Tools/                      geradores, verificador e dados
```

## Testar

```bash
python Tools/verify_project.py
xcodebuild test -project GymRank.xcodeproj -scheme GymRank -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Dados

- **Limiares de força**: Strength Level (edição 2026), 287 exercícios, 195 513 376 levantamentos de
  27 893 268 utilizadores. Valores em `Tools/standards.json`.
- **Catálogo**: os 23 exercícios com limiares publicados, incluídos na app, sem API externa.
- **1RM**: Epley (1985). **Fotografia**: Vision, no dispositivo.

### Limites desta versão

- As tabelas femininas de 11 dos 23 exercícios são estimadas (masculino x 0,556) e estão marcadas em
  `standards.json`. Contra o calculador de referência (homem, supino, 72 kg) o desvio médio é 10,5 kg.
- A fotografia depende do classificador genérico do sistema: a sugestão é sempre confirmada e as
  máquinas de cardio não têm rank.
- A câmara só existe em dispositivo real; no simulador usa-se a fototeca.

Autor: Eduardo Gomes (2026165029).
