// Draws the faces: each a 1000 x 1000 see-through picture for the front of a head. Everything by hand, as shapes.
const { chromium } = require('playwright');
const fs = require('fs');
const out = process.argv[2];
const INK = '#20142b';
let uid = 0;
// An eye. o: x, y, w, h, iris [dark, light], look [x, y] (-1..1), size (of the iris), pupil, top (lid down, 0..1),
// low (lower lid up), tilt, lash (which way it flicks), star
function eye(o) {
  const id = 'e' + ++uid, { x, y, w, h } = o, rx = w / 2, ry = h / 2;
  const s = o.size ?? 0.66, ix = w * s / 2, iy = h * (o.tall ?? s * 0.98) / 2;
  const gx = x + (o.look?.[0] ?? 0) * (rx - ix * 0.72), gy = y + (o.look?.[1] ?? 0) * (ry - iy * 0.72);
  const shape = `M ${x - rx} ${y + ry * 0.12} C ${x - rx} ${y - ry * 0.75}, ${x - rx * 0.62} ${y - ry}, ${x} ${y - ry} C ${x + rx * 0.62} ${y - ry}, ${x + rx} ${y - ry * 0.75}, ${x + rx} ${y + ry * 0.12} C ${x + rx} ${y + ry * 0.72}, ${x + rx * 0.55} ${y + ry}, ${x} ${y + ry} C ${x - rx * 0.55} ${y + ry}, ${x - rx} ${y + ry * 0.72}, ${x - rx} ${y + ry * 0.12} Z`;
  const p = o.pupil ?? 0.56, l = o.lash ?? 1, top = o.top ?? 0, low = o.low ?? 0;
  const ty = top > 0.02 ? y - ry + h * top : y - ry - 40, by = low > 0.02 ? y + ry - h * low : y + ry + 40, slant = (o.slant ?? 0) * h * l;
  return `<g transform="rotate(${o.tilt ?? 0} ${x} ${y})"><defs><clipPath id="${id}"><path d="${shape}"/></clipPath>
  <clipPath id="${id}b"><path d="M ${x - rx - 60} ${ty - slant} L ${x + rx + 60} ${ty + slant} L ${x + rx + 60} ${by} Q ${x} ${by - h * low * 0.35} ${x - rx - 60} ${by} Z"/></clipPath>
  <linearGradient id="${id}g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${o.iris[0]}"/><stop offset="0.55" stop-color="${o.iris[1]}"/><stop offset="1" stop-color="${o.iris[2] ?? o.iris[1]}"/></linearGradient></defs>
  <g clip-path="url(#${id}b)"><path d="${shape}" fill="#ffffff"/><g clip-path="url(#${id})">
  <ellipse cx="${gx}" cy="${gy}" rx="${ix}" ry="${iy}" fill="url(#${id}g)" stroke="${INK}" stroke-width="13"/>
  ${o.star ? star(gx, gy, ix * 0.74, o.star) : `<ellipse cx="${gx}" cy="${gy}" rx="${ix * p}" ry="${iy * p}" fill="${INK}"/>`}
  <ellipse cx="${gx - ix * 0.32}" cy="${gy - iy * 0.4}" rx="${ix * 0.34}" ry="${iy * 0.31}" fill="#fff"/><ellipse cx="${gx + ix * 0.36}" cy="${gy + iy * 0.42}" rx="${ix * 0.17}" ry="${iy * 0.15}" fill="#fff" opacity="0.95"/>
  <rect x="${x - rx}" y="${Math.max(ty, y - ry) - 60}" width="${w}" height="${60 + h * 0.12}" fill="#6f6aa8" opacity="0.32" transform="rotate(${Math.atan2(slant * 2, w + 120) * 57.3} ${x} ${ty})"/></g>
  <path d="${shape}" fill="none" stroke="${INK}" stroke-width="15"/></g>
  ${top > 0.02 ? `<path d="M ${x - rx * lidw(top, 1)} ${ty - slant * lidw(top, 1) * rx / (rx + 60)} L ${x + rx * lidw(top, 1)} ${ty + slant * lidw(top, 1) * rx / (rx + 60)}" stroke="${INK}" stroke-width="34" stroke-linecap="round"/>`
    : `<path d="M ${x - rx * 0.98} ${y - ry * 0.3} C ${x - rx * 0.9} ${y - ry * 0.86}, ${x - rx * 0.55} ${y - ry * 1.02}, ${x} ${y - ry * 1.02} C ${x + rx * 0.55} ${y - ry * 1.02}, ${x + rx * 0.9} ${y - ry * 0.86}, ${x + rx * 0.98} ${y - ry * 0.3}" fill="none" stroke="${INK}" stroke-width="34" stroke-linecap="round"/>`}
  ${low > 0.02 ? `<path d="M ${x - rx * 0.86} ${by} Q ${x} ${by - h * low * 0.5} ${x + rx * 0.86} ${by}" fill="none" stroke="${INK}" stroke-width="20" stroke-linecap="round"/>` : ''}
  ${o.flick ? `<path d="M ${x + l * rx * 0.86} ${y - ry * 0.5} q ${l * 34} ${-6} ${l * 58} ${-44}" fill="none" stroke="${INK}" stroke-width="22" stroke-linecap="round"/><path d="M ${x + l * rx * 0.96} ${y - ry * 0.18} q ${l * 30} ${2} ${l * 54} ${-22}" fill="none" stroke="${INK}" stroke-width="18" stroke-linecap="round"/>` : ''}</g>`;
}
function lidw(t) { const u = 1 - t * 2; return Math.sqrt(Math.max(0.1, 1 - u * u)) * 0.98 + 0.04; }
function star(x, y, r, c) {
  let d = '';
  for (let k = 0; k < 10; k++) { const a = k * Math.PI / 5 - Math.PI / 2, q = k % 2 ? r * 0.5 : r; d += (k ? 'L' : 'M') + (x + Math.cos(a) * q) + ' ' + (y + Math.sin(a) * q * 1.12); }
  return `<path d="${d}Z" fill="${c}" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>`;
}
// A brow: from the inside end to the outside end, thick in the middle.
function brow(x1, y1, x2, y2, lift, thick, colour) {
  const mx = (x1 + x2) / 2, my = (y1 + y2) / 2 - lift;
  return `<path d="M ${x1} ${y1 + thick * 0.5} Q ${mx} ${my + thick * 0.55} ${x2} ${y2 + thick * 0.12} Q ${mx + (x2 - x1) * 0.02} ${my - thick * 0.55} ${x1} ${y1 - thick * 0.5} Q ${x1 - (x2 - x1) * 0.08} ${y1} ${x1} ${y1 + thick * 0.5} Z" fill="${colour}" stroke="${colour}" stroke-width="10" stroke-linejoin="round"/>`;
}
// An open mouth: outline path, how much of its top is teeth, tongue.
function mouth(d, o = {}) {
  const id = 'm' + ++uid;
  return `<defs><clipPath id="${id}"><path d="${d}"/></clipPath></defs><path d="${d}" fill="${o.dark ?? '#5b1226'}"/><g clip-path="url(#${id})">
  ${o.deep ? `<ellipse cx="${o.deep[0]}" cy="${o.deep[1]}" rx="${o.deep[2]}" ry="${o.deep[3]}" fill="#360816"/>` : ''}
  ${o.tongue ? `<ellipse cx="${o.tongue[0]}" cy="${o.tongue[1]}" rx="${o.tongue[2]}" ry="${o.tongue[3]}" fill="#ff7485"/><ellipse cx="${o.tongue[0]}" cy="${o.tongue[1] - o.tongue[3] * 0.18}" rx="${o.tongue[2] * 0.72}" ry="${o.tongue[3] * 0.6}" fill="#ff97a2" opacity="0.7"/>` : ''}
  ${o.teeth ? `<path d="${o.teeth}" fill="#fffdf8"/>` : ''}${o.low ? `<path d="${o.low}" fill="#f4eef2"/>` : ''}${o.lines ? `<path d="${o.lines}" stroke="#b9a9bd" stroke-width="9" fill="none" stroke-linecap="round"/>` : ''}</g>
  <path d="${d}" fill="none" stroke="${INK}" stroke-width="22" stroke-linejoin="round"/>`;
}
const blush = (c, y = 610, x = 175) => [500 - x * 1.72, 500 + x * 1.72].map(k => `<ellipse cx="${k}" cy="${y}" rx="74" ry="42" fill="${c}" opacity="0.5"/>`).join('');
const sweat = (x, y, s = 1) => `<path d="M ${x} ${y - 62 * s} C ${x + 14 * s} ${y - 26 * s}, ${x + 36 * s} ${y - 4 * s}, ${x + 36 * s} ${y + 22 * s} A ${36 * s} ${36 * s} 0 0 1 ${x - 36 * s} ${y + 22 * s} C ${x - 36 * s} ${y - 4 * s}, ${x - 14 * s} ${y - 26 * s}, ${x} ${y - 62 * s} Z" fill="#8fdcff" stroke="${INK}" stroke-width="12"/><ellipse cx="${x - 12 * s}" cy="${y + 22 * s}" rx="${8 * s}" ry="${13 * s}" fill="#fff"/>`;

