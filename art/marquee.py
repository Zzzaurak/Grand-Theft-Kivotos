"""Window displays and bilingual shop signs. Draw every mark in the local storefront
plane so silhouettes, glyph spacing, painted emblems and letters survive a fly-past.
"""

from math import pi, cos, sin, tau
from random import Random

import geometry as g
from atelier import Face, INK, IVORY, LAMP, TURQUOISE, PALE, BRASS, SHADE, SILVER

PINK = '+ff799e'
SODA = '25aaa7'
STRAWBERRY = 'ed647b'
LEMON = 'ffcc54'
WOOD = 'b4724c'
WARM = '+fff3c6'
MINT = '75c8af'
INDIGO = '3c4267'
MOSS = '26775c'
BOTTLES = (WARM, SODA, STRAWBERRY, LEMON, MINT, PALE)

# Roman text, vertical blade, shop fittings, sign enamel.
BRANDS = {
    'sunny': (
        ('PLAY!', 'ゲーム', 'cabinet', '296be0'),
        ('SODA CLUB', 'ソーダ', 'drinks', '1189bd'),
        ('MIKAN', 'ミカン', 'fruit', 'eb8546'),
        ('ANGEL 24', 'マート', 'drinks', '169ba4'),
        ('PEACH', 'パフェ', 'sweets', 'df556f'),
        ('MINT', 'ミント', 'flower', '1c9282'),
        ('CAFE 88', 'カフェ', 'coffee', 'a6554b'),
        ('PIXEL', 'ゲーム', 'cabinet', '7656c1'),
        ('PAGE', 'ブック', 'books', '287794'),
        ('POOL', 'アイス', 'sweets', 'd95886'),
        ('BREAD', 'パン', 'bread', 'bb6846'),
        ('NOTE', 'ノート', 'books', '426caa'),
    ),
    'millennium': (
        ('MEISTER', 'ギア', 'cycle', '1382db'),
        ('VERITAS', 'データ', 'cabinet', '268c9b'),
        ('ARCADE', 'ゲーム', 'cabinet', '6367c9'),
        ('ELECTRO', 'ビット', 'books', '3969db'),
        ('LOGIC', 'コード', 'books', '546ebc'),
        ('DATA LAB', 'データ', 'drinks', '3168be'),
        ('SPEED', 'ギア', 'cycle', '1281be'),
        ('CAFE 01', 'コーヒー', 'coffee', '327987'),
        ('SCHOOL', 'ノート', 'books', '268c9b'),
        ('VECTOR', 'ビット', 'cabinet', '3969db'),
    ),
    'abydos': (
        ('COAST', 'マリン', 'cycle', '158fa9'),
        ('PATIO', 'カフェ', 'coffee', 'd95b52'),
        ('SHARK', 'アイス', 'sweets', 'e4677e'),
        ('DUNES', 'マート', 'drinks', 'cd7842'),
        ('SALT', 'パン', 'bread', 'a6554b'),
        ('OASIS', 'ミント', 'flower', '178b86'),
        ('LAGOON', 'ソーダ', 'drinks', '1382db'),
        ('SUNSET', 'ミカン', 'fruit', 'e3892d'),
    ),
    'gehenna': (
        ('HOT SOUP', 'ラーメン', 'ramen', 'b44038'),
        ('RED BEAN', 'パン', 'bread', 'a04931'),
        ('STEAM', 'サウナ', 'coffee', '91294b'),
        ('BLAZE', 'ギア', 'cycle', 'b44038'),
        ('GOURMET', 'カフェ', 'ramen', '9d263c'),
        ('PORT 68', 'マート', 'drinks', '9d263c'),
        ('SPICE', 'ミカン', 'fruit', 'a04931'),
        ('CLUTCH', 'ギア', 'cycle', '9d263c'),
    ),
    'trinity': (
        ('TEA PARTY', 'ティー', 'coffee', '44838c'),
        ('BLOOM', 'フラワー', 'flower', 'c86a90'),
        ('MACARON', 'パフェ', 'sweets', '9f665d'),
        ('GARDEN', 'ハーブ', 'flower', '3a7c76'),
        ('SWEETS', 'ケーキ', 'sweets', 'bc6388'),
        ('PARFAIT', 'パフェ', 'coffee', '6a75b5'),
        ('LIBRARY', 'ブック', 'books', '6a75b5'),
        ('LE PAIN', 'パン', 'bread', '9f665d'),
    ),
    'eridu': (
        ('GATE 00', 'ゲート', 'service', '526584'),
        ('IRIS', 'データ', 'books', '495e78'),
        ('ACCESS', 'リンク', 'service', '497769'),
        ('REBOOT', 'コード', 'cabinet', '455584'),
        ('VOLT', 'ビット', 'service', '405d6b'),
        ('VAULT', 'メモリ', 'books', '526584'),
        ('RELAY', 'リンク', 'service', '497769'),
        ('UNIT 03', 'ラボ', 'cabinet', '455584'),
    ),
}

