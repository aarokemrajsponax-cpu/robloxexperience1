{
// Steal a Luxe — mini playable engine. One room of the mansion, its treasures on pedestals, the
// room's security, and the getaway car. Drag (or WASD / arrows) to move, stand at a pedestal to
// lift what's on it, carry up to three, bank them at the car. LEVEL is set by each page.
const L = window.LEVEL;
const W = 540, H = 960;
const RAR = {
  Common: '#c8c8cd', Uncommon: '#6ed282', Rare: '#5aa0ff', Epic: '#be6eff',
  Legendary: '#ffbe3c', Exclusive: '#6effe1', Limited: '#ff4860'
};
const RANK = { Common: 1, Uncommon: 2, Rare: 3, Epic: 4, Legendary: 5, Exclusive: 6, Limited: 7 };
const cv = document.getElementById('stage');
const cx = cv.getContext('2d');
let dpr = 1, sc = 1, ox = 0, oy = 0, vw = 0, vh = 0;
function fit() {
  dpr = Math.min(2, window.devicePixelRatio || 1);
  vw = window.innerWidth; vh = window.innerHeight;
  cv.width = Math.round(vw * dpr); cv.height = Math.round(vh * dpr);
  cv.style.width = vw + 'px'; cv.style.height = vh + 'px';
  sc = Math.min(vw / W, vh / H);
  ox = (vw - W * sc) / 2; oy = (vh - H * sc) / 2;
}
const fitter = new ResizeObserver(fit);
fitter.observe(document.documentElement);
fit();

// ---------- helpers
let seed = 7;
const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const ease = t => 1 - Math.pow(1 - t, 3);
const fmt = n => Math.round(n).toLocaleString('en-US');
function rr(x, y, w, h, r) { cx.beginPath(); cx.roundRect(x, y, w, h, r); }
function hexA(hex, a) {
  const n = parseInt(hex.slice(1), 16);
  return `rgba(${n >> 16 & 255},${n >> 8 & 255},${n & 255},${a})`;
}
function glow(x, y, r, col, a) {
  const g = cx.createRadialGradient(x, y, 0, x, y, r);
  g.addColorStop(0, hexA(col, a)); g.addColorStop(1, hexA(col, 0));
  cx.fillStyle = g; cx.beginPath(); cx.arc(x, y, r, 0, 7); cx.fill();
}
function metal(x0, y0, x1, y1, a, b) {
  const g = cx.createLinearGradient(x0, y0, x1, y1);
  g.addColorStop(0, a); g.addColorStop(.45, '#fff8e0'); g.addColorStop(.55, a); g.addColorStop(1, b);
  return g;
}
const GOLD = () => metal(-20, -20, 20, 20, '#e8b84a', '#8a5a14');

// ---------- the treasures, drawn (centred on 0,0, about 44 px across)
function gem(col, s = 1) {
  cx.save(); cx.scale(s, s);
  const g = cx.createLinearGradient(-18, -18, 18, 18);
  g.addColorStop(0, '#ffffff'); g.addColorStop(.35, col); g.addColorStop(1, hexA(col, .55));
  cx.fillStyle = g;
  cx.beginPath(); cx.moveTo(-16, -6); cx.lineTo(-8, -16); cx.lineTo(8, -16); cx.lineTo(16, -6); cx.lineTo(0, 18); cx.closePath(); cx.fill();
  cx.strokeStyle = 'rgba(255,255,255,.75)'; cx.lineWidth = 1.2;
  cx.beginPath(); cx.moveTo(-16, -6); cx.lineTo(16, -6); cx.moveTo(-8, -16); cx.lineTo(-4, -6); cx.lineTo(0, 18); cx.lineTo(4, -6); cx.lineTo(8, -16); cx.stroke();
  cx.fillStyle = 'rgba(255,255,255,.85)'; cx.beginPath(); cx.moveTo(-6, -13); cx.lineTo(-2, -13); cx.lineTo(-5, -8); cx.fill();
  cx.restore();
}
const DRAW = {
  crown() {
    cx.fillStyle = GOLD();
    cx.beginPath(); cx.moveTo(-22, 12); cx.lineTo(-24, -10); cx.lineTo(-12, 0); cx.lineTo(0, -18); cx.lineTo(12, 0); cx.lineTo(24, -10); cx.lineTo(22, 12); cx.closePath(); cx.fill();
    rr(-22, 10, 44, 8, 3); cx.fill();
    gem('#ff3b5c', .42); cx.save(); cx.translate(-14, 4); gem('#4aa8ff', .3); cx.restore(); cx.save(); cx.translate(14, 4); gem('#38e0a0', .3); cx.restore();
    cx.save(); cx.translate(0, -20); gem('#6effe1', .38); cx.restore();
  },
  tiara() {
    cx.strokeStyle = GOLD(); cx.lineWidth = 4;
    cx.beginPath(); cx.arc(0, 26, 30, Math.PI * 1.15, Math.PI * 1.85); cx.stroke();
    cx.fillStyle = metal(-20, -20, 20, 20, '#e6ecf5', '#8a96a8');
    for (let i = -2; i <= 2; i++) {
      const a = Math.PI * 1.5 + i * .22, x = Math.cos(a) * 30, y = 26 + Math.sin(a) * 30;
      cx.beginPath(); cx.moveTo(x - 5, y + 2); cx.lineTo(x, y - (i === 0 ? 18 : 11)); cx.lineTo(x + 5, y + 2); cx.fill();
    }
    cx.save(); cx.translate(0, -12); gem('#b9f2ff', .45); cx.restore();
    cx.save(); cx.translate(-13, -5); gem('#ffbe3c', .26); cx.restore(); cx.save(); cx.translate(13, -5); gem('#ffbe3c', .26); cx.restore();
  },
  egg() {
    const g = cx.createRadialGradient(-6, -10, 2, 0, 0, 26);
    g.addColorStop(0, '#ffd9f0'); g.addColorStop(.5, '#d0306e'); g.addColorStop(1, '#5a0a2a');
    cx.fillStyle = g; cx.beginPath(); cx.ellipse(0, 0, 17, 22, 0, 0, 7); cx.fill();
    cx.strokeStyle = GOLD(); cx.lineWidth = 2.5;
    cx.beginPath(); cx.ellipse(0, 0, 17, 6, 0, 0, 7); cx.stroke();
    cx.beginPath(); cx.moveTo(0, -22); cx.lineTo(0, 22); cx.stroke();
    cx.fillStyle = '#fff6c8'; for (let i = 0; i < 6; i++) { const a = i / 6 * 6.28; cx.beginPath(); cx.arc(Math.cos(a) * 11, -9 + Math.sin(a) * 3, 1.6, 0, 7); cx.fill(); }
    cx.fillStyle = GOLD(); rr(-10, 21, 20, 6, 2); cx.fill();
  },
  bullion() {
    const bar = (x, y) => {
      cx.fillStyle = metal(x - 14, y - 6, x + 14, y + 6, '#f2c14e', '#94611a');
      cx.beginPath(); cx.moveTo(x - 14, y + 6); cx.lineTo(x - 10, y - 6); cx.lineTo(x + 10, y - 6); cx.lineTo(x + 14, y + 6); cx.closePath(); cx.fill();
      cx.strokeStyle = 'rgba(80,45,0,.45)'; cx.lineWidth = 1; cx.stroke();
    };
    bar(-14, 14); bar(14, 14); bar(0, 2); bar(-14, -10 + 12); bar(0, -10);
  },
  goldbar() {
    cx.fillStyle = metal(-20, -9, 20, 9, '#f2c14e', '#94611a');
    cx.beginPath(); cx.moveTo(-20, 9); cx.lineTo(-14, -9); cx.lineTo(14, -9); cx.lineTo(20, 9); cx.closePath(); cx.fill();
    cx.fillStyle = 'rgba(90,50,0,.5)'; cx.font = '700 8px Manrope,sans-serif'; cx.textAlign = 'center'; cx.fillText('999.9', 0, 3);
  },
  painting() {
    cx.fillStyle = GOLD(); rr(-24, -19, 48, 38, 3); cx.fill();
    const g = cx.createLinearGradient(0, -14, 0, 14); g.addColorStop(0, '#f6c890'); g.addColorStop(1, '#3b5a7a');
    cx.fillStyle = g; cx.fillRect(-18, -13, 36, 26);
    cx.fillStyle = '#24402c'; cx.beginPath(); cx.moveTo(-18, 13); cx.quadraticCurveTo(-4, -4, 18, 8); cx.lineTo(18, 13); cx.fill();
    cx.fillStyle = '#fff0c0'; cx.beginPath(); cx.arc(8, -5, 4, 0, 7); cx.fill();
  },
  ring() {
    cx.strokeStyle = GOLD(); cx.lineWidth = 5; cx.beginPath(); cx.arc(0, 8, 14, 0, 7); cx.stroke();
    cx.save(); cx.translate(0, -10); gem('#e8f8ff', .62); cx.restore();
  },
  signet() {
    cx.strokeStyle = GOLD(); cx.lineWidth = 6; cx.beginPath(); cx.arc(0, 8, 13, 0, 7); cx.stroke();
    cx.fillStyle = GOLD(); cx.beginPath(); cx.ellipse(0, -9, 12, 9, 0, 0, 7); cx.fill();
    cx.fillStyle = '#1a1206'; cx.beginPath(); cx.ellipse(0, -9, 8, 6, 0, 0, 7); cx.fill();
    cx.fillStyle = '#e8b84a'; cx.font = '700 10px Bodoni Moda,serif'; cx.textAlign = 'center'; cx.fillText('M', 0, -5.5);
  },
  sneaker(tint) {
    cx.fillStyle = '#f4f4f6'; rr(-24, 8, 48, 8, 4); cx.fill();
    const g = cx.createLinearGradient(0, -12, 0, 10); g.addColorStop(0, '#ffffff'); g.addColorStop(1, tint);
    cx.fillStyle = g;
    cx.beginPath(); cx.moveTo(-22, 9); cx.lineTo(-20, -6); cx.quadraticCurveTo(-12, -14, -4, -12); cx.lineTo(4, -2); cx.quadraticCurveTo(18, 0, 24, 9); cx.closePath(); cx.fill();
    cx.strokeStyle = 'rgba(0,0,0,.25)'; cx.lineWidth = 1.5;
    cx.beginPath(); cx.moveTo(-10, 6); cx.quadraticCurveTo(2, -2, 16, 6); cx.stroke();
    cx.strokeStyle = '#fff'; cx.lineWidth = 1.2; for (let i = 0; i < 3; i++) { cx.beginPath(); cx.moveTo(-8 + i * 4, -8 + i * 2); cx.lineTo(-4 + i * 4, -9 + i * 2); cx.stroke(); }
  },
  chain(tint) {
    cx.lineWidth = 3.4;
    for (let i = 0; i < 11; i++) {
      const a = Math.PI * .1 + i / 10 * Math.PI * .8, x = Math.cos(a) * 20, y = Math.sin(a) * 16 - 4;
      cx.strokeStyle = metal(x - 4, y - 4, x + 4, y + 4, tint, '#5a6070');
      cx.beginPath(); cx.ellipse(x, y, 4.2, 2.8, a + (i % 2 ? 0 : 1.57), 0, 7); cx.stroke();
    }
    cx.save(); cx.translate(0, 16); gem(tint, .42); cx.restore();
  },
  record() {
    const g = cx.createRadialGradient(-6, -6, 2, 0, 0, 22); g.addColorStop(0, '#ffffff'); g.addColorStop(.5, '#c8ced8'); g.addColorStop(1, '#7a808c');
    cx.fillStyle = g; cx.beginPath(); cx.arc(0, 0, 21, 0, 7); cx.fill();
    cx.strokeStyle = 'rgba(80,86,98,.35)'; cx.lineWidth = .8; for (let r = 9; r < 21; r += 2.5) { cx.beginPath(); cx.arc(0, 0, r, 0, 7); cx.stroke(); }
    cx.fillStyle = '#ff46b4'; cx.beginPath(); cx.arc(0, 0, 7, 0, 7); cx.fill(); cx.fillStyle = '#111'; cx.beginPath(); cx.arc(0, 0, 1.6, 0, 7); cx.fill();
  },
  arttoy() {
    cx.fillStyle = '#ffcf4a'; cx.beginPath(); cx.arc(0, -8, 12, 0, 7); cx.fill();
    cx.beginPath(); cx.arc(-10, -18, 5, 0, 7); cx.arc(10, -18, 5, 0, 7); cx.fill();
    rr(-11, 2, 22, 18, 8); cx.fill();
    cx.fillStyle = '#1a1a1a'; cx.font = '700 9px Manrope,sans-serif'; cx.textAlign = 'center'; cx.fillText('x  x', 0, -6);
    cx.fillStyle = '#ff46b4'; rr(-11, 8, 22, 4, 2); cx.fill();
  },
  headphones() {
    cx.strokeStyle = '#2b2b30'; cx.lineWidth = 5; cx.beginPath(); cx.arc(0, 2, 18, Math.PI, 0); cx.stroke();
    cx.fillStyle = metal(-20, 0, -8, 18, '#d8dde6', '#6a707c'); rr(-24, 0, 12, 20, 5); cx.fill(); rr(12, 0, 12, 20, 5); cx.fill();
  },
  deck() {
    cx.save(); cx.rotate(-.5);
    const g = cx.createLinearGradient(-26, 0, 26, 0); g.addColorStop(0, '#ff46b4'); g.addColorStop(1, '#5a3cff');
    cx.fillStyle = g; rr(-26, -7, 52, 14, 7); cx.fill();
    cx.fillStyle = '#fff'; cx.font = 'italic 700 8px Bodoni Moda,serif'; cx.textAlign = 'center'; cx.fillText('signed', 0, 3);
    cx.restore();
  },
  keyfob() {
    cx.fillStyle = '#121216'; rr(-13, -20, 26, 30, 9); cx.fill();
    cx.strokeStyle = 'rgba(255,255,255,.25)'; cx.lineWidth = 1; cx.stroke();
    cx.fillStyle = GOLD(); cx.beginPath(); cx.moveTo(0, -12); cx.lineTo(6, -6); cx.lineTo(0, 0); cx.lineTo(-6, -6); cx.fill();
    cx.fillStyle = metal(-3, 10, 3, 24, '#e6ecf5', '#8a96a8'); rr(-3, 9, 6, 16, 2); cx.fill();
  },
  rims() {
    cx.fillStyle = '#16181c'; cx.beginPath(); cx.arc(0, 0, 22, 0, 7); cx.fill();
    cx.strokeStyle = GOLD(); cx.lineWidth = 2.5; cx.beginPath(); cx.arc(0, 0, 20, 0, 7); cx.stroke();
    cx.strokeStyle = '#3a3e46'; cx.lineWidth = 4.5; for (let i = 0; i < 5; i++) { const a = i / 5 * 6.28; cx.beginPath(); cx.moveTo(Math.cos(a) * 5, Math.sin(a) * 5); cx.lineTo(Math.cos(a) * 18, Math.sin(a) * 18); cx.stroke(); }
    cx.fillStyle = '#50dcff'; cx.beginPath(); cx.arc(0, 0, 4, 0, 7); cx.fill();
  },
  chrono() {
    cx.fillStyle = metal(-6, -26, 6, 26, '#e6ecf5', '#8a96a8'); rr(-7, -26, 14, 52, 4); cx.fill();
    cx.fillStyle = metal(-16, -16, 16, 16, '#f4f8ff', '#9aa6ba'); cx.beginPath(); cx.arc(0, 0, 16, 0, 7); cx.fill();
    cx.fillStyle = '#0f1722'; cx.beginPath(); cx.arc(0, 0, 12, 0, 7); cx.fill();
    cx.fillStyle = '#fff'; for (let i = 0; i < 12; i++) { const a = i / 12 * 6.28; cx.beginPath(); cx.arc(Math.cos(a) * 14, Math.sin(a) * 14, 1.1, 0, 7); cx.fill(); }
    cx.strokeStyle = '#50dcff'; cx.lineWidth = 1.6; cx.beginPath(); cx.moveTo(0, 0); cx.lineTo(0, -9); cx.moveTo(0, 0); cx.lineTo(6, 3); cx.stroke();
  },
  helmet() {
    const g = cx.createLinearGradient(-20, -20, 20, 20); g.addColorStop(0, '#ffffff'); g.addColorStop(1, '#c81e3a');
    cx.fillStyle = g; cx.beginPath(); cx.arc(0, 0, 20, 0, 7); cx.fill();
    cx.fillStyle = '#10141c'; cx.beginPath(); cx.ellipse(5, 2, 13, 8, 0, 0, 7); cx.fill();
    cx.fillStyle = 'rgba(120,200,255,.5)'; cx.beginPath(); cx.ellipse(8, 0, 6, 3, 0, 0, 7); cx.fill();
  },
  duffel() {
    cx.fillStyle = '#1c1c22'; rr(-24, -10, 48, 26, 10); cx.fill();
    cx.strokeStyle = GOLD(); cx.lineWidth = 2; cx.beginPath(); cx.moveTo(-22, -6); cx.lineTo(22, -6); cx.stroke();
    cx.strokeStyle = '#2c2c34'; cx.lineWidth = 3; cx.beginPath(); cx.arc(0, -10, 12, Math.PI, 0); cx.stroke();
    cx.fillStyle = '#7fcf8a'; for (let i = 0; i < 4; i++) { cx.save(); cx.translate(-14 + i * 9, -12); cx.rotate(-.3 + i * .2); cx.fillRect(-4, -6, 8, 10); cx.restore(); }
  },
  cufflinks() {
    for (const s of [-1, 1]) { cx.save(); cx.translate(s * 10, 0); cx.fillStyle = GOLD(); cx.beginPath(); cx.arc(0, 0, 9, 0, 7); cx.fill(); cx.save(); cx.translate(0, 1); gem('#7fd0ff', .34); cx.restore(); cx.restore(); }
  },
  perfume() {
    const g = cx.createLinearGradient(-14, 0, 14, 0); g.addColorStop(0, 'rgba(255,200,240,.9)'); g.addColorStop(.5, 'rgba(255,255,255,.95)'); g.addColorStop(1, 'rgba(210,120,220,.9)');
    cx.fillStyle = g; cx.beginPath(); cx.moveTo(-14, 18); cx.lineTo(-16, -2); cx.lineTo(0, -10); cx.lineTo(16, -2); cx.lineTo(14, 18); cx.closePath(); cx.fill();
    cx.fillStyle = GOLD(); rr(-5, -18, 10, 8, 2); cx.fill();
    cx.fillStyle = 'rgba(210,120,220,.55)'; cx.fillRect(-11, 6, 22, 9);
  },
  brooch() {
    cx.fillStyle = GOLD(); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.28; cx.beginPath(); cx.arc(Math.cos(a) * 16, Math.sin(a) * 16, 5, 0, 7); cx.fill(); }
    cx.beginPath(); cx.arc(0, 0, 16, 0, 7); cx.fill();
    cx.save(); cx.translate(0, -2); gem('#2f6bff', .7); cx.restore();
  },
  jewelbox() {
    cx.fillStyle = '#3a0f3e'; rr(-24, -6, 48, 26, 5); cx.fill();
    cx.fillStyle = GOLD(); rr(-24, -6, 48, 4, 2); cx.fill(); rr(-4, 4, 8, 7, 2); cx.fill();
    cx.fillStyle = '#4c1450'; cx.beginPath(); cx.moveTo(-24, -6); cx.lineTo(-20, -24); cx.lineTo(20, -24); cx.lineTo(24, -6); cx.fill();
    cx.save(); cx.translate(-9, -11); gem('#ff4f8a', .34); cx.restore(); cx.save(); cx.translate(8, -12); gem('#6effe1', .34); cx.restore();
    cx.fillStyle = '#f4efe6'; for (let i = 0; i < 5; i++) { cx.beginPath(); cx.arc(-14 + i * 7, -5, 2.2, 0, 7); cx.fill(); }
  },
  pearls() {
    for (let i = 0; i < 16; i++) { const a = i / 16 * 6.28, x = Math.cos(a) * 17, y = Math.sin(a) * 13; const g = cx.createRadialGradient(x - 1, y - 1, .5, x, y, 4); g.addColorStop(0, '#fff'); g.addColorStop(1, '#c8c0b4'); cx.fillStyle = g; cx.beginPath(); cx.arc(x, y, 3.6, 0, 7); cx.fill(); }
  }
};
function drawItem(it, x, y, s = 1, t = 0) {
  cx.save(); cx.translate(x, y); cx.scale(s, s);
  cx.rotate(Math.sin(t * 1.7 + x) * .05);
  (DRAW[it.look] || DRAW.ring)(it.tint || RAR[it.rarity]);
  cx.restore();
}