const F = {};
const V = ['#3a1c7a', '#8a4dff', '#c99bff'], AM = ['#7a3608', '#f09a1c', '#ffd36a'], BL = ['#123a86', '#2f8bff', '#8fd0ff'], GR = ['#0d5a3a', '#2fc46a', '#a4f0a4'], PK = ['#8a1553', '#ff4fa0', '#ffb0d6'], TE = ['#0a5560', '#18b8c0', '#96f2ea'], RD = ['#6a0d14', '#f03a3a', '#ff9a80'], BR = ['#3a1c10', '#8a4a24', '#cf8b50'];
// The one with the cocoon: eyes like saucers, looking up at them all, teeth on show.
F.yikes = (b = '#2b1a2e', iris = V, k = [0.12, -0.5]) => eye({ x: 318, y: 440, w: 262, h: 330, iris, look: k, size: 0.44, tall: 0.4, pupil: 0.6, lash: -1 }) + eye({ x: 682, y: 440, w: 262, h: 330, iris, look: k, size: 0.44, tall: 0.4, pupil: 0.6 })
  + brow(400, 205, 190, 236, 40, 44, b) + brow(600, 205, 810, 236, 40, 44, b)
  + mouth('M 262 742 C 300 672, 420 690, 500 690 C 580 690, 700 672, 738 742 C 752 838, 664 896, 500 896 C 336 896, 248 838, 262 742 Z', { teeth: 'M 200 640 H 800 V 780 Q 500 806 200 780 Z', low: 'M 200 930 H 800 V 822 Q 500 806 200 822 Z', lines: 'M 368 680 V 786 M 456 680 V 792 M 544 680 V 792 M 632 680 V 786 M 368 820 V 900 M 456 812 V 900 M 544 812 V 900 M 632 820 V 900' });