# Simple, custom monoline kana. Coordinates run from top left to bottom right.
KANA = {
    'ア': ('119173', '534728'),
    'ィ': ('836529', '5559'),
    'イ': ('815319', '5359'),
    'ウ': ('5052', '1215', '128283665839'),
    'ェ': ('2373', '5358', '1888'),
    'カ': ('12827859', '41462719'),
    'キ': ('1282', '1585', '4069'),
    'ク': ('3115', '328284573829'),
    'ケ': ('3115', '2292', '625739'),
    'コ': ('11818818',),
    'サ': ('1393', '3136', '71754729'),
    'ス': ('1282644718', '5589'),
    'ソ': ('1234', '82764629'),
    'タ': ('3115', '328284573829', '345566'),
    'ッ': ('2436', '4556', '82865739'),
    'テ': ('2181', '1494', '544728'),
    'ト': ('2129', '2386'),
    'ナ': ('1494', '515739'),
    'ノ': ('82755428',),
    'ハ': ('3318', '6398'),
    'ヒ': ('212778', '2482'),
    'フ': ('118184673829',),
    'ホ': ('1393', '515939', '2517', '7697'),
    'マ': ('119155', '3478'),
    'ミ': ('2172', '2475', '1779'),
    'ム': ('511898', '6499'),
    'メ': ('8175644619', '2388'),
    'モ': ('2181', '1494', '414778'),
    'ラ': ('2181', '1383864929'),
    'リ': ('2126', '71755439'),
    'ワ': ('1115', '118184673829'),
    'ン': ('1243', '18487793'),
    'ー': ('5159',),
}
VOICED = {'ゲ': 'ケ', 'ギ': 'キ', 'ダ': 'タ', 'デ': 'テ', 'ド': 'ト', 'ビ': 'ヒ', 'ブ': 'フ', 'ボ': 'ホ'}


def kana(face, label, x, y, offset, size, tint, vertical=True):
    for i, char in enumerate(label):
        t = (len(label) * 0.5 - i - 0.5) * size * 1.24
        u, v = (x, y + t) if vertical else (x - t, y)
        if not vertical and char == 'ー':
            face.stroke(u - 0.42 * size, y, u + 0.42 * size, y, offset, 0.109 * size, tint)
            continue
        base = VOICED.get(char, 'ハ' if char == 'パ' else char)
        scale = size * (0.078 if char in VOICED or char == 'パ' else 0.097)
        for stroke in KANA[base]:
            vertices = [
                (u + (int(stroke[k]) - 5) * scale, v + (5 - int(stroke[k + 1])) * scale)
                for k in range(0, len(stroke), 2)
            ]
            for a, b in zip(vertices, vertices[1:]):
                face.stroke(*a, *b, offset, scale * 1.29, tint)
        if char in VOICED:
            for pos in (0.26, 0.46):
                face.stroke(
                    u + size * pos,
                    v + 0.47 * size,
                    u + size * (pos + 0.095),
                    v + 0.32 * size,
                    offset,
                    scale,
                    tint,
                )
        elif char == 'パ':
            face.disc(u + 0.38 * size, v + 0.36 * size, offset, 0.11 * size, tint, 9)


