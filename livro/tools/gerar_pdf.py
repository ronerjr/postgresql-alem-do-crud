#!/usr/bin/env python3
"""Gera o PDF do livro a partir dos arquivos Markdown de livro/.

Uso (na raiz do repositório):
    python3 livro/tools/gerar_pdf.py

Requisitos: Python 3 com o pacote `markdown`, e o Google Chrome/Chromium
(usado em modo headless para imprimir o HTML em PDF).
"""
import html
import re
import shutil
import subprocess
import sys
from pathlib import Path

import markdown

RAIZ = Path(__file__).resolve().parents[2]
LIVRO = RAIZ / "livro"
SAIDA_PDF = RAIZ / "docs" / "PostgreSQL_Alem_do_CRUD_Livro.pdf"
SAIDA_HTML = Path("/tmp") / "alem-do-crud-livro.html"

PARTES = sorted(LIVRO.glob("parte-*/*.md"))

CSS = """
@page { size: A4; margin: 2.2cm 2cm; }
body { font-family: "DejaVu Serif", "Liberation Serif", Georgia, serif; font-size: 11pt;
       line-height: 1.5; color: #111; }
h1 { font-family: "DejaVu Sans", Arial, sans-serif; font-size: 22pt; margin-top: 0; }
h2 { font-family: "DejaVu Sans", Arial, sans-serif; font-size: 14pt; margin-top: 1.4em;
     border-bottom: 1px solid #ccc; padding-bottom: 0.2em; }
h3 { font-family: "DejaVu Sans", Arial, sans-serif; font-size: 12pt; }
.capa { text-align: center; padding-top: 6cm; page-break-after: always; }
.capa h1 { font-size: 30pt; }
.capa p { font-size: 13pt; color: #333; }
.parte { page-break-before: always; }
.capitulo { page-break-before: always; }
pre, code { font-family: "DejaVu Sans Mono", "Liberation Mono", monospace; font-size: 8.5pt; }
pre { background: #f4f4f4; padding: 0.6em; border-radius: 3px; white-space: pre-wrap;
      word-wrap: break-word; }
table { border-collapse: collapse; width: 100%; font-size: 9.5pt; margin: 0.8em 0; }
th, td { border: 1px solid #bbb; padding: 4px 6px; vertical-align: top; }
th { background: #eee; }
blockquote { border-left: 3px solid #888; margin: 0.8em 0; padding: 0.2em 1em; color: #333;
             font-style: italic; }
"""


def ajustar_links(texto: str) -> str:
    """Links para arquivos relativos viram só o texto: no PDF não há navegação entre arquivos."""
    return re.sub(r"\[([^\]]+)\]\((?!https?://|#)[^)]+\)", r"\1", texto)


def converter(arquivo: Path) -> str:
    texto = ajustar_links(arquivo.read_text(encoding="utf-8"))
    # Remove comentários HTML usados como notas de revisão.
    texto = re.sub(r"<!--.*?-->", "", texto, flags=re.S)
    return markdown.markdown(texto, extensions=["tables", "fenced_code", "sane_lists"])


def capa() -> str:
    return (
        '<section class="capa">'
        "<h1>PostgreSQL Além do CRUD</h1>"
        "<p>Como o PostgreSQL funciona por dentro e como usar isso para tomar decisões</p>"
        "<p>Roner Damaso Junior</p>"
        "<p>Versão de referência: PostgreSQL 18</p>"
        "</section>"
    )


def montar() -> str:
    partes = [capa()]
    readme = LIVRO / "README.md"
    partes.append('<section class="sumario">' + converter(readme) + "</section>")

    parte_atual = None
    for arquivo in PARTES:
        nome_parte = arquivo.parent.name
        if nome_parte != parte_atual:
            parte_atual = nome_parte
            partes.append(f'<div class="parte"><p><em>{html.escape(nome_parte)}</em></p></div>')
        partes.append('<section class="capitulo">' + converter(arquivo) + "</section>")

    corpo = "\n".join(partes)
    return (
        "<!doctype html><html lang='pt-BR'><head><meta charset='utf-8'>"
        f"<title>PostgreSQL Além do CRUD</title><style>{CSS}</style></head>"
        f"<body>{corpo}</body></html>"
    )


def localizar_chrome() -> str:
    for nome in ("google-chrome", "chromium", "chromium-browser", "google-chrome-stable"):
        caminho = shutil.which(nome)
        if caminho:
            return caminho
    sys.exit("Chrome/Chromium não encontrado no PATH.")


def main() -> None:
    SAIDA_HTML.write_text(montar(), encoding="utf-8")
    SAIDA_PDF.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        localizar_chrome(),
        "--headless",
        "--disable-gpu",
        "--no-sandbox",
        "--no-pdf-header-footer",
        f"--print-to-pdf={SAIDA_PDF}",
        SAIDA_HTML.as_uri(),
    ]
    subprocess.run(cmd, check=True, timeout=240)
    print(f"PDF gerado: {SAIDA_PDF}")


if __name__ == "__main__":
    main()