// Got it, and very pleased about it.
F.smug = (b = '#2b1a2e', iris = V, k = [0.42, 0.05]) => eye({ x: 312, y: 452, w: 250, h: 300, iris, look: k, size: 0.62, tall: 0.62, top: 0.2, slant: 0.05, lash: -1 }) + eye({ x: 688, y: 452, w: 250, h: 300, iris, look: k, size: 0.62, tall: 0.62, top: 0.2, slant: 0.05 })
  + brow(410, 296, 178, 262, 34, 46, b) + brow(590, 250, 826, 214, 44, 46, b)
  + mouth('M 268 668 Q 520 760 762 640 Q 782 868 548 888 Q 318 900 268 668 Z', { tongue: [540, 880, 130, 78], teeth: 'M 240 620 H 800 V 742 Q 520 812 250 720 Z', lines: '' });
// Shouting for joy, straight at it.
F.whoop = (b = '#2b1a2e', iris = AM, k = [0, 0.1]) => eye({ x: 312, y: 420, w: 246, h: 312, iris, look: k, size: 0.66, tall: 0.64, lash: -1 }) + eye({ x: 688, y: 420, w: 246, h: 312, iris, look: k, size: 0.66, tall: 0.64 })
  + brow(398, 222, 184, 210, 40, 48, b) + brow(602, 222, 816, 210, 40, 48, b)
  + mouth('M 262 626 Q 500 672 738 626 Q 770 930 500 938 Q 230 930 262 626 Z', { deep: [500, 800, 150, 90], tongue: [500, 930, 158, 104], teeth: 'M 220 580 H 780 V 704 Q 500 748 220 704 Z' });