def logo(face, u, v, out, size, trade, tint):
    """Enamel icon painted on a light box or fascia."""

    def rect(x, y, w, h):
        face.ink(u + x * size, v + y * size, out, w * size, h * size, tint)

    def line(x1, y1, x2, y2, t=0.085):
        face.stroke(u + x1 * size, v + y1 * size, u + x2 * size, v + y2 * size, out, t * size, tint)

    def circle(x, y, r):
        face.disc(u + x * size, v + y * size, out, r * size, tint)

    if trade == 'sweets':
        circle(-0.16, 0.08, 0.21)
        circle(0.15, 0.08, 0.21)
        circle(0, 0.26, 0.21)
        line(-0.21, -0.15, 0, -0.48)
        line(0.21, -0.15, 0, -0.48)
        line(-0.18, -0.17, 0.18, -0.17)
    elif trade == 'drinks':
        line(-0.21, 0.18, -0.15, -0.36)
        line(0.21, 0.18, 0.15, -0.36)
        line(-0.18, -0.37, 0.18, -0.37)
        rect(0, 0.18, 0.63, 0.10)
        line(0.08, 0.22, 0.18, 0.48)
        line(0.15, 0.48, 0.32, 0.48)
        circle(-0.04, -0.08, 0.10)
    elif trade == 'cabinet':
        rect(0, 0.05, 0.75, 0.37)
        rect(-0.28, -0.17, 0.25, 0.23)
        rect(0.28, -0.17, 0.25, 0.23)
        rect(-0.33, 0.04, 0.37, 0.11)
        rect(0.28, 0.27, 0.08, 0.22)
        rect(-0.28, 0.27, 0.08, 0.22)
        circle(-0.41, 0.40, 0.07)
        circle(0.41, 0.40, 0.07)
    elif trade == 'flower':
        for k in range(5):
            circle(0.205 * cos(k * tau / 5), 0.15 + 0.205 * sin(k * tau / 5), 0.128)
        line(0, 0.03, 0, -0.45)
        line(0, -0.36, 0.28, -0.18, 0.15)
    elif trade == 'fruit':
        circle(0, -0.07, 0.32)
        line(0, 0.24, 0.25, 0.4, 0.17)
        line(-0.12, 0.25, -0.16, 0.42)
    elif trade in ('service', 'cycle'):
        for k in range(6):
            line(
                0.3 * cos(k * pi / 3),
                0.3 * sin(k * pi / 3),
                0.42 * cos(k * pi / 3),
                0.42 * sin(k * pi / 3),
                0.16,
            )
        for k in range(12):
            line(
                0.29 * cos(k * pi / 6),
                0.29 * sin(k * pi / 6),
                0.29 * cos((k + 1) * pi / 6),
                0.29 * sin((k + 1) * pi / 6),
                0.15,
            )
    elif trade == 'books':
        for side in (-1, 1):
            line(0, 0.17, 0.36 * side, 0.34, 0.11)
            line(0, -0.33, 0.36 * side, -0.16, 0.11)
            line(0.36 * side, 0.34, 0.36 * side, -0.17, 0.10)
        rect(0, -0.06, 0.1, 0.59)
    else:
        rect(0, -0.06, 0.48, 0.30)
        rect(0, -0.32, 0.72, 0.063)
        for x in (-0.1, 0.1):
            line(x, 0.17, x + 0.047, 0.38, 0.064)
        if trade == 'ramen':
            line(-0.15, 0.05, -0.32, 0.41, 0.056)
        elif trade == 'bread':
            circle(0, 0.035, 0.18)
            circle(-0.13, 0.04, 0.14)
            circle(0.13, 0.04, 0.14)
        else:
            line(0.18, 0.048, 0.385, 0.024, 0.059)
            line(0.385, 0.04, 0.33, -0.105, 0.06)
            line(0.34, -0.105, 0.19, -0.105, 0.06)


