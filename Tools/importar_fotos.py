import json
import os
import re
import urllib.request

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(RAIZ, "GymRank", "Assets.xcassets")
BASE = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/"
CACHE = os.path.join(os.environ.get("LOCALAPPDATA", ""), "hermes", "cache", "scratch", "fotos_exercicios")

MAPA = {
    "Barbell Curl": "Barbell_Curl",
    "Bench Press": "Barbell_Bench_Press_-_Medium_Grip",
    "Bent Over Row": "Bent_Over_Barbell_Row",
    "Deadlift": "Barbell_Deadlift",
    "Dumbbell Bench Press": "Dumbbell_Bench_Press",
    "Dumbbell Curl": "Dumbbell_Bicep_Curl",
    "Dumbbell Lateral Raise": "Side_Lateral_Raise",
    "Dumbbell Shoulder Press": "Dumbbell_Shoulder_Press",
    "Front Squat": "Front_Barbell_Squat",
    "Hammer Curl": "Hammer_Curls",
    "Hip Thrust": "Barbell_Hip_Thrust",
    "Incline Bench Press": "Barbell_Incline_Bench_Press_-_Medium_Grip",
    "Lat Pulldown": "Wide-Grip_Lat_Pulldown",
    "Leg Extension": "Leg_Extensions",
    "Lying Leg Curl": "Lying_Leg_Curls",
    "Lying Tricep Extension": "Lying_Dumbbell_Tricep_Extension",
    "Machine Calf Raise": "Standing_Calf_Raises",
    "Romanian Deadlift": "Romanian_Deadlift",
    "Seated Cable Row": "Seated_Cable_Rows",
    "Shoulder Press": "Barbell_Shoulder_Press",
    "Sled Leg Press": "Leg_Press",
    "Squat": "Barbell_Squat",
    "Tricep Pushdown": "Triceps_Pushdown",
}


def pares_do_swift():
    texto = open(os.path.join(RAIZ, "GymRank", "Engine", "StandardsData.swift"), encoding="utf-8").read()
    return re.findall(r'id: "([^"]+)",\s*nome: "([^"]+)"', texto)


def descarregar(url, destino):
    if os.path.exists(destino) and os.path.getsize(destino) > 5000:
        return destino
    pedido = urllib.request.Request(url, headers={"User-Agent": "GymRank/1.0"})
    with urllib.request.urlopen(pedido, timeout=45) as resposta, open(destino, "wb") as ficheiro:
        ficheiro.write(resposta.read())
    return destino


def imageset(nome, ficheiro_jpg, destino_dir):
    pasta = os.path.join(ASSETS, nome + ".imageset")
    os.makedirs(pasta, exist_ok=True)
    with open(os.path.join(pasta, os.path.basename(ficheiro_jpg)), "wb") as saida:
        saida.write(open(ficheiro_jpg, "rb").read())
    conteudo = {
        "images": [{"filename": os.path.basename(ficheiro_jpg), "idiom": "universal", "scale": "1x"}],
        "info": {"author": "xcode", "version": 1},
    }
    with open(os.path.join(pasta, "Contents.json"), "w", encoding="utf-8") as fh:
        json.dump(conteudo, fh, indent=2)


def main():
    os.makedirs(CACHE, exist_ok=True)
    feitos, falhas = 0, []
    for identificador, nome in pares_do_swift():
        pasta_db = MAPA.get(nome)
        if not pasta_db:
            falhas.append((nome, "sem correspondencia"))
            continue
        for indice, etiqueta in ((0, "inicio"), (1, "fim")):
            url = f"{BASE}{pasta_db}/{indice}.jpg"
            local = os.path.join(CACHE, f"{identificador}-{etiqueta}.jpg")
            try:
                descarregar(url, local)
                imageset(f"exercicio-{identificador}-{etiqueta}", local, ASSETS)
                feitos += 1
            except Exception as erro:
                falhas.append((f"{nome} {etiqueta}", str(erro)))
    print(f"fotos importadas: {feitos}")
    if falhas:
        print("falhas:")
        for nome, motivo in falhas:
            print("  ", nome, motivo)


if __name__ == "__main__":
    main()
