#!/usr/bin/env python3
# Builds the four Steal a Luxe mini playables: one engine (engine.js), four rooms of the mansion.
# Item names, rarities and worth are the game's own (src/shared/Luxe.luau), shown at the house's
# payout scale (x10), as the game shows them.
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
os.makedirs(OUT, exist_ok=True)
ENGINE = open(os.path.join(HERE, 'engine.js')).read()

def item(id, name, rarity, worth, look, x, y, tint=None):
    d = {'id': id, 'name': name, 'rarity': rarity, 'worth': worth * 10, 'look': look, 'x': x, 'y': y}
    if tint:
        d['tint'] = tint
    return d

LEVELS = [
    {
        'file': 'strongroom', 'key': 'strongroom', 'title': 'Steal a Luxe: The Strongroom',
        'room': 'The Strongroom', 'seconds': 60,
        'line': 'The finest things in the house, and the sharpest guards. Lift them, carry three at a time, bank them at the car.',
        'palette': {'tileA': '#2b2216', 'tileB': '#3a2c1b', 'vein': 'rgba(255,220,150,.10)', 'rug': '#4a1218', 'trim': '#d8a94a',
                    'wall': '#17120c', 'ground': '#0e0b08', 'outer': '#3a2a10', 'accent': '#f0b03c', 'lamp': '#ffd27a'},
        'carBody': '#0b0b0d', 'carTop': '#4a4030', 'carGlow': '#f0b03c',
        'items': [
            item('crownJewel', 'The Crown Jewel', 'Exclusive', 20000, 'crown', 270, 230),
            item('egg', 'Jewelled Egg', 'Legendary', 9500, 'egg', 110, 300),
            item('tiara', "The Duchess's Tiara", 'Legendary', 8500, 'tiara', 430, 300),
            item('bullion', 'Gold Bullion Stack', 'Epic', 4800, 'bullion', 110, 520),
            item('painting', 'Old Master Painting', 'Epic', 3200, 'painting', 430, 520),
            item('diamondRing', 'Diamond Ring', 'Rare', 1700, 'ring', 160, 680),
            item('goldBar', 'Gold Bar', 'Uncommon', 900, 'goldbar', 380, 680),
        ],
        'hazards': [
            {'type': 'guard', 'path': [[60, 410], [480, 410]], 'speed': 70, 'reach': 150, 'cone': 1.0, 'catch': 'Caught by the guard!'},
            {'type': 'guard', 'path': [[480, 170], [480, 610], [60, 610], [60, 170]], 'speed': 82, 'reach': 130, 'cone': 0.9, 'phase': 3, 'catch': 'Caught by the guard!'},
        ],
    },
    {
        'file': 'droproom', 'key': 'droproom', 'title': 'Steal a Luxe: The Drop Room',
        'room': 'The Drop Room & the Stash', 'seconds': 60,
        'line': 'Grails, chains and art toys, and the Stash behind the wall. The lasers blink: cross when they are dark.',
        'palette': {'tileA': '#16121a', 'tileB': '#1f1924', 'vein': 'rgba(255,70,180,.10)', 'rug': '#2a0f2a', 'trim': '#ff46b4',
                    'wall': '#0d0a10', 'ground': '#09070b', 'outer': '#3a0f30', 'accent': '#ff46b4', 'lamp': '#ff7ad0'},
        'carBody': '#120812', 'carTop': '#5a2a52', 'carGlow': '#ff46b4',
        'items': [
            item('goldGrail', 'The Golden Grail', 'Exclusive', 25000, 'sneaker', 270, 220, '#ffc43c'),
            item('blackChain', 'Black Diamond Chain', 'Exclusive', 18000, 'chain', 120, 250, '#9aa0b0'),
            item('record', 'Platinum Record', 'Legendary', 7500, 'record', 420, 250),
            item('chain', 'Iced Cuban Chain', 'Epic', 3600, 'chain', 110, 470, '#dcebff'),
            item('artToy', 'Art Toy, Edition of 50', 'Epic', 2800, 'arttoy', 430, 470),
            item('grails', 'Grail Sneakers', 'Rare', 1600, 'sneaker', 150, 670, '#ff3c5a'),
            item('deck', 'Signed Skate Deck', 'Rare', 1500, 'deck', 390, 670),
        ],
        'hazards': [
            {'type': 'laser', 'a': [40, 360], 'b': [500, 360], 'period': 3.2, 'duty': 0.5, 'catch': 'Tripped a laser!'},
            {'type': 'laser', 'a': [40, 570], 'b': [500, 570], 'period': 2.6, 'duty': 0.45, 'phase': 1.2, 'catch': 'Tripped a laser!'},
            {'type': 'laser', 'a': [200, 150], 'b': [200, 330], 'period': 2.2, 'duty': 0.5, 'phase': 0.6, 'catch': 'Tripped a laser!'},
            {'type': 'laser', 'a': [340, 150], 'b': [340, 330], 'period': 2.2, 'duty': 0.5, 'phase': 1.7, 'catch': 'Tripped a laser!'},
        ],
    },
    {
        'file': 'garage', 'key': 'garage', 'title': 'Steal a Luxe: The Garage',
        'room': 'The Garage', 'seconds': 60,
        'line': 'Supercars, their keys and rims. A drone sweeps the floor and a guard walks the bays.',
        'palette': {'tileA': '#121820', 'tileB': '#18202a', 'vein': 'rgba(80,220,255,.08)', 'rug': '#0e2a34', 'trim': '#50dcff',
                    'wall': '#0a0e12', 'ground': '#07090c', 'outer': '#0c2a38', 'accent': '#50dcff', 'lamp': '#9aeaff'},
        'carBody': '#0a1014', 'carTop': '#2a4a58', 'carGlow': '#50dcff',
        'items': [
            item('keyFob', 'Supercar Key', 'Legendary', 9000, 'keyfob', 270, 220),
            item('stashCash', 'A Duffel of Cash', 'Legendary', 8000, 'duffel', 110, 280),
            item('chrono', 'Iced Chronograph', 'Epic', 5200, 'chrono', 430, 280),
            item('rims', 'Forged Carbon Rims', 'Epic', 4200, 'rims', 120, 520),
            item('helmet', 'Racing Helmet', 'Rare', 1800, 'helmet', 420, 520),
            item('headphones', 'Studio Headphones', 'Uncommon', 650, 'headphones', 270, 660),
        ],
        'hazards': [
            {'type': 'drone', 'cx': 270, 'cy': 400, 'rx': 190, 'ry': 120, 'speed': 0.9, 'r': 64, 'catch': 'Spotted by the drone!'},
            {'type': 'guard', 'path': [[60, 600], [480, 600]], 'speed': 76, 'reach': 140, 'cone': 0.95, 'catch': 'Caught by the guard!'},
        ],
    },
    {
        'file': 'bedroom', 'key': 'bedroom', 'title': 'Steal a Luxe: The Master Bedroom',
        'room': 'The Master Bedroom', 'seconds': 60,
        'line': 'The master of the house is asleep beside his jewels. Tread softly: if the noise fills, he wakes.',
        'palette': {'tileA': '#1d1220', 'tileB': '#26182a', 'vein': 'rgba(210,120,220,.10)', 'rug': '#3a1440', 'trim': '#d8a94a',
                    'wall': '#120a14', 'ground': '#0b070c', 'outer': '#2e1034', 'accent': '#d278dc', 'lamp': '#f0b8ff'},
        'carBody': '#100810', 'carTop': '#4a2a52', 'carGlow': '#d278dc',
        'items': [
            item('jewelBox', "The Master's Jewellery Box", 'Legendary', 12000, 'jewelbox', 400, 210),
            item('signet', "The Master's Signet Ring", 'Legendary', 8800, 'signet', 130, 230),
            item('brooch', 'Sapphire Brooch', 'Epic', 4700, 'brooch', 110, 470),
            item('perfume', 'Crystal Perfume', 'Rare', 1700, 'perfume', 430, 560),
            item('cufflinks', 'Diamond Cufflinks', 'Uncommon', 850, 'cufflinks', 150, 680),
        ],
        'hazards': [
            {'type': 'sleeper', 'x': 280, 'y': 380, 'r': 210, 'catch': "He's awake!"},
        ],
    },
]

