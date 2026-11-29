import os
import re
import json
import shutil
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEM = os.path.join(RAIZ, "Icones")
ASSETS = os.path.join(RAIZ, "GymRank", "Assets.xcassets")

MAPA = {
    "peito": "chest",
    "costas": "back",
    "ombros": "shoulders",
    "bracos": "arms",
    "pernas": "legs",
    "gemeos": "calves",
    "abdominais": "core",
}

LADO = 288
MARGEM = 24
LANCZOS = getattr(Image, "Resampling", Image).LANCZOS


def limpar_svg(texto):
    texto = re.sub(r'fill="(?!none)[^"]*"', 'fill="#FFFFFF"', texto)
    texto = re.sub(r'stroke="(?!none)[^"]*"', 'stroke="#FFFFFF"', texto)
    if "fill=" not in texto:
        texto = texto.replace("<svg", '<svg fill="#FFFFFF"', 1)
    return texto


def rasterizar_svg(caminho_svg, destino_png):
    from subprocess import run
    chrome = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
    if not os.path.exists(chrome):
        raise SystemExit("Chrome nao encontrado para rasterizar o SVG")
    perfil = os.path.join(os.path.dirname(destino_png), "perfil_chrome")
    run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars",
         "--default-background-color=00000000", "--force-device-scale-factor=1",
         "--window-size=512,512", f"--user-data-dir={perfil}",
         f"--screenshot={destino_png}", "file:///" + caminho_svg.replace("\\", "/")],
        check=False, timeout=90)


def normalizar(imagem):
    imagem = imagem.convert("RGBA")
    alfa = imagem.split()[-1]
    if alfa.getextrema()[0] == 255:
        mascara = Image.new("RGBA", imagem.size, (255, 255, 255, 0))
        dados = []
        for r, g, b, _ in imagem.getdata():
            lum = (r + g + b) / 3
            dados.append((255, 255, 255, 255 if lum < 200 else 0))
        mascara.putdata(dados)
        imagem = mascara
    bbox = imagem.split()[-1].getbbox()
    if bbox:
        imagem = imagem.crop(bbox)
    maior = max(imagem.size)
    alvo = LADO - 2 * MARGEM
    escala = alvo / maior
    imagem = imagem.resize((max(1, int(imagem.width * escala)), max(1, int(imagem.height * escala))), LANCZOS)
    tela = Image.new("RGBA", (LADO, LADO), (255, 255, 255, 0))
    tela.paste(imagem, ((LADO - imagem.width) // 2, (LADO - imagem.height) // 2), imagem)
    return tela


def gravar_imageset(chave, tela):
    pasta = os.path.join(ASSETS, f"parte-{chave}.imageset")
    os.makedirs(pasta, exist_ok=True)
    for fator, nome in ((1, f"parte-{chave}.png"), (2, f"parte-{chave}@2x.png"), (3, f"parte-{chave}@3x.png")):
        tamanho = LADO // 3 * fator
        tela.resize((tamanho, tamanho), LANCZOS).save(os.path.join(pasta, nome), optimize=True)
    conteudo = {
        "images": [
            {"filename": f"parte-{chave}.png", "idiom": "universal", "scale": "1x"},
            {"filename": f"parte-{chave}@2x.png", "idiom": "universal", "scale": "2x"},
            {"filename": f"parte-{chave}@3x.png", "idiom": "universal", "scale": "3x"},
        ],
        "info": {"author": "xcode", "version": 1},
        "properties": {"template-rendering-intent": "template"},
    }
    with open(os.path.join(pasta, "Contents.json"), "w", encoding="utf-8") as fh:
        json.dump(conteudo, fh, indent=2)


def main():
    if not os.path.isdir(ORIGEM):
        raise SystemExit(f"cria a pasta {ORIGEM} e poe la os ficheiros")
    ficheiros = [f for f in os.listdir(ORIGEM) if f.lower().endswith((".svg", ".png"))]
    if not ficheiros:
        raise SystemExit("a pasta Icones esta vazia: poe la os 7 ficheiros (peito, costas, ombros, bracos, pernas, gemeos, abdominais)")
    feitos = []
    for ficheiro in sorted(ficheiros):
        base = os.path.splitext(ficheiro)[0].lower()
        base = re.sub(r"[^a-z]", "", base)
        chave = None
        for nome, valor in MAPA.items():
            if base.startswith(nome):
                chave = valor
                break
        if chave is None:
            print(f"aviso: {ficheiro} nao corresponde a nenhuma parte, ignorado")
            continue
        caminho = os.path.join(ORIGEM, ficheiro)
        if ficheiro.lower().endswith(".svg"):
            temporario = os.path.join(ORIGEM, f"_tmp_{base}.svg")
            with open(caminho, encoding="utf-8", errors="ignore") as fh:
                limpo = limpar_svg(fh.read())
            with open(temporario, "w", encoding="utf-8") as fh:
                fh.write(limpo)
            png = os.path.join(ORIGEM, f"_tmp_{base}.png")
            rasterizar_svg(temporario, png)
            tela = normalizar(Image.open(png))
            os.remove(temporario)
            os.remove(png)
        else:
            tela = normalizar(Image.open(caminho))
        gravar_imageset(chave, tela)
        feitos.append((ficheiro, chave))
        print(f"{ficheiro} -> parte-{chave}")
    if feitos:
        print(f"\n{len(feitos)} icones importados. Falta: " +
              ", ".join(c for c in MAPA.values() if c not in [f[1] for f in feitos]))
    else:
        print("nada importado")


if __name__ == "__main__":
    main()