// ---------- the room (drawn once)
const ROOM = { x: 26, y: 132, w: 488, h: 640 };
const DOOR = { x: 270, w: 110 };
const PAD = { x: 270, y: 836, w: 150, h: 46 };
const CAR = { x: 270, y: 900 };
const floor = document.createElement('canvas');
function buildFloor() {
  floor.width = W * 2; floor.height = H * 2;
  const f = floor.getContext('2d'); f.scale(2, 2);
  const P = L.palette;
  // the driveway outside: wet stone, lamps
  const d = f.createLinearGradient(0, 780, 0, H); d.addColorStop(0, '#15161a'); d.addColorStop(1, '#0a0a0c');
  f.fillStyle = d; f.fillRect(0, 760, W, H - 760);
  f.strokeStyle = 'rgba(255,255,255,.05)'; f.lineWidth = 1;
  for (let x = -40; x < W + 40; x += 36) { f.beginPath(); f.moveTo(x, 790); f.lineTo(x + 30, H); f.stroke(); }
  // the floor: marble tiles set on the diagonal, veined
  f.save(); f.beginPath(); f.rect(ROOM.x, ROOM.y, ROOM.w, ROOM.h); f.clip();
  const T = 54;
  for (let gy = -2; gy < 16; gy++) for (let gx = -2; gx < 14; gx++) {
    const cxp = ROOM.x + gx * T + (gy % 2 ? T / 2 : 0), cyp = ROOM.y + gy * T / 2;
    f.fillStyle = (gx + gy) % 2 ? P.tileA : P.tileB;
    f.beginPath(); f.moveTo(cxp, cyp - T / 2); f.lineTo(cxp + T / 2, cyp); f.lineTo(cxp, cyp + T / 2); f.lineTo(cxp - T / 2, cyp); f.closePath(); f.fill();
  }
  f.strokeStyle = P.vein; f.lineWidth = .8;
  seed = 11;
  for (let i = 0; i < 26; i++) { let x = ROOM.x + rnd() * ROOM.w, y = ROOM.y + rnd() * ROOM.h; f.beginPath(); f.moveTo(x, y); for (let k = 0; k < 5; k++) { x += (rnd() - .5) * 60; y += rnd() * 34; f.lineTo(x, y); } f.stroke(); }
  // a long rug down the middle, with a border
  f.fillStyle = P.rug; f.fillRect(200, ROOM.y + 40, 140, ROOM.h - 40);
  f.strokeStyle = P.trim; f.lineWidth = 2; f.strokeRect(208, ROOM.y + 48, 124, ROOM.h - 56);
  f.setLineDash([4, 6]); f.strokeRect(216, ROOM.y + 56, 108, ROOM.h - 72); f.setLineDash([]);
  // the polish: a soft sheen across the floor
  const sh = f.createLinearGradient(ROOM.x, ROOM.y, ROOM.x + ROOM.w, ROOM.y + ROOM.h);
  sh.addColorStop(0, 'rgba(255,255,255,.07)'); sh.addColorStop(.5, 'rgba(255,255,255,0)'); sh.addColorStop(1, 'rgba(255,255,255,.04)');
  f.fillStyle = sh; f.fillRect(ROOM.x, ROOM.y, ROOM.w, ROOM.h);
  f.restore();
  // walls with a gilt trim, the doorway to the drive
  f.fillStyle = P.wall;
  f.fillRect(ROOM.x - 14, ROOM.y - 14, ROOM.w + 28, 14);
  f.fillRect(ROOM.x - 14, ROOM.y, 14, ROOM.h + 14); f.fillRect(ROOM.x + ROOM.w, ROOM.y, 14, ROOM.h + 14);
  f.fillRect(ROOM.x - 14, ROOM.y + ROOM.h, DOOR.x - DOOR.w / 2 - ROOM.x + 14, 14);
  f.fillRect(DOOR.x + DOOR.w / 2, ROOM.y + ROOM.h, ROOM.x + ROOM.w - DOOR.x - DOOR.w / 2 + 14, 14);
  f.strokeStyle = P.trim; f.lineWidth = 2;
  f.strokeRect(ROOM.x - 1, ROOM.y - 1, ROOM.w + 2, ROOM.h + 2);
  // columns
  for (const [x, y] of [[ROOM.x + 30, ROOM.y + 30], [ROOM.x + ROOM.w - 30, ROOM.y + 30], [ROOM.x + 30, ROOM.y + ROOM.h - 30], [ROOM.x + ROOM.w - 30, ROOM.y + ROOM.h - 30]]) {
    const g = f.createRadialGradient(x - 5, y - 5, 2, x, y, 16); g.addColorStop(0, '#fff8ea'); g.addColorStop(1, P.wall);
    f.fillStyle = 'rgba(0,0,0,.35)'; f.beginPath(); f.arc(x + 4, y + 5, 16, 0, 7); f.fill();
    f.fillStyle = g; f.beginPath(); f.arc(x, y, 15, 0, 7); f.fill();
    f.strokeStyle = P.trim; f.beginPath(); f.arc(x, y, 15, 0, 7); f.stroke();
  }
  // the bank pad by the car
  f.fillStyle = 'rgba(255,214,120,.08)'; f.beginPath(); f.roundRect(PAD.x - PAD.w / 2, PAD.y - PAD.h / 2, PAD.w, PAD.h, 12); f.fill();
  if (L.extra) L.extra(f, P);
}