// Mine.
F.grit = (b = '#2b1a2e', iris = BL, k = [0, 0.1], m = 0.1) => eye({ x: 306, y: 446, w: 252, h: 286, iris, look: [k[0] + m, k[1]], size: 0.6, tall: 0.62, top: 0.2, slant: -0.13, lash: -1 }) + eye({ x: 694, y: 446, w: 252, h: 286, iris, look: [k[0] - m, k[1]], size: 0.6, tall: 0.62, top: 0.2, slant: -0.13 })
  + brow(424, 350, 170, 232, 6, 60, b) + brow(576, 350, 830, 232, 6, 60, b)
  + mouth('M 256 690 Q 500 640 744 690 Q 770 846 724 870 Q 500 910 276 870 Q 230 846 256 690 Z', { teeth: 'M 200 600 H 800 V 940 H 200 Z', lines: 'M 230 780 Q 500 762 770 780 M 356 660 V 900 M 452 650 V 900 M 548 650 V 900 M 644 660 V 900' });
// Stars in the eyes.
F.starry = (b = '#7a1f56', iris = PK, k = [0, 0]) => eye({ x: 306, y: 430, w: 258, h: 330, iris, look: k, size: 0.74, tall: 0.74, star: '#ffe26a', lash: -1, flick: 1 }) + eye({ x: 694, y: 430, w: 258, h: 330, iris, look: k, size: 0.74, tall: 0.74, star: '#ffe26a', flick: 1 })
  + brow(396, 212, 208, 216, 34, 32, b) + brow(604, 212, 792, 216, 34, 32, b) + blush('#ff6f9c', 632)
  + mouth('M 318 668 Q 500 706 682 668 Q 706 900 500 906 Q 294 900 318 668 Z', { tongue: [500, 902, 122, 84], teeth: 'M 280 620 H 720 V 724 Q 500 756 280 724 Z' });
// A bit much.
F.derp = (b = '#1d3a24', iris = GR) => eye({ x: 300, y: 430, w: 270, h: 320, iris, look: [0.6, 0.2], size: 0.4, tall: 0.36, pupil: 0.7, lash: -1 }) + eye({ x: 700, y: 430, w: 270, h: 320, iris, look: [-0.3, -0.3], size: 0.4, tall: 0.36, pupil: 0.7 })
  + brow(400, 214, 190, 240, 34, 36, b) + brow(600, 188, 806, 190, 38, 36, b)
  + mouth('M 300 660 Q 500 706 700 660 Q 716 838 500 844 Q 284 838 300 660 Z', { teeth: 'M 260 610 H 740 V 720 Q 500 748 260 720 Z' })
  + `<path d="M 430 790 Q 500 760 604 786 L 610 900 Q 606 972 530 970 Q 452 966 440 900 Z" fill="#ff7485" stroke="${INK}" stroke-width="20" stroke-linejoin="round"/><path d="M 522 812 V 910" stroke="#d64a62" stroke-width="12" stroke-linecap="round"/>`;
// Only the eyes, over a mask.
F.ninja = (b = '#17131f', iris = RD, k = [0, 0.1], m = 0.1) => eye({ x: 306, y: 440, w: 264, h: 250, iris, look: [k[0] + m, k[1]], size: 0.58, tall: 0.66, top: 0.26, slant: -0.15, lash: -1 }) + eye({ x: 694, y: 440, w: 264, h: 250, iris, look: [k[0] - m, k[1]], size: 0.58, tall: 0.66, top: 0.26, slant: -0.15 })
  + brow(430, 358, 170, 246, 4, 58, b) + brow(570, 358, 830, 246, 4, 58, b);
F.gasp = (b = '#2b1a2e', iris = TE, k = [0, 0.1]) => eye({ x: 312, y: 430, w: 250, h: 320, iris, look: k, size: 0.5, tall: 0.48, lash: -1 }) + eye({ x: 688, y: 430, w: 250, h: 320, iris, look: k, size: 0.5, tall: 0.48 })
  + brow(398, 196, 196, 214, 36, 42, b) + brow(602, 196, 804, 214, 36, 42, b)
  + mouth('M 500 640 C 616 640, 640 740, 626 820 C 612 900, 560 930, 500 930 C 440 930, 388 900, 374 820 C 360 740, 384 640, 500 640 Z', { tongue: [500, 930, 104, 74], teeth: 'M 340 600 H 660 V 688 Q 500 716 340 688 Z' });