SHELL = '''<title>{title}</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Bodoni+Moda:wght@500;700&family=Manrope:wght@500;600;700;800&display=swap" rel="stylesheet">
<style>
/* VOICE occasion: a playable ad for a Roblox heist game, luxurious and quick
   IDEA one room of the mansion at night, seen from above, its treasures under glass
   PICTURE the room itself: marble, cases glowing in their rarity, the getaway car at the foot
   COLOUR near-black ground, gilt gold, the room's own accent ({accent})
   TYPE Bodoni Moda (names, totals) + Manrope (HUD)
   LAYOUT one portrait stage, centred and scaled to any screen; the same on a phone */
:root{{color-scheme:dark}}
html,body{{height:100%;margin:0;background:#050506;overflow:hidden;touch-action:none;-webkit-user-select:none;user-select:none}}
#stage{{display:block;position:fixed;inset:0;cursor:pointer}}
.sr{{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)}}
</style>
<canvas id="stage" aria-label="Steal a Luxe, {room}: a playable heist. Drag or use the arrow keys to move."></canvas>
<p class="sr">Steal a Luxe, {room}. Drag anywhere, or use the arrow keys or WASD, to walk. Stand at a glass case to lift what is in it, carry up to three, and bank them on the gold pad by the getaway car before the clock runs out.</p>
<script>
window.LEVEL = {level};
</script>
<script>
{engine}
</script>
'''

for lv in LEVELS:
    cfg = {k: v for k, v in lv.items() if k not in ('file', 'title')}
    html = SHELL.format(title=lv['title'], room=lv['room'], accent=lv['palette']['accent'], level=json.dumps(cfg, ensure_ascii=False), engine=ENGINE)
    path = os.path.join(OUT, lv['file'] + '.html')
    open(path, 'w').write(html)
    print(path, len(html))
