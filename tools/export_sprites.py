"""Exporta os .aseprite de Documents/Aseprite/Drawings para assets/sprites/enemies.

Uso (na raiz do projeto):  python tools/export_sprites.py [pasta dos .aseprite]
Formato: uma linha por animação (uma camada do Aseprite), uma coluna por quadro.
Cada célula tem o tamanho do desenho (16x16 nos inimigos). Precisa de `pip install pillow`.
Não depende do programa Aseprite. A ordem das linhas é a que o código do jogo espera:
mudar a ordem exige mudar as constantes nos scripts (`ROWS`).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import aseprite_reader as ase
from PIL import Image

SOURCE = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/Documents/Aseprite/Drawings')
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sprites', 'enemies')

# arquivo -> (png, [(nome da camada, nome da animação), ...] na ordem das linhas)
SHEETS = {
    'Demon Bison': ('bison.png', [('IDLE', 'idle'), ('WALK', 'walk'), ('Pre dash', 'pre_dash')]),
    'Demon shotter': ('shooter.png', [('idle', 'idle'), ('walk', 'walk'), ('jump', 'jump'), ('fall', 'fall')]),
    'fire golem defense': ('golem.png', [('idle', 'idle'), ('walk', 'walk'), ('defender', 'defend')]),
}
SINGLES = {'Fire Ball': 'fireball.png', 'fire wand': 'wand.png', 'FLYE EYE': 'fly_eye.png'}


def frames_of(doc, layer_name):
    li = [l['name'] for l in doc['layers']].index(layer_name)
    return [i for i, f in enumerate(doc['frames']) if any(c['layer'] == li for c in f['cels'])]


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (png, rows) in SHEETS.items():
        doc = ase.read(os.path.join(SOURCE, name + '.aseprite'))
        cols = max(len(frames_of(doc, layer)) for layer, _ in rows)
        sheet = Image.new('RGBA', (doc['w'] * cols, doc['h'] * len(rows)), (0, 0, 0, 0))
        for r, (layer, anim) in enumerate(rows):
            for c, f in enumerate(frames_of(doc, layer)):
                sheet.alpha_composite(ase.render(doc, f, only=[layer]), (c * doc['w'], r * doc['h']))
            print(f'{png}: linha {r} = {anim} ({len(frames_of(doc, layer))} quadros)')
        sheet.save(os.path.join(OUT, png))
    for name, png in SINGLES.items():
        doc = ase.read(os.path.join(SOURCE, name + '.aseprite'))
        ase.render(doc, 0).save(os.path.join(OUT, png))
        print(f'{png}: {doc["w"]}x{doc["h"]}')


if __name__ == '__main__':
    main()