// Bye now.
F.wink = (b = '#2b1a2e', iris = V, k = [0.1, 0.05]) => eye({ x: 306, y: 430, w: 262, h: 318, iris, look: k, size: 0.68, tall: 0.66, lash: -1, flick: 0 })
  + `<path d="M 566 470 C 600 372, 690 340, 760 372 C 806 394, 828 430, 838 474" fill="none" stroke="${INK}" stroke-width="40" stroke-linecap="round"/><path d="M 806 412 l 52 -34 M 834 458 l 58 -14" stroke="${INK}" stroke-width="24" stroke-linecap="round"/>`
  + brow(404, 224, 180, 214, 44, 48, b) + brow(588, 276, 836, 262, 34, 48, b)
  + mouth('M 246 634 Q 500 716 774 588 Q 812 866 560 916 Q 288 934 246 634 Z', { deep: [540, 800, 150, 80], tongue: [560, 920, 160, 100], teeth: 'M 210 580 H 820 V 690 Q 520 784 226 706 Z' });
// It was mine!
F.cry = (b = '#6b4a14', iris = BL, k = [0.5, -0.1]) => {
  const e = (x, l) => eye({ x, y: 440, w: 262, h: 300, iris, look: k, size: 0.7, tall: 0.7, lash: l });
  const tear = (x, w, o) => `<path d="M ${x - w} 540 C ${x - w * 1.1} 640, ${x - w * 1.3 + o} 760, ${x - w * 1.2 + o} 1000 L ${x + w * 1.2 + o} 1000 C ${x + w * 1.3 + o} 760, ${x + w * 1.1} 640, ${x + w} 540 Q ${x} 610 ${x - w} 540 Z" fill="#8fdcff" stroke="${INK}" stroke-width="13" stroke-linejoin="round"/><path d="M ${x - w * 0.45} 630 Q ${x - w * 0.6 + o} 780 ${x - w * 0.5 + o} 1000 L ${x + w * 0.05 + o} 1000 Q ${x + o} 780 ${x - w * 0.05} 640 Z" fill="#ffffff" opacity="0.85"/>`;
  return tear(232, 60, -34) + tear(768, 60, 34) + e(306, -1) + e(694, 1)
    + brow(424, 190, 184, 268, 14, 50, b) + brow(576, 190, 816, 268, 14, 50, b)
    + mouth('M 326 860 C 318 700, 400 640, 500 640 C 600 640, 682 700, 674 860 C 640 906, 596 872, 556 892 C 520 908, 480 908, 444 892 C 404 872, 360 906, 326 860 Z', { deep: [500, 780, 110, 70], tongue: [500, 900, 116, 70], teeth: 'M 300 600 H 700 V 706 Q 500 742 300 706 Z' });
};
// A frying pan, just now.
F.bonk = (b = '#6b4a14') => { const s = (x, l) => `<path d="M ${x - l * 96} 318 L ${x + l * 92} 440 L ${x - l * 96} 548" fill="none" stroke="${INK}" stroke-width="50" stroke-linecap="round" stroke-linejoin="round"/>`;
  return s(300, 1) + s(700, -1) + brow(410, 262, 196, 190, 10, 50, b) + brow(590, 262, 804, 190, 10, 50, b)
    + mouth('M 300 668 Q 372 618 440 664 Q 500 702 566 654 Q 640 616 704 676 Q 760 800 690 884 Q 600 948 500 930 Q 392 948 312 880 Q 244 800 300 668 Z', { deep: [500, 800, 130, 80], teeth: 'M 260 600 H 470 V 742 H 402 V 700 H 380 V 742 H 260 Z M 540 600 H 740 V 740 H 540 Z', tongue: [520, 930, 150, 96] }); };
// Nothing's going right.
F.sad = (b = '#241826', iris = BR, k = [0.1, 0.45]) => eye({ x: 312, y: 452, w: 246, h: 296, iris, look: k, size: 0.74, tall: 0.74, top: 0.16, slant: 0.16, lash: -1 }) + eye({ x: 688, y: 452, w: 246, h: 296, iris, look: k, size: 0.74, tall: 0.74, top: 0.16, slant: 0.16 })
  + brow(420, 196, 178, 284, 12, 46, b) + brow(580, 196, 822, 284, 12, 46, b)
  + `<path d="M 386 806 Q 440 716 500 722 Q 566 716 616 806" fill="none" stroke="${INK}" stroke-width="34" stroke-linecap="round"/><path d="M 446 846 Q 500 826 556 846" fill="none" stroke="${INK}" stroke-width="14" stroke-linecap="round" opacity="0.45"/>`
  + `<path d="M 788 588 C 812 650, 838 684, 838 726 A 48 48 0 0 1 742 726 C 742 684, 766 650, 788 588 Z" fill="#8fdcff" stroke="${INK}" stroke-width="13"/><ellipse cx="772" cy="716" rx="12" ry="20" fill="#fff" opacity="0.9"/>`;
