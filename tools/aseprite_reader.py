"""Leitor mínimo de .aseprite (RGBA, indexado e cinza): quadros, camadas, tags."""
import struct, zlib
from PIL import Image


def read(path):
    d = open(path, 'rb').read()
    (size, magic, nframes, w, h, depth, flags, speed) = struct.unpack_from('<IHHHHHIH', d, 0)
    assert magic == 0xA5E0, 'não é .aseprite'
    trans_index = d[28]
    pos = 128
    layers = []
    tags = []
    palette = {}
    frames = []  # cada frame: dict(duration, cels=[(layer, x, y, opacity, image)])
    for f in range(nframes):
        fsize, fmagic, old_chunks, dur = struct.unpack_from('<IHHH', d, pos)
        new_chunks = struct.unpack_from('<I', d, pos + 12)[0]
        n = new_chunks if new_chunks else old_chunks
        p = pos + 16
        cels = []
        for _ in range(n):
            csize, ctype = struct.unpack_from('<IH', d, p)
            body = d[p + 6:p + csize]
            if ctype == 0x2004:
                lflags, ltype, child = struct.unpack_from('<HHH', body, 0)
                opacity = body[12]
                nlen = struct.unpack_from('<H', body, 16)[0]
                name = body[18:18 + nlen].decode('utf-8')
                layers.append(dict(flags=lflags, type=ltype, child=child, opacity=opacity, name=name))
            elif ctype == 0x2005:
                li, x, y, op, ct = struct.unpack_from('<HhhBH', body, 0)
                if ct in (0, 2):
                    cw, ch = struct.unpack_from('<HH', body, 16)
                    raw = body[20:]
                    if ct == 2:
                        raw = zlib.decompress(raw)
                    cels.append(dict(layer=li, x=x, y=y, opacity=op, w=cw, h=ch, raw=raw))
                elif ct == 1:
                    fr, = struct.unpack_from('<H', body, 16)
                    cels.append(dict(layer=li, link=fr))
            elif ctype == 0x2018:
                nt = struct.unpack_from('<H', body, 0)[0]
                q = 10
                for _t in range(nt):
                    a, b, direction = struct.unpack_from('<HHB', body, q)
                    nl = struct.unpack_from('<H', body, q + 17)[0]
                    tags.append(dict(name=body[q + 19:q + 19 + nl].decode('utf-8'), start=a, end=b, dir=direction))
                    q += 19 + nl
            elif ctype == 0x2019:
                total, first, last = struct.unpack_from('<III', body, 0)
                q = 20
                for i in range(first, last + 1):
                    fl = struct.unpack_from('<H', body, q)[0]
                    r, g, b, a = body[q + 2:q + 6]
                    palette[i] = (r, g, b, a)
                    q += 6
                    if fl & 1:
                        nl = struct.unpack_from('<H', body, q)[0]
                        q += 2 + nl
            p += csize
        frames.append(dict(duration=dur, cels=cels))
        pos += fsize
    return dict(w=w, h=h, depth=depth, trans=trans_index, layers=layers, tags=tags,
                palette=palette, frames=frames)


def _cel_image(doc, cel):
    depth = doc['depth']
    w, h, raw = cel['w'], cel['h'], cel['raw']
    if depth == 32:
        return Image.frombytes('RGBA', (w, h), raw)
    if depth == 16:
        im = Image.new('RGBA', (w, h))
        for i in range(w * h):
            v, a = raw[i * 2], raw[i * 2 + 1]
            im.putpixel((i % w, i // w), (v, v, v, a))
        return im
    im = Image.new('RGBA', (w, h))
    for i in range(w * h):
        idx = raw[i]
        if idx == doc['trans']:
            continue
        im.putpixel((i % w, i // w), doc['palette'].get(idx, (255, 0, 255, 255)))
    return im


def layer_visible(doc, i):
    """Visível se ela e todos os grupos acima dela estão visíveis."""
    layers = doc['layers']
    if not layers[i]['flags'] & 1:
        return False
    # grupos: sobe pelo nível de filhos
    level = layers[i]['child']
    for j in range(i - 1, -1, -1):
        if layers[j]['type'] == 1 and layers[j]['child'] < level:
            if not layers[j]['flags'] & 1:
                return False
            level = layers[j]['child']
    return True


def render(doc, frame, only=None, skip=None):
    """Quadro composto. only/skip: listas de nomes de camadas."""
    out = Image.new('RGBA', (doc['w'], doc['h']), (0, 0, 0, 0))
    cels = doc['frames'][frame]['cels']
    resolved = []
    for c in cels:
        if 'link' in c:
            for lc in doc['frames'][c['link']]['cels']:
                if lc.get('layer') == c['layer'] and 'raw' in lc:
                    resolved.append(lc)
        else:
            resolved.append(c)
    for c in sorted(resolved, key=lambda c: c['layer']):
        layer = doc['layers'][c['layer']]
        name = layer['name']
        if only is not None:
            if name not in only:
                continue
        else:
            if not layer_visible(doc, c['layer']):
                continue
        if skip and name in skip:
            continue
        im = _cel_image(doc, c)
        opacity = c['opacity'] * layer['opacity'] // 255
        if opacity < 255:
            a = im.getchannel('A').point(lambda v: v * opacity // 255)
            im.putalpha(a)
        out.alpha_composite(im, (max(c['x'], 0), max(c['y'], 0))) if c['x'] >= 0 and c['y'] >= 0 else \
            out.alpha_composite(im.crop((max(-c['x'], 0), max(-c['y'], 0), im.width, im.height)),
                                (max(c['x'], 0), max(c['y'], 0)))
    return out


def describe(path):
    doc = read(path)
    print(path.split('/')[-1], f"{doc['w']}x{doc['h']}", f"prof={doc['depth']}", f"quadros={len(doc['frames'])}")
    print('  camadas:', [(l['name'], 'grupo' if l['type'] == 1 else '', 'oculta' if not l['flags'] & 1 else '') for l in doc['layers']])
    print('  tags:', [(t['name'], t['start'], t['end']) for t in doc['tags']])
    print('  duração (ms):', [f['duration'] for f in doc['frames']])
    return doc
