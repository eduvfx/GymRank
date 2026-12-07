#!/usr/bin/env python3
"""Gera os ficheiros de standards para iOS e Android, já com o músculo de cada exercício.

Correr: python Tools/gen_standards_ambos.py
"""
import json
import os
import statistics

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(HERE, "standards.json")
SWIFT = os.path.join(ROOT, "GymRank", "Engine", "StandardsData.swift")
KOTLIN = os.path.expanduser(
    "~/AndroidStudioProjects/GymRankAndroid/app/src/main/java/pt/ipleiria/gymrank/engine/StandardsData.kt"
)

ORDEM = ["Chest", "Back", "Shoulders", "Arms", "Legs", "Core", "Outros"]
PARTE_SWIFT = {"Chest": "chest", "Back": "back", "Shoulders": "shoulders",
               "Arms": "arms", "Legs": "legs", "Core": "core", "Outros": "outros"}
PARTE_KOTLIN = {"Chest": "CHEST", "Back": "BACK", "Shoulders": "SHOULDERS",
                "Arms": "ARMS", "Legs": "LEGS", "Core": "CORE", "Outros": "OUTROS"}


def fmt(v):
    t = round(float(v), 1)
    return f'{t:.1f}' if t != int(t) else f'{int(t)}.0'


def camel(chave):
    partes = chave.split("_")
    return partes[0] + "".join(p.capitalize() for p in partes[1:])


def caixa(chave):
    return chave.upper()


d = json.load(open(DATA, encoding="utf-8"))
itens = [(k, v) for k, v in d.items() if not k.startswith("_") and v.get("limiares_homem")]
itens.sort(key=lambda kv: (ORDEM.index(kv[1].get("parte_corpo", "Legs")), kv[1]["nome"]))

NIVEIS = ["beginner", "novice", "intermediate", "advanced", "elite"]

razoes = {t: [] for t in NIVEIS}
for _k, _v in itens:
    for _t in NIVEIS:
        _h = _v["limiares_homem"].get(_t) or 0
        _f = (_v.get("limiares_mulher") or {}).get(_t) or 0
        if _h > 0 and _f > 0:
            razoes[_t].append(_f / _h)

FATOR_MULHER = {t: (round(statistics.median(razoes[t]), 4) if razoes[t] else 0.571) for t in NIVEIS}
print("diferenca homem/mulher por nivel:", FATOR_MULHER)

estimados = []
for _k, _v in itens:
    _f = _v.get("limiares_mulher") or {}
    if any((_f.get(_t) or 0) <= 0 for _t in NIVEIS):
        _v["limiares_mulher"] = {t: round((_v["limiares_homem"].get(t) or 0) * FATOR_MULHER[t], 1) for t in NIVEIS}
        _v["fonte"] = (_v.get("fonte") or "estimado") + " | mulher estimada pela diferenca media"
        estimados.append(_k)
print(f"mulher estimada em {len(estimados)} exercicios")

swift = []
swift.append("//")
swift.append("//  StandardsData.swift  —  GERADO POR Tools/gen_standards_ambos.py")
swift.append("//  Não editar à mão: os valores vêm de Tools/standards.json.")
swift.append("//")
swift.append("//  Limiares em kg para o peso de referência (72 kg homens / 68 kg mulheres).")
swift.append("//  `exp` é o expoente de escala por peso corporal: limiar(BW) = limiar * (BW/BWref)^exp")
swift.append("")
swift.append("import Foundation")
swift.append("")
swift.append("struct StandardEntry: Identifiable, Hashable {")
swift.append("    let id: String")
swift.append("    let nome: String")
swift.append("    let parte: BodyPart")
swift.append("    let musculo: Muscle")
swift.append("    let fracao: Double")
swift.append("    let exp: Double")
swift.append("    let male: [Double]")
swift.append("    let female: [Double]")
swift.append("}")
swift.append("")
swift.append("enum StandardsData {")
swift.append("    static let maleReferenceWeight: Double = 72")
swift.append("    static let femaleReferenceWeight: Double = 68")
swift.append("")
swift.append("    static let all: [StandardEntry] = [")
for slug, v in itens:
    m = v["limiares_homem"]
    f = v["limiares_mulher"]
    swift.append(
        f'        StandardEntry(id: "{slug}", nome: "{v["nome"]}", parte: .{PARTE_SWIFT[v["parte_corpo"]]}, '
        f'musculo: .{camel(v["musculo"])}, fracao: {v.get("fracao_corporal") or 0}, exp: {v.get("expoente_bw") or 0.6},'
    )
    swift.append(
        f'                      male: [{m["beginner"]}, {m["novice"]}, {m["intermediate"]}, {m["advanced"]}, {m["elite"]}],'
    )
    swift.append(
        f'                      female: [{f["beginner"]}, {f["novice"]}, {f["intermediate"]}, {f["advanced"]}, {f["elite"]}]),'
    )
swift.append("    ]")
swift.append("")
swift.append("    static func porId(_ id: String) -> StandardEntry? { all.first { $0.id == id } }")
swift.append("    static func entry(id: String) -> StandardEntry? { porId(id) }")
swift.append("}")
open(SWIFT, "w", encoding="utf-8").write("\n".join(swift) + "\n")

kotlin = []
kotlin.append("package pt.ipleiria.gymrank.engine")
kotlin.append("")
kotlin.append("data class StandardEntry(")
kotlin.append("    val id: String,")
kotlin.append("    val nome: String,")
kotlin.append("    val parte: BodyPart,")
kotlin.append("    val musculo: Muscle,")
kotlin.append("    val fracao: Double,")
kotlin.append("    val exp: Double,")
kotlin.append("    val male: DoubleArray,")
kotlin.append("    val female: DoubleArray,")
kotlin.append(")")
kotlin.append("")
kotlin.append("object StandardsData {")
kotlin.append("    const val PESO_REFERENCIA_MASCULINO = 72.0")
kotlin.append("    const val PESO_REFERENCIA_FEMININO = 68.0")
kotlin.append("")
kotlin.append("    val todos: List<StandardEntry> = listOf(")
for slug, v in itens:
    m = v["limiares_homem"]
    f = v["limiares_mulher"]
    kotlin.append(
        f'        StandardEntry("{slug}", "{v["nome"]}", BodyPart.{PARTE_KOTLIN[v["parte_corpo"]]}, '
        f'Muscle.{caixa(v["musculo"])}, {float(v.get("fracao_corporal") or 0)}, {v.get("expoente_bw") or 0.6}, '
        f'doubleArrayOf({fmt(m["beginner"])}, {fmt(m["novice"])}, {fmt(m["intermediate"])}, {fmt(m["advanced"])}, {fmt(m["elite"])}), '
        f'doubleArrayOf({fmt(f["beginner"])}, {fmt(f["novice"])}, {fmt(f["intermediate"])}, {fmt(f["advanced"])}, {fmt(f["elite"])})),'
    )
kotlin.append("    )")
kotlin.append("")
kotlin.append("    fun porId(id: String): StandardEntry? = todos.firstOrNull { it.id == id }")
kotlin.append("}")
open(KOTLIN, "w", encoding="utf-8").write("\n".join(kotlin) + "\n")

print("swift:", len(itens), "entradas")
print("kotlin:", len(itens), "entradas")