// Everything is. (Dark glasses go over the eyes.)
F.rich = (b = '#241826') => brow(410, 214, 180, 200, 40, 48, b) + brow(590, 170, 826, 132, 44, 48, b)
  + mouth('M 262 690 Q 520 770 764 652 Q 784 868 548 884 Q 322 896 262 690 Z', { teeth: 'M 220 600 H 800 V 940 H 220 Z', lines: 'M 250 800 Q 520 850 780 760 M 372 690 V 900 M 462 700 V 900 M 552 700 V 900 M 642 680 V 900' });
module.exports = { F, V, AM, BL, GR, PK, TE, RD, BR };
if (require.main === module) (async () => {
  const b = await chromium.launch(), pg = await b.newPage({ viewport: { width: 1000, height: 1000 } });
  const list = {
    yikes: F.yikes(), smug: F.smug(), whoop: F.whoop('#7a2408', AM), grit: F.grit('#6b4a14', BL), starry: F.starry(), derp: F.derp(), ninja: F.ninja(), gasp: F.gasp(),
    // (In the hero shot, everybody's eyes are on it.)
    grit_r: F.grit('#6b4a14', BL, [0.62, -0.12], 0.06), ninja_l: F.ninja(undefined, RD, [-0.7, -0.05], 0.06), starry_d: F.starry(undefined, PK, [0.75, 0.55]), whoop_d: F.whoop('#7a2408', AM, [-0.7, 0.55]), yikes_u: F.yikes(undefined, V, [0.05, -0.85]), smug_u: F.smug(undefined, V, [0.2, -0.3]),
    bonk: F.bonk(), sad: F.sad(), rich: F.rich(), whoop_dl: F.whoop('#7a1f56', PK, [0.65, 0.25]), sad_l: F.sad(undefined, BR, [-0.5, 0.5]),
    wink: F.wink(), loot: F.whoop('#2b1a2e', ['#3a1590', '#8a45f0', '#ffc43a'], [0.34, 0.10]), cry: F.cry(), smug_l: F.smug(undefined, V, [-0.6, 0.05]), whoop_r: F.whoop('#7a2408', AM, [0.7, -0.1]), starry_r: F.starry(undefined, PK, [0.6, 0.1]), ninja_u: F.ninja(undefined, RD, [0, -0.75], 0.04), wow_r: F.whoop('#2b1a2e', V, [0.55, -0.15]), gasp_l: F.gasp(undefined, TE, [-0.4, 0.4]), wow_u: F.whoop('#2b1a2e', V, [0.05, -0.62]), whoop_l: F.whoop('#7a2408', AM, [-0.6, -0.2]), ninja_r: F.ninja(undefined, RD, [0.6, 0.1], 0.06), starry_l: F.starry(undefined, PK, [-0.55, -0.05]), whoop_u: F.whoop('#7a2408', AM, [-0.25, -0.7]),
  };
  for (const [n, d] of Object.entries(list)) {
    await pg.setContent(`<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="1000" height="1000" viewBox="0 0 1000 1000">${d}</svg></body>`);
    await pg.screenshot({ path: `${out}/${n}.png`, omitBackground: true });
  }
  await pg.setViewportSize({ width: 2000, height: 2000 });
  await pg.setContent(`<body style="margin:0;display:flex;flex-wrap:wrap;background:#e8b48c">${Object.keys(list).map((n, k) => `<div style="width:400px;height:400px;background:${['#f2c39c', '#c98a5e', '#f7d3b2', '#8a5636'][k % 4]}"><img width=400 src="data:image/png;base64,${fs.readFileSync(`${out}/${n}.png`).toString('base64')}"></div>`).join('')}</body>`);
  await pg.screenshot({ path: `${out}/sheet.png` });
  await b.close();
})();