def shelves(f, u, width, trade, r):
    """Paperboard creases, grouped products and exposed price strips."""
    count = max(2, min(9, int(width / 0.281)))
    step = (width - 0.21) / count
    for i in range(3):
        y = 0.85 + i * 0.461
        shelf = WOOD if trade in ('books', 'fruit') else INK
        f.lip(u, y, -0.141, width - 0.04, 0.069, 0.441, shelf)
        f.ink(u, y - 0.024, 0.093, width - 0.08, 0.021, SILVER)
        colors = [r.choice(BOTTLES) for j in range(4)]
        for j in range(count):
            x = u + (j - (count - 1) * 0.5) * step
            tint = colors[j * 4 // count]
            full = min(0.229, step * 0.803)
            if trade == 'fruit':
                # A half bushel in a lipped wooden display tray.
                v = y + r.uniform(0.114, 0.162)
                f.disc(x, v, -0.071, full * 0.586, ('ed647b', 'a4d46b', 'ffa649')[i], 10, 0.91)
                f.disc(x - 0.051, v + 0.037, -0.052, 0.028, IVORY, 6)
                f.stroke(x, v + 0.08, x + 0.102, v + 0.152, -0.049, 0.046, MOSS)
                f.stroke(x, v + 0.077, x - 0.023, v + 0.159, -0.044, 0.017, WOOD)
            elif trade == 'books':
                h = r.uniform(0.226, 0.382)
                f.lip(x, y + 0.036 + h * 0.5, -0.187, full, h, 0.258, tint)
                f.ink(x, y + h - 0.026, -0.051, 0.75 * full, 0.049, IVORY)
                f.ink(x, y + 0.092, -0.042, 0.72 * full, 0.021, INDIGO)
            else:
                # Each carton stands a little forward of the dark back wall.
                h = 0.267 if i == 1 else 0.305
                front = -0.04
                f.lip(x, y + 0.036 + h * 0.5, -0.18, full, h, 0.28, tint)
                f.ink(x, y + 0.20, front + 0.009, 0.947 * full, 0.081, IVORY)
                f.ink(x - 0.23 * full, y + 0.201, front + 0.016, 0.218 * full, 0.036, INDIGO)
                f.ink(x, y + 0.094, front + 0.017, 0.621 * full, 0.014, PALE)
                if i == 1:
                    f.lip(x, y + h + 0.062, -0.148, full * 0.459, 0.064, 0.127, tint)
                    f.lip(
                        x,
                        y + h + 0.112,
                        -0.149,
                        full * 0.557,
                        0.044,
                        0.132,
                        STRAWBERRY if j % 3 == 0 else IVORY,
                    )
                else:
                    f.lip(x, y + h + 0.047, -0.159, 0.895 * full, 0.034, 0.138, PALE)
                    f.lip(x + 0.18 * full, y + h + 0.083, -0.117, 0.363 * full, 0.049, 0.061, tint)
        if trade == 'fruit':
            f.lip(u, y + 0.057, 0.037, width - 0.113, 0.13, 0.065, WOOD)
            f.ink(u, y + 0.101, 0.081, width - 0.12, 0.023, LEMON)
        for k in (-1, 1):
            x = u + k * width * 0.195
            f.ink(x, y, 0.104, 0.262, 0.066, LEMON)
            f.ink(x - 0.03, y, 0.115, 0.113, 0.027, INDIGO)


def counter(f, u, width, trade, r, accent):
    """Tiered till, cups and cups' rims, menu, lamps and a display cake."""
    usable = width - 0.202
    f.lip(u, 1.173, -0.204, usable, 0.839, 0.275, WOOD)
    f.lip(u, 1.571, -0.105, width - 0.094, 0.107, 0.462, IVORY)
    f.ink(u, 1.23, -0.054, width * 0.698, 0.544, accent)
    f.ink(u, 0.812, -0.045, usable - 0.06, 0.099, '8e564c')
    f.ink(u, 1.449, -0.043, width * 0.681, 0.037, BRASS)
    logo(f, u - width * 0.152, 1.183, -0.036, 0.376, trade, WARM)
    # Printed takeout menu behind the serving counter.
    if width > 1.78:
        x = u + width * 0.256
        f.lip(x, 2.101, -0.291, 0.664, 0.693, 0.131, WOOD)
        f.ink(x, 2.107, -0.219, 0.61, 0.621, INDIGO)
        f.ink(x - 0.053, 2.324, -0.211, 0.398, 0.033, LEMON)
        for k in range(4):
            y = 2.205 - k * 0.095
            f.ink(x - 0.072, y, -0.204, 0.299 - 0.049 * (k % 2), 0.023, IVORY)
            f.ink(x + 0.18, y, -0.204, 0.102, 0.033, MINT)
    count = max(1, min(3, int(width / 0.718)))
    for j in range(count):
        x = u - usable * 0.5 + 0.187 + 0.244 * j
        if trade == 'ramen':
            g.cylinder(*f.at(x, 1.622, -0.014), 0.058, 0.112, INDIGO, 7, 0.108)
            g.cylinder(*f.at(x, 1.724, -0.014), 0.112, 0.028, IVORY, 7)
            g.cylinder(*f.at(x, 1.75, -0.014), 0.091, 0.009, 'dfa447', 7)
            f.tube((x, 1.734, -0.014), (x + 0.128, 1.985, -0.045), 0.012, WOOD, 4)
        else:
            g.cylinder(*f.at(x, 1.623, -0.029), 0.069, 0.181, (MINT, accent, 'ae624b')[j], 8, 0.096)
            g.cylinder(*f.at(x, 1.798, -0.029), 0.101, 0.025, IVORY, 8)
            f.ink(x, 1.704, 0.067, 0.074, 0.052, IVORY)
    if width > 1.681 and trade in ('coffee', 'ramen'):
        x = u + 0.103 * width
        f.lip(x, 1.816, -0.196, 0.441, 0.394, 0.263, SILVER)
        f.lip(x, 2.011, -0.155, 0.494, 0.182, 0.341, accent)
        f.ink(x, 2.01, 0.021, 0.298, 0.084, INDIGO)
        f.ink(x + 0.027, 2.026, 0.03, 0.163, 0.03, LEMON)
        f.lip(x, 1.891, -0.013, 0.09, 0.134, 0.089, INK)
        f.lip(x, 1.659, -0.032, 0.492, 0.068, 0.197, SHADE)
    elif width > 1.88:
        x = u + width * 0.166
        g.cylinder(*f.at(x, 1.609, -0.10), 0.208, 0.097, SILVER, 12)
        g.cylinder(*f.at(x, 1.704, -0.10), 0.183, 0.123, LEMON, 12)
        g.cylinder(*f.at(x, 1.821, -0.10), 0.181, 0.077, IVORY, 12)
        for s in (-1, 1):
            g.cylinder(*f.at(x + 0.078 * s, 1.892, -0.119), 0.052, 0.074, STRAWBERRY, 6, 0.026)
    for j in (-1, 1):
        x = u + j * width * 0.331
        # Pendants genuinely hang from the soffit and have coloured steel hoods.
        drop = 0.171 if j < 0 else 0.247
        f.tube((x, 2.671, -0.031), (x, 2.403 - drop, -0.031), 0.017, INK, 4)
        g.cylinder(*f.at(x, 2.25 - drop, -0.031), 0.133, 0.183, accent, 9, 0.031)
        g.cylinder(*f.at(x, 2.143 - drop, -0.031), 0.077, 0.109, LAMP, 8, 0.099)


def showroom(f, u, width, accent):
    """Enamel bike frame, spokes, sprocket, chain guard, saddle and bars."""
    step = min(0.774, width * 0.273)

    def point(x, y, depth):
        return u + x * step, 1.371 + y * step, depth

    for sign in (-1, 1):
        # Tyre cradles reach down to the stone sill even in narrow displays.
        x = u + sign * step
        bottom = 1.371 - step * 0.543
        f.tile(x, (0.771 + bottom) * 0.5, -0.133, 0.073, bottom - 0.753, 0.118, INK)
        f.tile(x, bottom - 0.017, -0.112, 0.232, 0.052, 0.126, SILVER)
        f.tile(x, 0.793, -0.108, 0.292, 0.066, 0.253, INK)
        for i in range(16):
            a, b = i * pi / 8, (i + 1) * pi / 8
            xa, ya = sign + 0.543 * cos(a), 0.543 * sin(a)
            xb, yb = sign + 0.543 * cos(b), 0.543 * sin(b)
            f.stroke(*point(xa, ya, -0.118)[:2], *point(xb, yb, -0.118)[:2], -0.123, 0.063, INK)
            f.stroke(*point(xa, ya, -0.118)[:2], *point(xb, yb, -0.118)[:2], -0.116, 0.027, IVORY)
            if i % 2:
                f.stroke(*point(xa, ya, -0.16)[:2], *point(sign, 0, -0.16)[:2], -0.162, 0.015, SILVER)
        f.disc(*point(sign, 0, -0.071), 0.058, BRASS, 8)
    for a, b in (
        ((-1, 0), (-0.4, 0.8)),
        ((-0.4, 0.8), (0.711, 0.824)),
        ((0.679, 1.080), (1, 0)),
        ((-0.031, -0.037), (0.7, 0.8)),
        ((-1, 0), (-0.072, -0.053)),
        ((-0.519, 1.086), (0, 0)),
    ):
        f.tube(point(*a, -0.086), point(*b, -0.086), 0.033, accent, 4)
    f.disc(*point(-0.049, -0.024, -0.04), step * 0.177, INK, 12)
    f.disc(*point(-0.049, -0.024, -0.031), step * 0.116, SILVER, 12)
    f.tube(point(0, 0, -0.022), point(0.154, -0.223, -0.022), 0.024, BRASS, 4)
    f.lip(*point(0.154, -0.227, -0.026), 0.132, 0.053, 0.097, INK)
    f.lip(*point(-0.54, 1.114, -0.119), 0.266, 0.078, 0.162, INK)
    f.lip(*point(0.67, 1.094, -0.105), 0.232, 0.052, 0.128, INK)
    f.tube(point(0.715, 1.103, -0.077), point(0.78, 1.25, -0.077), 0.023, SILVER, 5)
    f.lip(*point(0.74, 1.251, -0.071), 0.189, 0.052, 0.139, INK)
    if width > 3.288:
        f.ink(u + width * 0.379, 1.424, -0.224, 0.291, 1.095, accent)
        for j in range(3):
            x = u + width * 0.378
            y = 1.609 - j * 0.176
            f.stroke(x - 0.075, y - 0.067, x, y, -0.203, 0.039, WARM)
            f.stroke(x + 0.075, y - 0.067, x, y, -0.203, 0.039, WARM)


def displays(f, u, width, trade, r, accent, wall):
    """Recesses extend 35 cm behind the facade. Shelves and cabinets are solids."""
    if width < 1.0:
        return
    pane = {
        'cabinet': '525775',
        'service': '525775',
        'drinks': '21647a',
        'cycle': '356988',
        'flower': '447e95',
    }.get(trade, '356988')
    f.ink(u, 1.5, -0.334, width, 2.7, pane)
    f.lip(u, 0.43, -0.155, width, 0.59, 0.41, wall)
    f.lip(u, 0.73, -0.12, width + 0.06, 0.09, 0.54, accent)
    f.lip(u, 2.69, -0.18, width, 0.17, 0.36, IVORY)
    f.ink(u, 2.67, 0.012, width - 0.18, 0.051, LAMP)
    if trade in ('books', 'drinks', 'fruit'):
        shelves(f, u, width, trade, r)
    elif trade in ('sweets', 'bread', 'ramen', 'coffee'):
        counter(f, u, width, trade, r, accent)
    elif trade == 'cycle':
        showroom(f, u, width, accent)
    elif trade == 'flower':
        count = max(2, min(6, int(width / 0.528)))
        for i in range(count):
            cx = u + width * ((i + 0.5) / count - 0.5)
            h = r.uniform(0.49, 1.225)
            g.cylinder(*f.at(cx, 0.777, -0.066), 0.108, 0.275, r.choice((WOOD, IVORY)), 7, 0.15)
            g.cylinder(*f.at(cx, 1.042, -0.066), 0.157, 0.064, BRASS, 7)
            for s in (-1, 0, 1):
                x = cx + s * 0.127
                y = 1.011 + (h if s == 0 else h * 0.68)
                f.stroke(cx, 1.07, x, y, -0.036, 0.035, MOSS)
                f.stroke(x, y - 0.229, x + 0.068, y - 0.162, -0.021, 0.061, MINT)
                tint = r.choice((MINT, LEMON, STRAWBERRY))
                for j in range(4):
                    f.disc(x + 0.064 * cos(j * pi / 2), y + 0.064 * sin(j * pi / 2), 0.021, 0.068, tint, 6)
                f.disc(x, y, 0.036, 0.057, IVORY, 7)
    elif trade == 'cabinet':
        count = max(1, min(int(width / 0.862), 4))
        for k in range(count):
            cx = u + (0.5 + k - count / 2) * width / count
            f.lip(cx, 1.36, -0.172, 0.70, 1.28, 0.33, INDIGO)
            f.lip(cx, 2.09, -0.11, 0.74, 0.26, 0.42, accent)
            f.ink(cx, 2.08, 0.111, 0.55, 0.082, PINK if k % 2 else TURQUOISE)
            f.ink(cx, 1.68, 0.019, 0.58, 0.43, INK)
            f.ink(cx, 1.68, 0.028, 0.51, 0.34, MINT if k % 2 else '6a75b5')
            logo(f, cx, 1.67, 0.043, 0.27, 'cabinet', WARM)
            f.lip(cx, 1.34, 0.068, 0.72, 0.09, 0.23, '344662')
            f.lip(cx, 1.073, 0.022, 0.556, 0.324, 0.084, INK)
            f.ink(cx - 0.091, 1.08, 0.074, 0.139, 0.231, SHADE)
            f.ink(cx - 0.089, 1.11, 0.081, 0.057, 0.106, LEMON)
            f.ink(cx + 0.121, 1.113, 0.071, 0.174, 0.045, PALE)
            f.ink(cx + 0.123, 1.026, 0.071, 0.174, 0.054, accent)
            f.tile(cx - 0.169, 1.409, 0.119, 0.022, 0.076, 0.033, INK)
            f.disc(cx - 0.169, 1.449, 0.146, 0.044, PINK, 8)
            for j in range(3):
                f.tile(cx + 0.056 + j * 0.068, 1.397, 0.126, 0.044, 0.028, 0.038, LEMON if j % 2 else WARM)
    else:
        for j in range(8):
            f.ink(u, 1 + j * 0.18, -0.133, width - 0.3, 0.112, SHADE)
        f.stroke(u - width * 0.4, 0.89, u + width * 0.39, 2.31, -0.06, 0.111, BRASS)


def awning(f, span, accent, design):
    """Lacquered rolled shutters, sewn striped valances and glass rain hoods."""
    w = span - 0.37
    if design == 0:
        count = round(w / 0.45)
        run = w / count
        for k in range(count):
            u = (k + 0.5 - count * 0.5) * run
            tint = accent if k % 2 else IVORY
            f.slope(u, 3.08, 0.29, run, 0.41, 1.02, tint)
            f.ink(u, 2.58, 1.31, run, 0.18, tint)
            f.disc(u, 2.50, 1.31, run * 0.49, tint, 10, 0.46)
        f.tile(0, 2.645, 1.27, w, 0.046, 0.072, INK)
    elif design == 1:
        f.slope(0, 3.035, 0.11, w, 0.30, 0.91, accent)
        f.tile(0, 2.68, 1, w - 0.07, 0.15, 0.10, IVORY)
        f.ink(0, 2.66, 1.06, w - 0.07, 0.032, accent)
    elif design == 2:
        f.tile(0, 2.887, 0.62, w, 0.094, 0.99, SHADE)
        f.tile(0, 2.85, 1.115, w + 0.035, 0.16, 0.122, accent)
        f.ink(0, 2.84, 1.19, w - 0.075, 0.041, TURQUOISE)
        for s in (-1, 1):
            f.tube((w * 0.478 * s, 3.252, 0.28), (w * 0.478 * s, 2.9, 1.05), 0.033, SILVER)
    else:
        f.tile(0, 2.835, 0.55, w, 0.15, 1.14, accent)
        f.tile(0, 2.747, 0.6, w * 0.99, 0.05, 0.93, IVORY)
        f.ink(0, 2.84, 1.135, w * 0.93, 0.063, LAMP)
    if design in (0, 1, 3):
        for side in (-1, 1):
            x = side * (w / 2 - 0.12)
            f.tube((x, 2.17, 0.04), (x, 2.63, 1.03), 0.039, SHADE)


def shingle(f, u, height, accent, lettering, glaze):
    """A two-sided sign projecting perpendicular to the shop wall."""
    span = 1.02
    reach = 1.19
    tall = min(3.23, max(2.49, len(lettering) * 0.83))
    for s in (-1, 1):
        f.tile(u, height + s * (tall * 0.5 - 0.14), reach * 0.5, 0.13, 0.113, reach + 0.071, INK)
    f.tile(u, height, reach, 0.31, tall + 0.08, span + 0.06, INK)
    f.tile(u, height, reach, 0.354, tall, span, accent)
    for s in (-1, 1):
        x, _, z = f.at(u + s * 0.187, height, reach)
        side = Face(x, z, f.a + s * pi / 2)
        kana(side, lettering, 0, height, 0.014, min(0.64, (tall - 0.18) / (len(lettering) * 1.26)), glaze)
        side.ink(-0.45, height, 0.008, 0.038, tall - 0.08, glaze)


def shop(f, zone, span, identity, seed, side, wall, street):
    """Compose a fitted ground-floor unit below a common 3.90 m transfer beam."""
    name, word, trade, accent = identity
    if zone == 'sunny' and name == 'MINT' and side and f.z < -24:
        from closeups import florist
        florist(f)
        return
    r = Random(seed)
    metal = INK if zone in ('millennium', 'eridu', 'gehenna') else SHADE
    signed = not side or zone == 'eridu'
    if span < 5.2:
        signed = False
    door = span * (0 if seed % 3 == 0 else (0.167 if seed % 2 else -0.167))
    if zone == 'sunny' and span < 8 and not side:
        # The vending machine occupies local u=+1 in alternate corner units.
        door = -1.076
    door_width = min(1.79, span * 0.37)
    f.lip(0, 0.175, -0.14, span - 0.14, 0.286, 0.515, metal)
    f.lip(0, 1.44, -0.372, span - 0.082, 2.68, 0.04, metal)
    f.lip(0, 2.819, -0.125, span - 0.18, 0.271, 0.5, metal)
    for direction in (-1, 1):
        left = door + direction * (door_width * 0.5 + 0.12)
        right = direction * (span * 0.5 - 0.42)
        width = abs(left - right)
        if width > 1.06:
            center = (left + right) * 0.5
            displays(
                f,
                center,
                width,
                trade if direction < 0 else ('service' if zone == 'eridu' else trade),
                r,
                accent,
                wall,
            )
            # Keep a bicycle or the centre arcade cabinet unobstructed.
            if trade not in ('cycle', 'cabinet'):
                rail_u = center if trade != 'coffee' else center - width * 0.076
                f.lip(rail_u, 1.51, 0.042, 0.073, 2.48, 0.133, metal)
            f.ink(center, 2.39, 0.112, width - 0.055, 0.051, accent)
            f.ink(center, 2.53, 0.112, width - 0.055, 0.041, IVORY)
        f.lip(direction * (span * 0.5 - 0.226), 1.68, -0.095, 0.37, 3.28, 0.584, wall)
        f.lip(door + direction * (door_width * 0.5 + 0.043), 1.51, -0.094, 0.094, 2.83, 0.37, metal)
        f.ink(door + direction * door_width * 0.25, 1.524, -0.22, door_width * 0.49, 2.35, '21647a')
        f.ink(door + direction * door_width * 0.25, 1.0, -0.194, door_width * 0.49, 0.087, accent)
        f.lip(door + direction * 0.105, 1.38, -0.148, 0.044, 0.533, 0.14, IVORY)
        for y in (1.188, 1.577):
            f.lip(door + direction * 0.105, y, -0.166, 0.066, 0.057, 0.185, BRASS)
        f.ink(door + direction * door_width * 0.431, 1.569, -0.194, 0.041, 2.071, metal)
        f.ink(door + direction * door_width * 0.246, 0.459, -0.194, door_width * 0.449, 0.103, metal)
    f.ink(door, 1.379, -0.178, 0.039, 2.164, metal)
    f.lip(door, 2.48, -0.137, door_width, 0.13, 0.352, metal)
    f.lip(door, 0.17, -0.088, door_width + 0.14, 0.28, 0.683, 'c1d9e8')
    f.ink(door, 1.81, -0.152, 0.61, 0.24, accent)
    if zone == 'eridu':
        f.ink(door, 1.817, -0.133, 0.516, 0.172, PINK)
        f.ink(door, 1.817, -0.117, 0.392, 0.065, INK)
    else:
        # Four painted letters stay crisp when the lens is brought right to the door.
        for n, segments in enumerate(('012345', '01456', '03456', '1245')):
            for a in segments:
                x, y, w, h = (
                    (0, 0.049, 0.083, 0.015),
                    (0.036, 0.024, 0.015, 0.063),
                    (0.036, -0.025, 0.015, 0.062),
                    (0, -0.051, 0.085, 0.015),
                    (-0.036, -0.024, 0.015, 0.059),
                    (-0.036, 0.023, 0.015, 0.066),
                    (0, 0, 0.082, 0.014),
                )[int(a)]
                f.ink(door + (n - 1.5) * 0.127 + x, 1.81 + y, -0.13, w, h, WARM)
        f.stroke(door + 0.155, 1.864, door + 0.227, 1.768, -0.13, 0.016, WARM)
    f.ink(door, 2.61, -0.10, door_width - 0.15, 0.081, LAMP)
    f.lip(0, 3.46, -0.062, span - 0.14, 1.02, 0.811, accent)
    f.ink(0, 3.01, 0.354, span - 0.31, 0.066, metal)
    f.ink(0, 3.88, 0.354, span - 0.31, 0.069, WARM if zone != 'eridu' else PINK)
    f.lip(0, 4.011, 0.03, span - 0.065, 0.162, 0.86, wall)
    sign_color = TURQUOISE if zone in ('millennium', 'eridu') else WARM
    if span < 5.4:
        logo(f, 0, 3.439, 0.383, 0.59, trade, IVORY)
    elif not signed:
        kana(f, word, 0, 3.463, 0.398, 0.712, sign_color, False)
        for j in (-1, 1):
            logo(f, j * (span * 0.5 - 0.863), 3.446, 0.387, 0.542, trade, IVORY)
            f.ink(j * span * 0.287, 3.547, 0.373, span * 0.107, 0.043, IVORY)
            f.ink(j * span * 0.287, 3.394, 0.373, span * 0.107, 0.043, IVORY)
    else:
        height = min(1.016, (span - 2.19) / max(1, len(name)) * 0.99)
        if seed % 4 == 1 and zone != 'eridu':
            f.ink(0, 3.457, 0.363, span - 0.31, 0.776, IVORY)
            f.ink(0.37, 3.452, 0.371, span - 2.233, 0.646, accent)
            height = min(height, 0.779)
        f.type(0.329, 3.457, 0.396, name, height, sign_color)
        emblem = accent if seed % 4 == 1 and zone != 'eridu' else sign_color
        logo(f, 0.974 - span * 0.5, 3.474, 0.389, 0.586, trade, emblem)
        for s in (-1, 1):
            f.ink(span * 0.459, 3.431 + s * 0.087, 0.382, 0.129, 0.049, emblem)
    if street and span > 5.2:
        roof = (
            0 if zone in ('trinity', 'abydos') and seed % 3 != 0 else (2 if zone == 'millennium' else seed % 4)
        )
        awning(f, span, accent, 2 if zone == 'eridu' else roof)
        if seed % 3 == 0 and zone not in ('trinity', 'eridu'):
            shingle(f, span * 0.326, 5.427, accent, word, sign_color)
    if zone == 'eridu':
        for side in (-1, 1):
            # A second board sits slightly forward of the first at the crossing.
            inset = 0.196 + 0.092 * side
            f.tube((side * span * 0.414, 0.546, inset), (-side * span * 0.414, 2.618, inset), 0.088, SHADE, 6)
            f.tile(side * span * 0.414, 0.52, 0.097, 0.456, 0.372, 0.359, metal)
            f.tile(side * span * 0.414, 2.643, 0.097, 0.456, 0.372, 0.359, metal)