// ---------- state
const S = {
  phase: 'title', t: 0, left: L.seconds, gilt: 0, shown: 0, bag: [], best: null, banked: 0,
  p: { x: 270, y: 740, dir: -Math.PI / 2, vx: 0, vy: 0, safe: 0 },
  peds: [], hz: [], fx: [], floats: [], shake: 0, flash: 0, flashCol: '#ff3050',
  steal: null, banner: null, bankQ: [], bankT: 0, finale: 0, noise: 0, rays: 0, bump: 0
};
function reset() {
  S.phase = 'play'; S.t = 0; S.left = L.seconds; S.gilt = 0; S.shown = 0; S.bag = []; S.best = null; S.banked = 0;
  S.p = { x: 270, y: 740, dir: -Math.PI / 2, vx: 0, vy: 0, safe: 0 };
  S.peds = L.items.map(it => ({ ...it, has: true, hold: 0, ret: null }));
  S.hz = L.hazards.map(h => ({ ...h, t: h.phase || 0 }));
  S.fx = []; S.floats = []; S.steal = null; S.banner = null; S.bankQ = []; S.finale = 0; S.noise = 0; S.rays = 0; S.bump = 0;
}

// ---------- input: drag anywhere for a joystick, or the keyboard
const keys = {};
let stick = null;
addEventListener('keydown', e => { keys[e.key.toLowerCase()] = true; wake(); if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', ' '].includes(e.key.toLowerCase())) e.preventDefault(); if ((e.key === 'Enter' || e.key === ' ') && S.phase !== 'play') start(); });
addEventListener('keyup', e => { keys[e.key.toLowerCase()] = false; });
function toStage(e) { return { x: (e.clientX - ox) / sc, y: (e.clientY - oy) / sc }; }
cv.addEventListener('pointerdown', e => {
  wake();
  const q = toStage(e);
  if (q.x > W - 64 && q.y < 64) { muted = !muted; return; }
  if (S.phase !== 'play') { if (S.phase === 'title' || S.finale > 2.2) start(); return; }
  stick = { id: e.pointerId, x: q.x, y: q.y, dx: 0, dy: 0 };
  cv.setPointerCapture(e.pointerId);
});
cv.addEventListener('pointermove', e => { if (stick && e.pointerId === stick.id) { const q = toStage(e); stick.dx = q.x - stick.x; stick.dy = q.y - stick.y; } });
const lift = e => { if (stick && e.pointerId === stick.id) stick = null; };
cv.addEventListener('pointerup', lift); cv.addEventListener('pointercancel', lift);
function start() { reset(); }

// ---------- sound (made here, after the first touch)
let ac = null, muted = false;
function wake() { if (!ac) { try { ac = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { ac = null; } } else if (ac.state === 'suspended') ac.resume(); }
function tone(f, d, type = 'sine', v = .12, when = 0) {
  if (!ac || muted) return;
  const t0 = ac.currentTime + when, o = ac.createOscillator(), g = ac.createGain();
  o.type = type; o.frequency.setValueAtTime(f, t0);
  g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(v, t0 + .01); g.gain.exponentialRampToValueAtTime(.0001, t0 + d);
  o.connect(g).connect(ac.destination); o.start(t0); o.stop(t0 + d + .05);
}
function sGrab(r) { const base = 520 + RANK[r] * 60; [0, 4, 7, 12].forEach((k, i) => tone(base * Math.pow(2, k / 12), .5, 'triangle', .09, i * .06)); if (RANK[r] >= 5) tone(base / 2, 1.2, 'sine', .08); }
function sCoin(i) { tone(1800 + i * 90, .18, 'square', .03); tone(2700 + i * 120, .12, 'sine', .05, .02); }
function sBank() { [523, 659, 784, 1047, 1319].forEach((f, i) => tone(f, 1.6, 'triangle', .07, i * .07)); }
function sCaught() { tone(220, .35, 'sawtooth', .06); tone(165, .5, 'sawtooth', .05, .12); }

// ---------- effects
function burst(x, y, col, n, speed = 180, kind = 'spark') {
  for (let i = 0; i < n && S.fx.length < 500; i++) {
    const a = rnd() * 6.28, v = speed * (.3 + rnd());
    S.fx.push({ kind, x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - (kind === 'coin' ? 220 : 40), life: 0, max: .7 + rnd() * .7, col, r: kind === 'coin' ? 5 + rnd() * 3 : 1.5 + rnd() * 2.5, spin: rnd() * 6 });
  }
}
function floatText(x, y, text, col, size = 26) { S.floats.push({ x, y, text, col, size, life: 0 }); }

// ---------- the hazards
function segDist(px, py, x1, y1, x2, y2) {
  const dx = x2 - x1, dy = y2 - y1, l = dx * dx + dy * dy, t = l ? clamp(((px - x1) * dx + (py - y1) * dy) / l, 0, 1) : 0;
  return Math.hypot(px - (x1 + t * dx), py - (y1 + t * dy));
}
function hazardStep(h, dt) {
  h.t += dt;
  if (h.type === 'guard') {
    const pts = h.path, seg = h.t * h.speed;
    let total = 0; const lens = pts.map((p, i) => { const q = pts[(i + 1) % pts.length]; const l = Math.hypot(q[0] - p[0], q[1] - p[1]); total += l; return l; });
    let d = seg % total, i = 0; while (d > lens[i]) { d -= lens[i]; i++; }
    const a = pts[i], b = pts[(i + 1) % pts.length], k = d / lens[i];
    h.x = lerp(a[0], b[0], k); h.y = lerp(a[1], b[1], k);
    const want = Math.atan2(b[1] - a[1], b[0] - a[0]) + Math.sin(h.t * 2.2) * .35;
    h.dir = h.dir === undefined ? want : h.dir + Math.atan2(Math.sin(want - h.dir), Math.cos(want - h.dir)) * Math.min(1, dt * 6);
  } else if (h.type === 'drone') {
    h.x = h.cx + Math.cos(h.t * h.speed) * h.rx; h.y = h.cy + Math.sin(h.t * h.speed * 1.3) * h.ry;
  } else if (h.type === 'laser') {
    h.on = ((h.t % h.period) / h.period) < h.duty;
  }
}
function sees(h, p) {
  if (h.type === 'guard') {
    const dx = p.x - h.x, dy = p.y - h.y, d = Math.hypot(dx, dy);
    if (d > h.reach) return false;
    const a = Math.atan2(dy, dx), diff = Math.abs(Math.atan2(Math.sin(a - h.dir), Math.cos(a - h.dir)));
    return diff < h.cone / 2 || d < 26;
  }
  if (h.type === 'drone') return Math.hypot(p.x - h.x, p.y - h.y) < h.r;
  if (h.type === 'laser') return h.on && segDist(p.x, p.y, h.a[0], h.a[1], h.b[0], h.b[1]) < 14;
  return false;
}
function caught(why) {
  sCaught();
  S.flash = 1; S.flashCol = '#ff3050'; S.shake = .5;
  for (const it of S.bag) { const ped = S.peds.find(q => q.id === it.id); ped.ret = { x: S.p.x, y: S.p.y, t: 0 }; }
  S.bag = [];
  S.banner = { title: why, line: 'The loot goes back on its pedestal. Try again.', col: '#ff3050', t: 0, dur: 2 };
  S.p.x = 270; S.p.y = 740; S.p.safe = 1.6; S.noise = 0;
}

// ---------- the step
function step(dt) {
  S.t += dt;
  if (S.flash > 0) S.flash = Math.max(0, S.flash - dt * 1.6);
  if (S.shake > 0) S.shake = Math.max(0, S.shake - dt);
  S.rays = S.bankQ.length ? Math.min(1, S.rays + dt * 3) : Math.max(0, S.rays - dt * .8);
  S.bump = Math.max(0, S.bump - dt * 4);
  for (const f of S.fx) { f.life += dt; f.x += f.vx * dt; f.y += f.vy * dt; f.vy += (f.kind === 'coin' ? 620 : 120) * dt; f.vx *= .985; f.spin += dt * 8; }
  S.fx = S.fx.filter(f => f.life < f.max);
  for (const f of S.floats) { f.life += dt; f.y -= 46 * dt; }
  S.floats = S.floats.filter(f => f.life < 1.4);
  S.shown = lerp(S.shown, S.gilt, Math.min(1, dt * 6)); if (Math.abs(S.shown - S.gilt) < 1) S.shown = S.gilt;
  if (S.steal) { S.steal.t += dt; if (S.steal.t > 1.5) S.steal = null; }
  if (S.banner) { S.banner.t += dt; if (S.banner.t > S.banner.dur) S.banner = null; }
  for (const q of S.peds) if (q.ret) { q.ret.t += dt * 1.6; if (q.ret.t >= 1) { q.ret = null; q.has = true; } }
  if (S.phase === 'title') { for (const h of S.hz) hazardStep(h, dt); return; }
  if (S.phase === 'end') { S.finale += dt; if (rnd() < .3) burst(rnd() * W, -10, '#ffd36a', 2, 60, 'flake'); return; }
  S.left -= dt;
  // moving
  let mx = 0, my = 0;
  if (keys.arrowleft || keys.a) mx -= 1; if (keys.arrowright || keys.d) mx += 1;
  if (keys.arrowup || keys.w) my -= 1; if (keys.arrowdown || keys.s) my += 1;
  if (stick) { const m = Math.hypot(stick.dx, stick.dy); if (m > 6) { mx = stick.dx / Math.max(m, 40); my = stick.dy / Math.max(m, 40); } }
  const m = Math.hypot(mx, my); if (m > 1) { mx /= m; my /= m; }
  const speed = 210 * (1 - S.bag.length * .07);
  const p = S.p;
  p.vx = lerp(p.vx, mx * speed, Math.min(1, dt * 12)); p.vy = lerp(p.vy, my * speed, Math.min(1, dt * 12));
  p.x += p.vx * dt; p.y += p.vy * dt;
  if (Math.hypot(p.vx, p.vy) > 20) p.dir = Math.atan2(p.vy, p.vx);
  // the walls (the doorway lets you out to the drive)
  const inDoor = Math.abs(p.x - DOOR.x) < DOOR.w / 2 - 14;
  p.x = clamp(p.x, ROOM.x + 16, ROOM.x + ROOM.w - 16);
  if (p.y > ROOM.y + ROOM.h - 16 && !inDoor && p.y < ROOM.y + ROOM.h + 20) p.y = ROOM.y + ROOM.h - 16;
  if (p.y > ROOM.y + ROOM.h + 4) p.x = clamp(p.x, 40, W - 40);
  p.y = clamp(p.y, ROOM.y + 16, CAR.y - 44);
  if (p.y > ROOM.y + ROOM.h && p.y < ROOM.y + ROOM.h + 14 && !inDoor) p.y = ROOM.y + ROOM.h - 16;
  for (const q of S.peds) { const dx = p.x - q.x, dy = p.y - q.y, d = Math.hypot(dx, dy); if (d < 34 && d > 0) { p.x = q.x + dx / d * 34; p.y = q.y + dy / d * 34; } }
  if (p.safe > 0) p.safe -= dt;
  // lifting
  for (const q of S.peds) {
    const near = q.has && Math.hypot(p.x - q.x, p.y - q.y) < 58 && S.bag.length < 3;
    q.hold = near ? q.hold + dt / .5 : Math.max(0, q.hold - dt * 3);
    if (q.hold >= 1) {
      q.hold = 0; q.has = false; S.bag.push(q);
      S.steal = { it: q, t: 0 };
      burst(q.x, q.y - 20, RAR[q.rarity], 34 + RANK[q.rarity] * 6, 220);
      sGrab(q.rarity);
      if (RANK[q.rarity] >= 5) S.shake = .35;
    }
  }
  // security
  for (const h of S.hz) {
    hazardStep(h, dt);
    if (p.safe <= 0 && S.bag.length && h.type !== 'sleeper' && sees(h, p)) caught(h.catch || 'Caught!');
  }
  const bed = S.hz.find(h => h.type === 'sleeper');
  if (bed) {
    const near = Math.hypot(p.x - bed.x, p.y - bed.y) < bed.r;
    const moving = Math.hypot(p.vx, p.vy) > 40;
    S.noise = clamp(S.noise + (near && moving ? (S.bag.length ? .34 : .16) * (Math.hypot(p.vx, p.vy) / 210) * dt * 1.6 : -dt * .22), 0, 1);
    if (S.noise >= 1 && p.safe <= 0) { if (S.bag.length) caught("He's awake!"); else { S.noise = .6; } }
  }
  // banking
  const onPad = Math.abs(p.x - PAD.x) < PAD.w / 2 + 6 && Math.abs(p.y - PAD.y) < PAD.h / 2 + 18;
  if (onPad && S.bag.length && !S.bankQ.length) {
    S.bankQ = S.bag.map((it, i) => ({ it, t: -i * .32, x0: p.x, y0: p.y - 30, done: false }));
    S.bag = [];
  }
  for (const b of S.bankQ) {
    b.t += dt;
    if (b.t >= .55 && !b.done) {
      b.done = true;
      S.gilt += b.it.worth; S.banked++;
      if (!S.best || b.it.worth > S.best.worth) S.best = b.it;
      burst(CAR.x - 70, CAR.y - 4, '#ffd36a', 26, 240, 'coin');
      burst(CAR.x - 70, CAR.y - 4, RAR[b.it.rarity], 22, 200);
      floatText(CAR.x - 40, CAR.y - 60, '+' + fmt(b.it.worth), '#ffd36a', 40);
      S.bump = 1;
      burst(CAR.x - 30, CAR.y - 40, '#fff2c8', 18, 140, 'flake');
      S.fx.push({ kind: 'ring', x: CAR.x - 70, y: CAR.y - 4, life: 0, max: .7, col: RAR[b.it.rarity], r: 0, vx: 0, vy: 0, spin: 0 });
      for (let i = 0; i < 6; i++) setTimeout(() => sCoin(i), i * 45);
      S.flash = .55; S.flashCol = '#ffd36a';
    }
  }
  if (S.bankQ.length && S.bankQ.every(b => b.done && b.t > 1)) {
    const n = S.bankQ.length; S.bankQ = [];
    sBank();
    S.banner = { title: n > 1 ? 'Haul banked' : 'Banked', line: fmt(S.gilt) + ' Gilt so far', col: '#ffd36a', t: 0, dur: 1.8, gold: true };
    burst(CAR.x, CAR.y - 30, '#ffd36a', 60, 320, 'flake');
  }
  if (S.left <= 0 || (S.peds.every(q => !q.has && !q.ret) && !S.bag.length && !S.bankQ.length)) {
    S.phase = 'end'; S.finale = 0; sBank();
    try { const b = +localStorage.getItem('luxe-best-' + L.key) || 0; if (S.gilt > b) localStorage.setItem('luxe-best-' + L.key, S.gilt); S.bestEver = Math.max(b, S.gilt); } catch (e) { S.bestEver = S.gilt; }
  }
}

// ---------- drawing
function drawCar(t) {
  const P = L.palette, x = CAR.x, y = CAR.y;
  // banking: gold rays turn behind the car, and it settles on its springs with each piece
  if (S.rays > 0) {
    cx.save(); cx.translate(x - 30, y); cx.rotate(t * .5);
    cx.globalCompositeOperation = 'lighter';
    for (let i = 0; i < 14; i++) {
      cx.rotate(Math.PI * 2 / 14);
      const g = cx.createLinearGradient(0, 0, 0, -360); g.addColorStop(0, `rgba(255,214,106,${.32 * S.rays})`); g.addColorStop(1, 'rgba(255,214,106,0)');
      cx.fillStyle = g; cx.beginPath(); cx.moveTo(0, 0); cx.lineTo(-26, -360); cx.lineTo(26, -360); cx.closePath(); cx.fill();
    }
    cx.restore();
  }
  const bounce = 1 + S.bump * .06;
  cx.save(); cx.translate(x, y); cx.scale(bounce, 2 - bounce);
  glow(0, 6, 150, P.accent, .16 + (S.flash > 0 && S.flashCol === '#ffd36a' ? S.flash * .4 : 0));
  cx.fillStyle = 'rgba(0,0,0,.5)'; cx.beginPath(); cx.ellipse(4, 26, 116, 22, 0, 0, 7); cx.fill();
  // underglow
  glow(0, 20, 120, L.carGlow || P.accent, .35);
  // wheels, peeking out from under the body
  cx.fillStyle = '#050506';
  for (const wx of [-70, 66]) for (const s2 of [-1, 1]) { rr(wx - 18, s2 * 30 - 7, 36, 14, 5); cx.fill(); }
  cx.fillStyle = '#c8ced8';
  for (const wx of [-70, 66]) for (const s2 of [-1, 1]) { rr(wx - 12, s2 * 34 - 2, 24, 4, 2); cx.fill(); }
  const g = cx.createLinearGradient(0, -32, 0, 32); g.addColorStop(0, L.carTop || '#3a3e48'); g.addColorStop(.5, L.carBody || '#0c0d10'); g.addColorStop(1, '#000');
  cx.fillStyle = g; rr(-112, -30, 224, 60, 28); cx.fill();
  cx.strokeStyle = hexA(P.accent, .8); cx.lineWidth = 1.5; cx.stroke();
  // chrome sills, a gilt pinstripe, the bonnet's lines and its ornament, the mirrors
  cx.strokeStyle = 'rgba(220,226,236,.55)'; cx.lineWidth = 1.2; rr(-104, -24, 208, 48, 22); cx.stroke();
  cx.strokeStyle = 'rgba(232,184,74,.85)'; cx.lineWidth = 1; cx.beginPath(); cx.moveTo(-96, 0); cx.lineTo(-52, 0); cx.moveTo(52, 0); cx.lineTo(100, 0); cx.stroke();
  cx.strokeStyle = 'rgba(255,255,255,.12)'; cx.beginPath(); cx.moveTo(56, -16); cx.quadraticCurveTo(84, -10, 104, -12); cx.moveTo(56, 16); cx.quadraticCurveTo(84, 10, 104, 12); cx.stroke();
  cx.fillStyle = GOLD(); cx.beginPath(); cx.moveTo(106, 0); cx.lineTo(98, -4); cx.lineTo(98, 4); cx.closePath(); cx.fill();
  cx.fillStyle = L.carBody || '#0c0d10'; for (const s2 of [-1, 1]) { rr(36, s2 * 34 - 4, 10, 8, 3); cx.fill(); }
  // glass
  cx.fillStyle = 'rgba(140,170,210,.35)'; rr(-46, -22, 92, 44, 16); cx.fill();
  cx.fillStyle = 'rgba(255,255,255,.18)'; rr(-40, -20, 30, 40, 10); cx.fill();
  // a glint running along the body
  const k = ((t * .35) % 1) * 300 - 150;
  const sh = cx.createLinearGradient(k - 30, 0, k + 30, 0); sh.addColorStop(0, 'rgba(255,255,255,0)'); sh.addColorStop(.5, 'rgba(255,255,255,.28)'); sh.addColorStop(1, 'rgba(255,255,255,0)');
  cx.fillStyle = sh; rr(-112, -30, 224, 60, 28); cx.fill();
  // headlights (right) and the open boot (left)
  for (const s of [-1, 1]) { glow(112, s * 18, 46, '#fff6d8', .55); cx.fillStyle = '#fffbe8'; rr(100, s * 18 - 5, 12, 10, 4); cx.fill(); }
  for (const s of [-1, 1]) { cx.fillStyle = '#ff2a40'; rr(-112, s * 18 - 4, 7, 8, 3); cx.fill(); }
  const open = S.bankQ.length ? 1 : 0;
  cx.fillStyle = hexA('#ffd36a', .2 + open * .5); rr(-100, -18, 40, 36, 10); cx.fill();
  if (open || S.rays > 0) glow(-80, 0, 70, '#ffd36a', .5 * Math.max(open, S.rays));
  cx.restore();
}
function drawPlayer(t) {
  const p = S.p;
  if (p.safe > 0 && Math.floor(t * 12) % 2) return;
  cx.save(); cx.translate(p.x, p.y);
  cx.fillStyle = 'rgba(0,0,0,.4)'; cx.beginPath(); cx.ellipse(3, 8, 18, 9, 0, 0, 7); cx.fill();
  cx.rotate(p.dir + Math.PI / 2);
  const bob = Math.sin(t * 14) * Math.min(1, Math.hypot(p.vx, p.vy) / 120) * 2;
  // the loot sack on his back grows with the haul
  if (S.bag.length) { cx.fillStyle = '#5a4630'; cx.beginPath(); cx.ellipse(0, 12, 9 + S.bag.length * 3, 8 + S.bag.length * 2, 0, 0, 7); cx.fill(); cx.strokeStyle = '#d8b46a'; cx.lineWidth = 1.5; cx.stroke(); }
  cx.fillStyle = '#121418'; cx.beginPath(); cx.ellipse(0, bob, 15, 11, 0, 0, 7); cx.fill();
  cx.fillStyle = '#f2ece2'; cx.beginPath(); cx.moveTo(-4, -9 + bob); cx.lineTo(0, -2 + bob); cx.lineTo(4, -9 + bob); cx.fill();
  cx.fillStyle = L.palette.accent; cx.fillRect(-1.5, -6 + bob, 3, 5);
  cx.fillStyle = '#e8b892'; cx.beginPath(); cx.arc(0, -4 + bob, 7.5, 0, 7); cx.fill();
  cx.fillStyle = '#16120e'; cx.beginPath(); cx.arc(0, -2 + bob, 7.6, Math.PI * .05, Math.PI * .95); cx.fill();
  cx.restore();
  // what he carries floats over his head
  S.bag.forEach((it, i) => { const a = t * 2 + i * 2.1; glow(p.x + Math.cos(a) * 18, p.y - 44 + Math.sin(a) * 5, 24, RAR[it.rarity], .35); drawItem(it, p.x + Math.cos(a) * 18, p.y - 44 + Math.sin(a) * 5, .46, t); });
}
function drawHazard(h, t) {
  if (h.type === 'guard') {
    const g = cx.createRadialGradient(h.x, h.y, 10, h.x, h.y, h.reach);
    g.addColorStop(0, 'rgba(255,60,80,.38)'); g.addColorStop(1, 'rgba(255,60,80,0)');
    cx.fillStyle = g; cx.beginPath(); cx.moveTo(h.x, h.y); cx.arc(h.x, h.y, h.reach, h.dir - h.cone / 2, h.dir + h.cone / 2); cx.closePath(); cx.fill();
    cx.strokeStyle = 'rgba(255,90,110,.6)'; cx.lineWidth = 1; cx.stroke();
    cx.save(); cx.translate(h.x, h.y); cx.rotate(h.dir + Math.PI / 2);
    cx.fillStyle = 'rgba(0,0,0,.4)'; cx.beginPath(); cx.ellipse(3, 8, 17, 9, 0, 0, 7); cx.fill();
    cx.fillStyle = '#1d2433'; cx.beginPath(); cx.ellipse(0, 0, 16, 11, 0, 0, 7); cx.fill();
    cx.fillStyle = '#c9a24a'; cx.fillRect(-12, -2, 3, 3); cx.fillRect(9, -2, 3, 3);
    cx.fillStyle = '#d8a882'; cx.beginPath(); cx.arc(0, -3, 7, 0, 7); cx.fill();
    cx.fillStyle = '#0d1018'; cx.beginPath(); cx.arc(0, -4, 7.4, Math.PI, 0); cx.fill();
    cx.restore();
  } else if (h.type === 'drone') {
    glow(h.x, h.y, h.r, '#50dcff', .32);
    cx.strokeStyle = 'rgba(80,220,255,.6)'; cx.setLineDash([5, 5]); cx.beginPath(); cx.arc(h.x, h.y, h.r, 0, 7); cx.stroke(); cx.setLineDash([]);
    cx.save(); cx.translate(h.x, h.y - 30);
    cx.fillStyle = 'rgba(0,0,0,.35)'; cx.beginPath(); cx.ellipse(0, 30, 16, 6, 0, 0, 7); cx.fill();
    cx.fillStyle = '#20242c'; rr(-10, -6, 20, 12, 4); cx.fill();
    cx.strokeStyle = '#8a96a8'; cx.lineWidth = 2;
    for (const [a, b] of [[-16, -10], [16, -10], [-16, 10], [16, 10]]) { cx.beginPath(); cx.moveTo(0, 0); cx.lineTo(a, b); cx.stroke(); cx.beginPath(); cx.ellipse(a, b, 8, 2, t * 30, 0, 7); cx.stroke(); }
    cx.fillStyle = '#ff3050'; cx.beginPath(); cx.arc(0, 0, 2.5, 0, 7); cx.fill();
    cx.restore();
  } else if (h.type === 'laser') {
    for (const e of [h.a, h.b]) { cx.fillStyle = '#2a2c34'; rr(e[0] - 6, e[1] - 6, 12, 12, 3); cx.fill(); cx.fillStyle = h.on ? '#ff3050' : '#552030'; cx.beginPath(); cx.arc(e[0], e[1], 3, 0, 7); cx.fill(); }
    if (h.on) {
      cx.strokeStyle = 'rgba(255,48,80,.25)'; cx.lineWidth = 12; cx.beginPath(); cx.moveTo(h.a[0], h.a[1]); cx.lineTo(h.b[0], h.b[1]); cx.stroke();
      cx.strokeStyle = '#ff5070'; cx.lineWidth = 2.5; cx.stroke();
      cx.strokeStyle = '#fff'; cx.lineWidth = .8; cx.stroke();
    } else {
      const warn = ((h.t % h.period) / h.period) > .85;
      cx.strokeStyle = warn ? 'rgba(255,80,110,.5)' : 'rgba(255,80,110,.15)'; cx.lineWidth = 1; cx.setLineDash([3, 7]);
      cx.beginPath(); cx.moveTo(h.a[0], h.a[1]); cx.lineTo(h.b[0], h.b[1]); cx.stroke(); cx.setLineDash([]);
    }
  } else if (h.type === 'sleeper') {
    cx.save(); cx.translate(h.x, h.y);
    cx.fillStyle = 'rgba(0,0,0,.45)'; rr(-62, -78, 132, 168, 14); cx.fill();
    cx.fillStyle = '#3c1640'; rr(-66, -84, 132, 168, 14); cx.fill();
    cx.fillStyle = '#e8d8ee'; rr(-58, -76, 116, 40, 10); cx.fill();
    cx.fillStyle = '#f6eef8'; rr(-50, -72, 44, 28, 10); cx.fill(); rr(6, -72, 44, 28, 10); cx.fill();
    const g = cx.createLinearGradient(0, -36, 0, 84); g.addColorStop(0, '#9a3aa6'); g.addColorStop(1, '#4c1654');
    cx.fillStyle = g; rr(-60, -36, 120, 116, 10); cx.fill();
    cx.strokeStyle = '#e8b84a'; cx.lineWidth = 2; cx.strokeRect(-52, -28, 104, 100);
    cx.fillStyle = '#e8b892'; cx.beginPath(); cx.arc(-26, -56, 11, 0, 7); cx.fill();
    cx.fillStyle = '#6a5a4a'; cx.beginPath(); cx.arc(-26, -60, 11, Math.PI, 0); cx.fill();
    cx.restore();
    const z = (t * .7) % 1;
    cx.fillStyle = `rgba(255,255,255,${1 - z})`; cx.font = `700 ${14 + z * 12}px Bodoni Moda,serif`; cx.textAlign = 'center';
    cx.fillText('z', h.x - 20 + z * 24, h.y - 74 - z * 40);
    if (S.noise > .02) {
      cx.globalAlpha = .35; cx.strokeStyle = '#d278dc'; cx.setLineDash([4, 6]); cx.beginPath(); cx.arc(h.x, h.y, h.r, 0, 7); cx.stroke(); cx.setLineDash([]); cx.globalAlpha = 1;
    }
  }
}
function drawPedestal(q, t) {
  const x = q.x, y = q.y, col = RAR[q.rarity];
  cx.fillStyle = 'rgba(0,0,0,.4)'; cx.beginPath(); cx.ellipse(x + 4, y + 18, 30, 12, 0, 0, 7); cx.fill();
  const g = cx.createLinearGradient(x - 26, y, x + 26, y); g.addColorStop(0, '#f4efe6'); g.addColorStop(.5, '#cfc6b6'); g.addColorStop(1, '#8a8274');
  cx.fillStyle = g; rr(x - 26, y - 6, 52, 26, 6); cx.fill();
  cx.fillStyle = L.palette.trim; cx.fillRect(x - 26, y - 6, 52, 3);
  if (q.has) {
    const pulse = .5 + .5 * Math.sin(t * 3 + x);
    glow(x, y - 20, 54 + RANK[q.rarity] * 4, col, .28 + pulse * .2);
    // the glass case
    cx.fillStyle = 'rgba(200,230,255,.08)'; rr(x - 24, y - 52, 48, 50, 8); cx.fill();
    cx.strokeStyle = 'rgba(255,255,255,.22)'; cx.lineWidth = 1; cx.stroke();
    drawItem(q, x, y - 26 + Math.sin(t * 2 + x) * 3, .78, t);
    cx.fillStyle = 'rgba(255,255,255,.16)'; cx.beginPath(); cx.moveTo(x - 20, y - 48); cx.lineTo(x - 12, y - 48); cx.lineTo(x - 22, y - 8); cx.lineTo(x - 24, y - 20); cx.fill();
    if (rnd() < .06) burst(x + (rnd() - .5) * 30, y - 30 + (rnd() - .5) * 20, '#ffffff', 1, 20);
    // the hold ring
    if (q.hold > 0) {
      cx.strokeStyle = 'rgba(0,0,0,.45)'; cx.lineWidth = 6; cx.beginPath(); cx.arc(x, y - 26, 34, 0, 7); cx.stroke();
      cx.strokeStyle = col; cx.lineWidth = 4; cx.beginPath(); cx.arc(x, y - 26, 34, -Math.PI / 2, -Math.PI / 2 + q.hold * 6.283); cx.stroke();
    }
    // its tag, for the rarer ones
    if (RANK[q.rarity] >= 3) {
      cx.font = '800 9.5px Manrope,sans-serif'; cx.textAlign = 'center';
      const tw = cx.measureText(q.rarity.toUpperCase()).width + 14;
      cx.fillStyle = hexA(col, .9); rr(x - tw / 2, y + 22, tw, 15, 7); cx.fill();
      cx.fillStyle = '#0b0b0e'; cx.fillText(q.rarity.toUpperCase(), x, y + 33);
    }
  } else if (q.ret) {
    const k = ease(q.ret.t), xx = lerp(q.ret.x, x, k), yy = lerp(q.ret.y, y - 26, k) - Math.sin(k * Math.PI) * 60;
    drawItem(q, xx, yy, .6, t);
  } else {
    cx.fillStyle = 'rgba(255,255,255,.06)'; rr(x - 24, y - 52, 48, 50, 8); cx.fill();
  }
}
function pill(x, y, w, h, fill, edge) { cx.fillStyle = fill; rr(x, y, w, h, h / 2); cx.fill(); if (edge) { cx.strokeStyle = edge; cx.lineWidth = 1.2; cx.stroke(); } }
function coin(x, y, r) {
  const g = cx.createRadialGradient(x - r * .3, y - r * .3, 1, x, y, r); g.addColorStop(0, '#fff2b8'); g.addColorStop(.6, '#e8b84a'); g.addColorStop(1, '#8a5a14');
  cx.fillStyle = g; cx.beginPath(); cx.arc(x, y, r, 0, 7); cx.fill();
  cx.strokeStyle = 'rgba(90,50,0,.6)'; cx.lineWidth = 1; cx.beginPath(); cx.arc(x, y, r * .68, 0, 7); cx.stroke();
}
function hud(t) {
  const P = L.palette;
  // the title strip
  cx.textAlign = 'center'; cx.fillStyle = hexA(P.accent, .95); cx.font = '800 11px Manrope,sans-serif';
  cx.fillText('STEAL A LUXE  ·  ' + L.room.toUpperCase(), W / 2, 34);
  // Gilt
  pill(20, 48, 220, 44, 'rgba(10,10,12,.82)', hexA('#ffd36a', .7));
  coin(44, 70, 12);
  cx.textAlign = 'left'; cx.fillStyle = '#fff4d8'; cx.font = '800 22px Manrope,sans-serif'; cx.fillText(fmt(S.shown), 64, 78);
  cx.fillStyle = '#ffd36a'; cx.font = '700 10px Manrope,sans-serif'; cx.font = '800 22px Manrope,sans-serif'; const gw = cx.measureText(fmt(S.shown)).width; cx.font = '700 10px Manrope,sans-serif'; cx.fillText('GILT', 64 + gw + 8, 78);
  // the clock
  const sec = Math.max(0, Math.ceil(S.left));
  pill(W - 132, 48, 112, 44, 'rgba(10,10,12,.82)', sec <= 10 ? '#ff5070' : 'rgba(255,255,255,.25)');
  cx.textAlign = 'center'; cx.fillStyle = sec <= 10 ? '#ff7088' : '#f4efe6'; cx.font = '800 22px Manrope,sans-serif';
  cx.fillText(Math.floor(sec / 60) + ':' + String(sec % 60).padStart(2, '0'), W - 76, 78);
  // the bag
  pill(W / 2 - 66, 102, 132, 26, 'rgba(10,10,12,.7)', null);
  cx.fillStyle = '#cfc6b6'; cx.font = '800 10px Manrope,sans-serif'; cx.textAlign = 'left'; cx.fillText('BAG', W / 2 - 54, 119);
  for (let i = 0; i < 3; i++) {
    const it = S.bag[i], x = W / 2 - 14 + i * 26;
    cx.strokeStyle = it ? RAR[it.rarity] : 'rgba(255,255,255,.25)'; cx.lineWidth = 1.5; cx.beginPath(); cx.arc(x, 115, 9, 0, 7); cx.stroke();
    if (it) drawItem(it, x, 115, .26, t);
  }
  // sound
  cx.fillStyle = 'rgba(255,255,255,.55)'; cx.font = '700 10px Manrope,sans-serif'; cx.textAlign = 'center';
  cx.fillText(muted ? 'SOUND OFF' : 'SOUND ON', W - 76, 106 + 14);
  // the noise meter in the bedroom
  if (S.hz.some(h => h.type === 'sleeper')) {
    pill(20, 102, 150, 26, 'rgba(10,10,12,.7)', null);
    cx.fillStyle = '#d278dc'; cx.font = '800 10px Manrope,sans-serif'; cx.textAlign = 'left'; cx.fillText('NOISE', 32, 119);
    cx.fillStyle = 'rgba(255,255,255,.15)'; rr(78, 111, 82, 8, 4); cx.fill();
    cx.fillStyle = S.noise > .7 ? '#ff5070' : '#d278dc'; rr(78, 111, 82 * S.noise, 8, 4); cx.fill();
  }
}
function stealText(t) {
  const s = S.steal; if (!s) return;
  const it = s.it, col = RAR[it.rarity], k = s.t;
  const pop = k < .18 ? ease(k / .18) * 1.15 : 1.15 - Math.min(.15, (k - .18) * .6);
  const a = k > 1.2 ? 1 - (k - 1.2) / .3 : 1;
  const sh = RANK[it.rarity] >= 4 ? (1 - Math.min(1, k)) * 5 : 1.5;
  cx.save(); cx.globalAlpha = Math.max(0, a); cx.translate(W / 2 + (rnd() - .5) * sh, 300 + (rnd() - .5) * sh); cx.scale(pop, pop);
  cx.textAlign = 'center';
  cx.fillStyle = 'rgba(0,0,0,.55)'; rr(-210, -54, 420, 112, 18); cx.fill();
  cx.strokeStyle = hexA(col, .9); cx.lineWidth = 2; cx.stroke();
  cx.fillStyle = '#ffffff'; cx.font = '800 15px Manrope,sans-serif'; cx.fillText("YOU'RE STEALING", 0, -24);
  const name = it.name.toUpperCase();
  let fs = 30; cx.font = `700 ${fs}px Bodoni Moda,serif`; while (cx.measureText(name).width > 390 && fs > 16) { fs--; cx.font = `700 ${fs}px Bodoni Moda,serif`; }
  cx.lineWidth = 5; cx.strokeStyle = 'rgba(0,0,0,.6)'; cx.strokeText(name, 0, 12);
  const g = cx.createLinearGradient(0, -10, 0, 14); g.addColorStop(0, '#ffffff'); g.addColorStop(1, col);
  cx.fillStyle = g; cx.fillText(name, 0, 12);
  cx.fillStyle = col; cx.font = '800 13px Manrope,sans-serif'; cx.fillText(it.rarity.toUpperCase() + '  ·  ' + fmt(it.worth) + ' GILT', 0, 40);
  cx.restore();
}
function bannerDraw() {
  const b = S.banner; if (!b) return;
  const k = b.t, a = k < .2 ? k / .2 : k > b.dur - .3 ? (b.dur - k) / .3 : 1;
  cx.save(); cx.globalAlpha = clamp(a, 0, 1);
  const y = 430;
  cx.fillStyle = b.gold ? 'rgba(30,22,6,.9)' : 'rgba(40,6,14,.9)'; rr(60, y - 40, W - 120, 84, 16); cx.fill();
  cx.strokeStyle = b.col; cx.lineWidth = 2; cx.stroke();
  if (b.gold) { const sx = 60 + ((k * 1.2) % 1) * (W - 120); const g = cx.createLinearGradient(sx - 50, 0, sx + 50, 0); g.addColorStop(0, 'rgba(255,240,200,0)'); g.addColorStop(.5, 'rgba(255,240,200,.25)'); g.addColorStop(1, 'rgba(255,240,200,0)'); cx.fillStyle = g; rr(60, y - 40, W - 120, 84, 16); cx.fill(); }
  cx.textAlign = 'center'; cx.fillStyle = b.col; cx.font = '700 30px Bodoni Moda,serif'; cx.fillText(b.title.toUpperCase(), W / 2, y + 2);
  cx.fillStyle = '#f4efe6'; cx.font = '600 14px Manrope,sans-serif'; cx.fillText(b.line, W / 2, y + 28);
  cx.restore();
}
function fxDraw() {
  for (const f of S.fx) {
    const a = 1 - f.life / f.max;
    if (f.kind === 'coin') {
      cx.save(); cx.globalAlpha = Math.min(1, a * 2); cx.translate(f.x, f.y); cx.scale(Math.abs(Math.cos(f.spin)) * .9 + .1, 1); coin(0, 0, f.r); cx.restore();
    } else if (f.kind === 'ring') {
      cx.strokeStyle = hexA(f.col, a * .9); cx.lineWidth = 4 * a + 1; cx.beginPath(); cx.arc(f.x, f.y, 10 + (1 - a) * 120, 0, 7); cx.stroke();
    } else if (f.kind === 'flake') {
      cx.save(); cx.globalAlpha = a; cx.translate(f.x, f.y); cx.rotate(f.spin); cx.fillStyle = f.col; cx.fillRect(-3, -1.5, 6, 3); cx.restore();
    } else {
      cx.fillStyle = hexA(f.col, a); cx.beginPath(); cx.arc(f.x, f.y, f.r * (.5 + a), 0, 7); cx.fill();
    }
  }
  for (const f of S.floats) {
    const a = 1 - f.life / 1.4, s = f.life < .15 ? ease(f.life / .15) : 1;
    cx.save(); cx.globalAlpha = a; cx.translate(f.x, f.y); cx.scale(s, s);
    cx.textAlign = 'center'; cx.font = `800 ${f.size}px Manrope,sans-serif`;
    cx.lineWidth = 5; cx.strokeStyle = 'rgba(0,0,0,.7)'; cx.strokeText(f.text, 0, 0);
    if (f.col === '#ffd36a') { const g = cx.createLinearGradient(0, -f.size, 0, 4); g.addColorStop(0, '#fffbe8'); g.addColorStop(.6, '#ffd36a'); g.addColorStop(1, '#b8822a'); cx.fillStyle = g; } else cx.fillStyle = f.col;
    cx.fillText(f.text, 0, 0); cx.restore();
  }
}
function bankFlights(t) {
  for (const b of S.bankQ) {
    if (b.t < 0 || b.done) continue;
    const k = ease(Math.min(1, b.t / .55)), x = lerp(b.x0, CAR.x - 70, k), y = lerp(b.y0, CAR.y - 4, k) - Math.sin(k * Math.PI) * 120;
    glow(x, y, 40, RAR[b.it.rarity], .5);
    drawItem(b.it, x, y, .8 - k * .3, t);
    if (rnd() < .6) S.fx.push({ kind: 'spark', x, y, vx: 0, vy: 0, life: 0, max: .45, col: RAR[b.it.rarity], r: 3, spin: 0 });
  }
}
function overlay(t) {
  const P = L.palette;
  if (S.phase === 'title') {
    cx.fillStyle = 'rgba(6,6,8,.62)'; cx.fillRect(0, 0, W, H);
    cx.textAlign = 'center';
    cx.fillStyle = P.accent; cx.font = '800 12px Manrope,sans-serif'; cx.fillText('BECOME THE RICHEST GUEST', W / 2, 250);
    const g = cx.createLinearGradient(0, 270, 0, 330); g.addColorStop(0, '#fff6dc'); g.addColorStop(1, '#e8b84a');
    cx.fillStyle = g; cx.font = '700 60px Bodoni Moda,serif'; cx.fillText('Steal a Luxe', W / 2, 322);
    cx.fillStyle = '#f4efe6'; cx.font = '700 22px Bodoni Moda,serif'; cx.fillText(L.room, W / 2, 360);
    cx.fillStyle = '#cfc6b6'; cx.font = '500 15px Manrope,sans-serif';
    wrap(L.line, W / 2, 396, 400, 21);
    // the star piece, turning in its light
    glow(W / 2, 540, 120, RAR[L.items[0].rarity], .45 + .15 * Math.sin(t * 2));
    drawItem(L.items[0], W / 2, 540 + Math.sin(t * 2) * 6, 2.2, t);
    cx.fillStyle = RAR[L.items[0].rarity]; cx.font = '800 13px Manrope,sans-serif'; cx.fillText(L.items[0].name.toUpperCase() + '  ·  ' + fmt(L.items[0].worth) + ' GILT', W / 2, 640);
    const k = .5 + .5 * Math.sin(t * 4);
    pill(W / 2 - 130, 690, 260, 58, `rgba(232,184,74,${.85 + k * .15})`, '#fff2c8');
    cx.fillStyle = '#1a1206'; cx.font = '800 18px Manrope,sans-serif'; cx.fillText('TAP TO START THE HEIST', W / 2, 726);
    cx.fillStyle = '#9a9286'; cx.font = '500 13px Manrope,sans-serif'; cx.fillText('Drag to move · stand at a case to lift it · bank at the car', W / 2, 778);
    cx.fillText('Keyboard: arrows or WASD', W / 2, 798);
  } else if (S.phase === 'end') {
    const k = Math.min(1, S.finale / .5);
    cx.fillStyle = `rgba(6,6,8,${.7 * k})`; cx.fillRect(0, 0, W, H);
    cx.save(); cx.globalAlpha = k; cx.translate(0, (1 - ease(k)) * 40);
    cx.fillStyle = 'rgba(18,15,10,.96)'; rr(40, 200, W - 80, 520, 22); cx.fill();
    cx.strokeStyle = '#e8b84a'; cx.lineWidth = 2; cx.stroke();
    cx.textAlign = 'center';
    cx.fillStyle = '#6ed282'; cx.font = '800 12px Manrope,sans-serif'; cx.fillText(S.gilt ? 'THE GETAWAY · CLEAN' : 'THE GETAWAY · EMPTY-HANDED', W / 2, 246);
    cx.fillStyle = '#f4efe6'; cx.font = '700 34px Bodoni Moda,serif'; cx.fillText(S.gilt ? 'Haul banked' : 'Not this time', W / 2, 290);
    cx.fillStyle = '#ffd36a'; cx.font = '800 12px Manrope,sans-serif'; cx.fillText('TOTAL GILT', W / 2, 336);
    const n = Math.round(S.gilt * ease(Math.min(1, S.finale / 1.6)));
    const g = cx.createLinearGradient(0, 350, 0, 400); g.addColorStop(0, '#fff6dc'); g.addColorStop(1, '#e8b84a');
    cx.fillStyle = g; cx.font = '700 58px Bodoni Moda,serif'; cx.fillText(fmt(n), W / 2, 396);
    cx.fillStyle = '#cfc6b6'; cx.font = '600 14px Manrope,sans-serif';
    cx.fillText(S.banked + ' of ' + L.items.length + ' treasures banked' + (S.bestEver ? '  ·  your best ' + fmt(S.bestEver) : ''), W / 2, 428);
    if (S.best) {
      glow(W / 2, 500, 70, RAR[S.best.rarity], .45);
      drawItem(S.best, W / 2, 500, 1.4, t);
      cx.fillStyle = RAR[S.best.rarity]; cx.font = '800 12px Manrope,sans-serif'; cx.fillText('BEST STEAL  ·  ' + S.best.name.toUpperCase(), W / 2, 560);
    }
    cx.fillStyle = '#f4efe6'; cx.font = '700 20px Bodoni Moda,serif'; cx.fillText('The whole mansion is waiting.', W / 2, 610);
    cx.fillStyle = '#cfc6b6'; cx.font = '500 14px Manrope,sans-serif'; cx.fillText('Eight wings, guards that hunt you, the hourly heist.', W / 2, 634);
    pill(W / 2 - 150, 652, 300, 48, '#e8b84a', '#fff2c8');
    cx.fillStyle = '#1a1206'; cx.font = '800 15px Manrope,sans-serif'; cx.fillText('BECOME THE RICHEST GUEST · ROBLOX', W / 2, 682);
    if (S.finale > 2.2) { cx.fillStyle = '#9a9286'; cx.font = '600 13px Manrope,sans-serif'; cx.fillText('Tap to steal again', W / 2, 760); }
    cx.restore();
  }
}
function wrap(text, x, y, w, lh) {
  const words = text.split(' '); let line = '', yy = y;
  for (const wd of words) { const tst = line ? line + ' ' + wd : wd; if (cx.measureText(tst).width > w && line) { cx.fillText(line, x, yy); line = wd; yy += lh; } else line = tst; }
  if (line) cx.fillText(line, x, yy);
}
function draw(t) {
  const P = L.palette;
  cx.setTransform(dpr, 0, 0, dpr, 0, 0);
  // around the stage: the room's colour, deep
  const bg = cx.createRadialGradient(vw / 2, vh * .45, 40, vw / 2, vh / 2, Math.max(vw, vh) * .8);
  bg.addColorStop(0, P.outer); bg.addColorStop(1, '#050506');
  cx.fillStyle = bg; cx.fillRect(0, 0, vw, vh);
  const sx = S.shake > 0 ? (rnd() - .5) * 10 * S.shake : 0, sy = S.shake > 0 ? (rnd() - .5) * 10 * S.shake : 0;
  cx.setTransform(dpr * sc, 0, 0, dpr * sc, dpr * (ox + sx * sc), dpr * (oy + sy * sc));
  cx.save(); cx.beginPath(); cx.roundRect(0, 0, W, H, 18); cx.clip();
  cx.fillStyle = P.ground; cx.fillRect(0, 0, W, H);
  cx.drawImage(floor, 0, 0, W, H);
  // the chandeliers' pools of light
  cx.globalCompositeOperation = 'lighter';
  for (const [x, y] of [[140, 300], [400, 300], [270, 560]]) glow(x, y, 150, P.lamp, .07 + .02 * Math.sin(t * 1.3 + x));
  cx.globalCompositeOperation = 'source-over';
  // the bank pad
  const near = S.bag.length ? .5 + .5 * Math.sin(t * 6) : .2;
  cx.strokeStyle = hexA('#ffd36a', .35 + near * .5); cx.lineWidth = 2; cx.setLineDash([8, 6]); rr(PAD.x - PAD.w / 2, PAD.y - PAD.h / 2, PAD.w, PAD.h, 12); cx.stroke(); cx.setLineDash([]);
  cx.fillStyle = hexA('#ffd36a', .6 + near * .4); cx.font = '800 13px Manrope,sans-serif'; cx.textAlign = 'center';
  cx.fillText(S.bag.length ? 'BANK IT HERE  ▼' : 'GETAWAY CAR', PAD.x, PAD.y + 5);
  // things in depth order
  for (const h of S.hz) if (h.type === 'laser' || h.type === 'sleeper') drawHazard(h, t);
  const list = [...S.peds.map(q => ({ y: q.y, f: () => drawPedestal(q, t) })), ...S.hz.filter(h => h.type === 'guard' || h.type === 'drone').map(h => ({ y: h.y || 0, f: () => drawHazard(h, t) })), { y: S.p.y, f: () => drawPlayer(t) }];
  if (S.phase !== 'play') list.pop();
  list.sort((a, b) => a.y - b.y).forEach(o => o.f());
  drawCar(t);
  bankFlights(t);
  fxDraw();
  // vignette
  const vg = cx.createRadialGradient(W / 2, H / 2, 200, W / 2, H / 2, 640); vg.addColorStop(0, 'rgba(0,0,0,0)'); vg.addColorStop(1, 'rgba(0,0,0,.55)');
  cx.fillStyle = vg; cx.fillRect(0, 0, W, H);
  if (S.flash > 0) { cx.fillStyle = hexA(S.flashCol, S.flash * .22); cx.fillRect(0, 0, W, H); }
  if (S.phase === 'play') { hud(t); stealText(t); bannerDraw(); }
  if (stick && S.phase === 'play') {
    cx.strokeStyle = 'rgba(255,255,255,.35)'; cx.lineWidth = 2; cx.beginPath(); cx.arc(stick.x, stick.y, 40, 0, 7); cx.stroke();
    const m = Math.hypot(stick.dx, stick.dy), k = Math.min(1, 40 / Math.max(m, 1));
    cx.fillStyle = 'rgba(232,184,74,.75)'; cx.beginPath(); cx.arc(stick.x + stick.dx * Math.min(1, k), stick.y + stick.dy * Math.min(1, k), 16, 0, 7); cx.fill();
  }
  overlay(t);
  cx.restore();
  cx.strokeStyle = hexA(P.accent, .35); cx.lineWidth = 1.5; cx.beginPath(); cx.roundRect(0, 0, W, H, 18); cx.stroke();
}

// ---------- go
buildFloor();
S.peds = L.items.map(it => ({ ...it, has: true, hold: 0, ret: null }));
S.hz = L.hazards.map(h => ({ ...h, t: h.phase || 0 }));
let last = performance.now();
function frame(now) {
  const dt = Math.min(.05, (now - last) / 1000); last = now;
  step(dt); draw(now / 1000);
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
window.__luxe = { S, start, step, keys };
if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => buildFloor());
}
