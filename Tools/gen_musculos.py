#!/usr/bin/env python3
"""Acrescenta o músculo a cada exercício e cria os que faltavam.

Correr: python Tools/gen_musculos.py
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(HERE, "standards.json")

MUSCULOS = {
    # peito
    "bench-press": "lower_chest",
    "incline-bench-press": "upper_chest",
    "dumbbell-bench-press": "lower_chest",
    "push-ups": "lower_chest",
    # costas
    "deadlift": "lower_back",
    "bent-over-row": "lats",
    "lat-pulldown": "lats",
    "seated-cable-row": "upper_back",
    "pull-ups": "lats",
    "chin-ups": "biceps",
    # ombros
    "shoulder-press": "front_delt",
    "dumbbell-shoulder-press": "front_delt",
    "dumbbell-lateral-raise": "side_delt",
    # braços
    "barbell-curl": "biceps",
    "dumbbell-curl": "biceps",
    "hammer-curl": "forearm",
    "tricep-pushdown": "triceps",
    "lying-tricep-extension": "triceps",
    "dips": "triceps",
    # pernas
    "squat": "quads",
    "front-squat": "quads",
    "leg-extension": "quads",
    "sled-leg-press": "quads",
    "lying-leg-curl": "hamstrings",
    "romanian-deadlift": "hamstrings",
    "hip-thrust": "glutes",
    "machine-calf-raise": "calves",
}

PARTE = {
    "upper_chest": "Chest", "lower_chest": "Chest",
    "traps": "Back", "lats": "Back", "upper_back": "Back", "lower_back": "Back",
    "rear_delt": "Shoulders", "front_delt": "Shoulders", "side_delt": "Shoulders",
    "biceps": "Arms", "triceps": "Arms", "forearm": "Arms",
    "abs": "Core", "obliques": "Core",
    "quads": "Legs", "hamstrings": "Legs", "adductors": "Legs",
    "abductors": "Legs", "calves": "Legs", "glutes": "Legs",
}

NOVOS = [
    ("barbell-shrug", "Barbell Shrug", "traps", "deadlift", 0.95),
    ("reverse-fly", "Reverse Fly", "rear_delt", "dumbbell-lateral-raise", 0.55),
    ("cable-crunch", "Cable Crunch", "abs", "tricep-pushdown", 1.50),
    ("russian-twist", "Russian Twist", "obliques", "dumbbell-curl", 0.60),
    ("adductor-machine", "Adductor Machine", "adductors", "leg-extension", 1.15),
    ("abductor-machine", "Abductor Machine", "abductors", "leg-extension", 1.00),
]

d = json.load(open(DATA, encoding="utf-8"))

for slug, musculo in MUSCULOS.items():
    if slug in d:
        d[slug]["musculo"] = musculo
        d[slug]["parte_corpo"] = PARTE[musculo]

for slug, nome, musculo, referencia, escala in NOVOS:
    base = d[referencia]
    novo = {
        "nome": nome,
        "parte_corpo": PARTE[musculo],
        "musculo": musculo,
        "unidade": base.get("unidade", "kg"),
        "expoente_bw": base.get("expoente_bw", 0.6),
        "estimado": True,
        "baseado_em": referencia,
        "limiares_homem": {k: round(v * escala) for k, v in base["limiares_homem"].items()},
        "limiares_mulher": {k: round(v * escala) for k, v in base["limiares_mulher"].items()},
    }
    d[slug] = novo

json.dump(d, open(DATA, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("exercícios:", len([k for k in d if not k.startswith('_')]))
musculos = sorted({v.get("musculo") for k, v in d.items() if isinstance(v, dict) and v.get("musculo")})
print("músculos cobertos:", len(musculos))
print(", ".join(musculos))
