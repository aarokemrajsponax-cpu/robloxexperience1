// The Maison in a browser: draws an exported house (world.json, from the smoke test's EXPORT) with
// three.js, close enough to Roblox's Future lighting to judge rooms by eye: shapes, materials,
// lamps, Neon glow, and every SurfaceGui (textures drawn by textures.py).
//
// window.shoot({ pos, look, fov, lights, shadows, exposure }) renders one view and returns it as a
// PNG data URL; shoot.js drives it from headless Chromium.

import * as THREE from "three";
import { EffectComposer } from "three/addons/postprocessing/EffectComposer.js";
import { RenderPass } from "three/addons/postprocessing/RenderPass.js";
import { UnrealBloomPass } from "three/addons/postprocessing/UnrealBloomPass.js";
import { OutputPass } from "three/addons/postprocessing/OutputPass.js";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";

const params = new URLSearchParams(location.search);
const W = Number(params.get("w")) || 1280;
const H = Number(params.get("h")) || 720;

const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
renderer.setSize(W, H);
renderer.setPixelRatio(1);
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
document.body.appendChild(renderer.domElement);

const cuttable = [];
const scene = new THREE.Scene();
scene.background = new THREE.Color().setRGB(8 / 255, 10 / 255, 18 / 255, THREE.SRGBColorSpace);
const camera = new THREE.PerspectiveCamera(70, W / H, 0.1, 2000);

// Roblox materials as PBR settings: [roughness, metalness].
const SURFACE = {
	Marble: [0.22, 0], Metal: [0.32, 0.9], DiamondPlate: [0.4, 0.85], Foil: [0.25, 0.9], CorrodedMetal: [0.7, 0.6],
	Wood: [0.62, 0], WoodPlanks: [0.7, 0], Plaster: [0.92, 0], Fabric: [0.96, 0], Carpet: [1, 0], Leather: [0.55, 0],
	SmoothPlastic: [0.38, 0], Plastic: [0.5, 0], Concrete: [0.9, 0], Brick: [0.92, 0], Granite: [0.6, 0], Limestone: [0.85, 0],
	Slate: [0.75, 0], Asphalt: [0.95, 0], Cobblestone: [0.9, 0], Pebble: [0.9, 0], Sand: [1, 0], Grass: [1, 0], LeafyGrass: [1, 0],
	Ice: [0.08, 0], Glass: [0.05, 0], Neon: [1, 0], ForceField: [1, 0], Basalt: [0.85, 0], Rock: [0.9, 0], Salt: [0.8, 0],
	Mud: [1, 0], Ground: [1, 0], Sandstone: [0.9, 0], CrackedLava: [0.8, 0], Glacier: [0.2, 0], Snow: [0.9, 0], Cardboard: [0.95, 0], Rubber: [0.9, 0], ClayRoofTiles: [0.8, 0], RoofShingles: [0.9, 0], CeramicTiles: [0.3, 0], Pavement: [0.9, 0],
};

const geometries = {
	Block: new THREE.BoxGeometry(1, 1, 1),
	Ball: new THREE.SphereGeometry(0.5, 32, 16),
	Cylinder: new THREE.CylinderGeometry(0.5, 0.5, 1, 32).rotateZ(Math.PI / 2),
	Wedge: (() => {
		// Roblox's wedge: full bottom and back (+Z), sloping down to the front edge.
		const g = new THREE.BufferGeometry();
		const v = [
			[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5],
			[-0.5, 0.5, 0.5], [0.5, 0.5, 0.5],
		];
		const tris = [[0, 1, 2], [0, 2, 3], [3, 2, 5], [3, 5, 4], [0, 5, 1], [0, 4, 5], [0, 3, 4], [1, 5, 2]];
		const pos = [];
		for (const t of tris) for (const i of t) pos.push(...v[i]);
		g.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
		g.computeVertexNormals();
		return g;
	})(),
};
geometries.CornerWedge = geometries.Wedge;
geometries.Ellipsoid = geometries.Ball; // (stretched to the part's own size, below)

// What each material is like close up: a pattern (light and dark, and how it stands out), `tile` studs to a
// repeat, `bump` how rough it feels, `deep` how much the pattern shows. Drawn here, near enough to Roblox's
// own to see whether a place is made of the right things; the real ones are finer.
const GRAIN = {
	Grass: ["blades", 7, 0.5, 0.5], LeafyGrass: ["leaves", 3.6, 0.7, 0.42], Ground: ["earth", 11, 0.7, 0.5], Mud: ["earth", 9, 0.9, 0.55], Sand: ["earth", 9, 0.25, 0.2], Snow: ["earth", 8, 0.12, 0.3],
	Rock: ["crag", 15, 1.6, 0.5], Slate: ["crag", 11, 0.9, 0.42], Basalt: ["crag", 9, 1, 0.45], Granite: ["speck", 6, 0.1, 0.3], Concrete: ["earth", 14, 0.18, 0.16], Plaster: ["earth", 12, 0.12, 0.1],
	Limestone: ["blocks", 12, 0.5, 0.3], Sandstone: ["crag", 13, 0.5, 0.26], Marble: ["veins", 15, 0, 0.34], Cobblestone: ["cobbles", 8, 1, 0.55], Pavement: ["earth", 9, 0.2, 0.2], Brick: ["bricks", 8, 0.7, 0.42],
	Wood: ["wood", 9, 0.35, 0.42], WoodPlanks: ["planks", 9, 0.7, 0.5], Fabric: ["weave", 2.5, 0.4, 0.25], Carpet: ["speck", 2.5, 0.5, 0.25], RoofShingles: ["bricks", 6, 1, 0.5], ClayRoofTiles: ["bricks", 7, 1.2, 0.5],
	CeramicTiles: ["squares", 8, 0.5, 0.2], Metal: ["speck", 9, 0.02, 0.06], DiamondPlate: ["squares", 3, 0.4, 0.2],
};
const patterns = new Map();
function pattern(kind) {
	if (patterns.has(kind)) return patterns.get(kind);
	const N = 256;
	let seed = 7;
	const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
	const grid = Array.from({ length: 4096 }, rnd);
	const at = (x, y, f, o) => grid[(((x % f) + f) % f) + (((y % f) + f) % f) * 64 + o * 7 & 4095];
	const smooth = (t) => t * t * (3 - 2 * t);
	const noise = (u, v, f, o = 0) => {
		const x = u * f, y = v * f, i = Math.floor(x), j = Math.floor(y), a = smooth(x - i), b = smooth(y - j);
		return (at(i, j, f, o) * (1 - a) + at(i + 1, j, f, o) * a) * (1 - b) + (at(i, j + 1, f, o) * (1 - a) + at(i + 1, j + 1, f, o) * a) * b;
	};
	const fbm = (u, v, f) => noise(u, v, f) * 0.5 + noise(u, v, f * 2, 1) * 0.27 + noise(u, v, Math.min(64, f * 4), 2) * 0.15 + noise(u, v, Math.min(64, f * 8), 3) * 0.08;
	const cells = (u, v, f) => {
		// (How far to the nearest two of a field of points: stones, and the gaps between them.)
		const x = u * f, y = v * f, i = Math.floor(x), j = Math.floor(y);
		let a = 9, b = 9, id = 0;
		for (let dx = -1; dx <= 1; dx++) for (let dy = -1; dy <= 1; dy++) {
			const px = i + dx + 0.5 + (at(i + dx, j + dy, f, 4) - 0.5) * 0.8, py = j + dy + 0.5 + (at(i + dx, j + dy, f, 5) - 0.5) * 0.8;
			const d = Math.hypot(px - x, py - y);
			if (d < a) { b = a; a = d; id = at(i + dx, j + dy, f, 6); } else if (d < b) b = d;
		}
		return [a, b - a, id];
	};
	const rows = (u, v, across, down, gap) => {
		const y = v * down, r = Math.floor(y), x = u * across + (r % 2) * 0.5, c = Math.floor(x);
		const e = Math.min(x - c, 1 - (x - c)) * (down / across), f = Math.min(y - r, 1 - (y - r));
		return [Math.min(1, Math.min(e * (across / down) * (down / across), f) / gap), at(((c % across) + across) % across, r, 64, 8)];
	};
	const make = {
		blades: (u, v) => { const h = noise(u, v, 64) * 0.5 + noise(u, v, 32, 2) * 0.3 + noise(u, v, 8, 1) * 0.2; return [h, h]; },
		leaves: (u, v) => { const [a, e, id] = cells(u, v, 12); const h = Math.min(1, e * 1.7) * (0.55 + id * 0.45); return [h, h]; },
		earth: (u, v) => { const h = fbm(u, v, 4); return [h, h]; },
		crag: (u, v) => { const [, e, id] = cells(u + fbm(u, v, 4) * 0.12, v + fbm(v, u, 4) * 0.12, 5); const h = fbm(u, v, 8) * 0.6 + id * 0.25 + Math.min(1, e * 3) * 0.2; return [h, h]; },
		speck: (u, v) => { const h = noise(u, v, 64) * 0.7 + noise(u, v, 32, 3) * 0.3; return [h, h]; },
		veins: (u, v) => { const w = fbm(u, v, 4) * 2.6; const s = Math.abs(Math.sin((u + v) * Math.PI * 2 + w * 3.1)); const t = Math.abs(Math.sin((u - 2 * v) * Math.PI * 2 + w * 4.3)); return [0.35 + 0.65 * Math.min(1, Math.min(Math.pow(s, 0.35), 0.35 + Math.pow(t, 0.3) * 0.65)) * (0.8 + 0.2 * fbm(u, v, 8)), 0.5]; },
		cobbles: (u, v) => { const [a, e, id] = cells(u, v, 6); const k = Math.min(1, e * 4); return [k * (0.62 + id * 0.38) * (0.85 + 0.15 * fbm(u, v, 16)), Math.min(1, e * 2.4)]; },
		bricks: (u, v) => { const [k, id] = rows(u, v, 4, 8, 0.1); return [(0.35 + 0.65 * k) * (0.72 + id * 0.28) * (0.85 + 0.15 * fbm(u, v, 16)), k]; },
		blocks: (u, v) => { const [k, id] = rows(u, v, 2, 4, 0.05); return [(0.4 + 0.6 * k) * (0.82 + id * 0.18) * (0.85 + 0.15 * fbm(u, v, 8)), k * 0.8 + fbm(u, v, 16) * 0.2]; },
		squares: (u, v) => { const x = (u * 4) % 1, y = (v * 4) % 1; const k = Math.min(1, Math.min(x, 1 - x, y, 1 - y) / 0.05); return [0.4 + 0.6 * k, k]; },
		wood: (u, v) => { const h = noise(u, v * 0.125, 64, 1) * 0.5 + noise(u * 1, v * 0.25, 32, 2) * 0.3 + fbm(u, v, 4) * 0.2; return [h, h]; },
		planks: (u, v) => { const c = u * 5, i = Math.floor(c), k = Math.min(1, Math.min(c - i, 1 - (c - i)) / 0.05); const h = noise(u, v * 0.125, 64, 1) * 0.4 + at(i, 3, 64, 9) * 0.6; return [k * (0.45 + 0.55 * h), k]; },
		weave: (u, v) => { const h = 0.5 + 0.25 * Math.sin(u * Math.PI * 48) + 0.25 * Math.sin(v * Math.PI * 48); return [h, h]; },
	}[kind];
	const data = new Uint8Array(N * N * 4);
	const flat = [];
	let sum = 0;
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const p = make(x / N, y / N); flat.push(p); sum += p[0]; }
	const mean = sum / flat.length;
	flat.forEach(([c, h], i) => { const v = Math.max(0, Math.min(255, 128 + (c - mean) * 235)); data[i * 4] = data[i * 4 + 1] = data[i * 4 + 2] = v; data[i * 4 + 3] = Math.max(0, Math.min(255, h * 255)); });
	const tex = new THREE.DataTexture(data, N, N);
	tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
	tex.magFilter = THREE.LinearFilter;
	tex.minFilter = THREE.LinearMipmapLinearFilter;
	tex.generateMipmaps = true;
	tex.anisotropy = 8;
	tex.needsUpdate = true;
	patterns.set(kind, tex);
	return tex;
}
// The pattern laid on a part's own sides, the way Roblox does it, whatever its shape.
function grain(m, matName) {
	const g = GRAIN[matName];
	if (!g) return;
	const [kind, tile, bump, deep] = g;
	m.customProgramCacheKey = () => "grain";
	m.onBeforeCompile = (s) => {
		s.uniforms.gMap = { value: pattern(kind) };
		s.uniforms.gSet = { value: new THREE.Vector3(1 / tile, bump, deep) };
		s.vertexShader = s.vertexShader.replace("#include <common>", "#include <common>\nvarying vec3 vGP; varying vec3 vGN;").replace("#include <begin_vertex>", "#include <begin_vertex>\nvec3 gS = vec3(length(modelMatrix[0].xyz), length(modelMatrix[1].xyz), length(modelMatrix[2].xyz)); vGP = position * gS; vGN = normalize(normal / max(gS, vec3(1e-4)));");
		s.fragmentShader = s.fragmentShader.replace("#include <common>", "#include <common>\nvarying vec3 vGP; varying vec3 vGN; uniform sampler2D gMap; uniform vec3 gSet; float gH;")
			.replace("#include <color_fragment>", "#include <color_fragment>\nvec3 gW = pow(abs(normalize(vGN + vec3(1e-5))) + 1e-4, vec3(6.0)); gW /= gW.x + gW.y + gW.z; vec3 gP = vGP * gSet.x; vec4 gT = texture2D(gMap, gP.zy) * gW.x + texture2D(gMap, gP.xz) * gW.y + texture2D(gMap, gP.xy) * gW.z; gH = gT.a; diffuseColor.rgb *= clamp(1.0 + (gT.r - 0.5) * 2.4 * gSet.z, 0.12, 1.6) * 0.92;")
			.replace("#include <normal_fragment_maps>", "#include <normal_fragment_maps>\n{ vec3 sx = dFdx(-vViewPosition), sy = dFdy(-vViewPosition); vec3 r1 = cross(sy, normal), r2 = cross(normal, sx); float det = dot(sx, r1); vec2 dh = vec2(dFdx(gH), dFdy(gH)) * gSet.y * 0.55; vec3 gr = sign(det) * (dh.x * r1 + dh.y * r2); vec3 nn = abs(det) * normal - gr; if (dot(nn, nn) > 1e-14) normal = normalize(nn); }");
	};
}

const materials = new Map();
function srgb(c) {
	return new THREE.Color().setRGB(c[0] / 255, c[1] / 255, c[2] / 255, THREE.SRGBColorSpace);
}
function materialFor(color, matName, transparency, reflectance) {
	const key = `${color}|${matName}|${transparency}|${reflectance}`;
	let m = materials.get(key);
	if (m) return m;
	const col = srgb(color);
	if (matName === "Neon") {
		m = new THREE.MeshBasicMaterial({ color: col.clone().multiplyScalar(2.6) });
		m.userData.lit = true;
	} else if (matName === "Glass") {
		m = new THREE.MeshPhysicalMaterial({ color: col, roughness: 0.04, metalness: 0, envMapIntensity: 0.6 + reflectance * 2 });
	} else if (matName === "ForceField") {
		m = new THREE.MeshBasicMaterial({ color: col.clone().multiplyScalar(1.4) });
		transparency = Math.max(transparency, 0.7);
	} else {
		const s = SURFACE[matName] || [0.6, 0];
		m = new THREE.MeshStandardMaterial({
			color: col,
			roughness: Math.max(0.04, s[0] - reflectance * 0.8),
			metalness: s[1],
			envMapIntensity: (0.18 + reflectance * 1.5) * (s[1] > 0.5 ? 2.2 : 1),
		});
		grain(m, matName);
	}
	if (transparency > 0.001 || matName === "Glass") {
		m.transparent = true;
		m.opacity = matName === "Glass" ? Math.max(0.18, 1 - transparency) * 0.85 : 1 - transparency;
		m.depthWrite = transparency < 0.5;
	}
	materials.set(key, m);
	return m;
}

// Roblox's studs: a raised round stud on every square stud of a Plastic face that has them (the
// texture and its bump, tiled one to a stud), so a preview shows what the studs do to a surface.
let studTexture = null;
function studMaps() {
	if (studTexture) return studTexture;
	const n = 64;
	const c = document.createElement("canvas");
	c.width = c.height = n;
	const g = c.getContext("2d");
	g.fillStyle = "rgb(236,236,236)";
	g.fillRect(0, 0, n, n);
	// A square stud: shaded on two sides, lit on the other two.
	const a = n * 0.24, z = n * 0.76, e = n * 0.05;
	g.fillStyle = "rgb(168,168,168)";
	g.fillRect(a - e, a - e, z - a + 2 * e, z - a + 2 * e);
	g.fillStyle = "rgb(255,255,255)";
	g.fillRect(a, a - e, z - a + e, z - a + e);
	g.fillStyle = "rgb(240,240,240)";
	g.fillRect(a, a, z - a, z - a);
	const b = document.createElement("canvas");
	b.width = b.height = n;
	const h = b.getContext("2d");
	h.fillStyle = "rgb(0,0,0)";
	h.fillRect(0, 0, n, n);
	h.fillStyle = "rgb(255,255,255)";
	h.fillRect(n * 0.24, n * 0.24, n * 0.52, n * 0.52);
	studTexture = { map: new THREE.CanvasTexture(c), bump: new THREE.CanvasTexture(b) };
	studTexture.map.colorSpace = THREE.SRGBColorSpace;
	return studTexture;
}
function studded(base, repeatU, repeatV) {
	const maps = studMaps();
	const m = base.clone();
	const map = maps.map.clone();
	const bump = maps.bump.clone();
	for (const t of [map, bump]) {
		t.wrapS = t.wrapT = THREE.RepeatWrapping;
		t.repeat.set(Math.max(1, repeatU / 2), Math.max(1, repeatV / 2));
		t.needsUpdate = true;
	}
	m.map = map;
	m.bumpMap = bump;
	m.bumpScale = 1.2;
	return m;
}

function cframe(c) {
	return new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
}

const lightObjects = [];
let moon;

function faceNormal(face) {
	return {
		Front: new THREE.Vector3(0, 0, -1), Back: new THREE.Vector3(0, 0, 1), Left: new THREE.Vector3(-1, 0, 0),
		Right: new THREE.Vector3(1, 0, 0), Top: new THREE.Vector3(0, 1, 0), Bottom: new THREE.Vector3(0, -1, 0),
	}[face];
}
// How a SurfaceGui lies on each face: its right and up, in the part's own axes.
const GUI_AXES = {
	Front: [[-1, 0, 0], [0, 1, 0]], Back: [[1, 0, 0], [0, 1, 0]], Left: [[0, 0, 1], [0, 1, 0]],
	Right: [[0, 0, -1], [0, 1, 0]], Top: [[1, 0, 0], [0, 0, -1]], Bottom: [[1, 0, 0], [0, 0, 1]],
};

async function build() {
	const world = await (await fetch("/world.json")).json();
	// An empty list comes over as {} from Lune's JSON.
	for (const key of ["parts", "lights", "guis"]) if (!Array.isArray(world[key])) world[key] = [];
	const L = world.lighting;
	for (const p of world.parts) {
		const [name, shape, size, cf, color, mat, t, refl, castShadow, studs] = p;
		const geo = geometries[shape] || geometries.Block;
		let material = materialFor(color, mat, t, refl);
		if (studs && (shape === "Block" || !shape)) {
			// BoxGeometry's faces: +X (Right), -X (Left), +Y (Top), -Y (Bottom), +Z (Back), -Z (Front).
			const faces = [["R", size[2], size[1]], ["L", size[2], size[1]], ["T", size[0], size[2]], ["B", size[0], size[2]], ["K", size[0], size[1]], ["F", size[0], size[1]]];
			material = faces.map(([code, u, v]) => (studs.includes(code) ? studded(material, u, v) : material));
		}
		const mesh = new THREE.Mesh(geo, material);
		const m = cframe(cf);
		let sx = size[0], sy = size[1], sz = size[2];
		if (shape === "Ball") {
			const d = Math.min(sx, sy, sz);
			sx = sy = sz = d;
		} else if (shape === "Cylinder") {
			const d = Math.min(sy, sz);
			sy = sz = d;
		}
		m.multiply(new THREE.Matrix4().makeScale(sx, sy, sz));
		mesh.matrixAutoUpdate = false;
		mesh.matrix.copy(m);
		mesh.castShadow = castShadow && t < 0.5 && mat !== "Neon";
		mesh.receiveShadow = mat !== "Neon";
		mesh.name = name;
		mesh.userData.bottom = new THREE.Box3(new THREE.Vector3(-0.5, -0.5, -0.5), new THREE.Vector3(0.5, 0.5, 0.5)).applyMatrix4(m).min.y;
		scene.add(mesh);
		cuttable.push(mesh);
	}
	const loader = new THREE.TextureLoader();
	const texWork = [];
	world.guis.forEach((g, i) => {
		const [right, up] = GUI_AXES[g.face];
		const n = faceNormal(g.face);
		const s = g.size;
		const depth = Math.abs(n.x) * s[0] + Math.abs(n.y) * s[1] + Math.abs(n.z) * s[2];
		const w = g.face === "Left" || g.face === "Right" ? s[2] : s[0];
		const h = g.face === "Top" || g.face === "Bottom" ? s[2] : s[1];
		const plane = new THREE.PlaneGeometry(w, h);
		const basis = new THREE.Matrix4().makeBasis(new THREE.Vector3(...right), new THREE.Vector3(...up), n.clone());
		basis.setPosition(n.clone().multiplyScalar(depth / 2 + 0.012));
		const m = cframe(g.part).multiply(basis);
		texWork.push(
			loader.loadAsync(`/tex/${i}.png`).then((tex) => {
				tex.colorSpace = THREE.SRGBColorSpace;
				tex.anisotropy = 8;
				const lit = g.lit > 0.01;
				const mat = lit
					? new THREE.MeshStandardMaterial({ map: tex, transparent: true, roughness: 0.6, emissive: new THREE.Color(1, 1, 1), emissiveMap: tex, emissiveIntensity: 0.25 * (g.brightness || 1) })
					: new THREE.MeshBasicMaterial({ map: tex, transparent: true, color: new THREE.Color(1, 1, 1).multiplyScalar(Math.min(1.3, g.brightness || 1)) });
				mat.alphaTest = 0.02;
				mat.depthWrite = false;
				mat.polygonOffset = true;
				mat.polygonOffsetFactor = -2;
				const mesh = new THREE.Mesh(plane, mat);
				mesh.matrixAutoUpdate = false;
				mesh.matrix.copy(m);
				mesh.renderOrder = 2;
				mesh.userData.bottom = new THREE.Vector3().setFromMatrixPosition(m).y;
				scene.add(mesh);
				cuttable.push(mesh);
			}).catch(() => {})
		);
	});
	await Promise.all(texWork);

	for (const l of world.lights) {
		const color = srgb(l.color);
		const m = cframe(l.cf);
		const pos = new THREE.Vector3().setFromMatrixPosition(m);
		let obj;
		if (l.kind === "PointLight") {
			obj = new THREE.PointLight(color, l.brightness * 9, l.range * 1.15, 1.3);
		} else {
			const n = faceNormal(l.face || "Front").transformDirection(m);
			const angle = l.kind === "SurfaceLight" ? Math.min(89, (l.angle || 90) / 2 + 15) : Math.min(89, (l.angle || 90) / 2);
			obj = new THREE.SpotLight(color, l.brightness * (l.kind === "SurfaceLight" ? 14 : 11), l.range * 1.15, THREE.MathUtils.degToRad(angle), 0.45, 1.3);
			obj.target.position.copy(pos.clone().add(n));
			scene.add(obj.target);
		}
		obj.position.copy(pos);
		obj.visible = false;
		obj.userData = { range: l.range, shadows: l.shadows };
		obj.shadow.mapSize.set(1024, 1024);
		obj.shadow.bias = -0.002;
		scene.add(obj);
		lightObjects.push(obj);
	}

	const amb = srgb(L.ambient);
	scene.add(new THREE.AmbientLight(amb, 7.5));
	const outdoor = srgb(L.outdoor);
	scene.add(new THREE.HemisphereLight(outdoor, new THREE.Color(0.02, 0.02, 0.03), 0.9));
	moon = new THREE.DirectionalLight(outdoor, 0.9);
	moon.position.set(-120, 260, -180);
	moon.target.position.set(0, 0, 40);
	moon.castShadow = true;
	moon.shadow.mapSize.set(4096, 4096);
	const sc = moon.shadow.camera;
	sc.left = -200; sc.right = 200; sc.top = 200; sc.bottom = -200; sc.near = 1; sc.far = 800;
	moon.shadow.bias = -0.0006;
	scene.add(moon, moon.target);

	// Daytime (Lighting.ClockTime 6 to 19): Roblox's sky, roughly: a gradient from deep blue
	// overhead to a pale (or, near sunset, warm) horizon, the sun where the clock puts it, sky light
	// from above and haze into the distance. (Night keeps the dark backdrop and the moon.)
	const clock = L.clock ?? 0;
	if (L.sky) {
		// (A light of the game's own, from Views/Mood: the air's colour at the horizon, its fade overhead.)
		const [low, high, sunny] = [srgb(L.sky.air), srgb(L.sky.fade), srgb(L.sky.top)];
		const c = document.createElement("canvas");
		c.width = 2; c.height = 256;
		const g = c.getContext("2d");
		const grad = g.createLinearGradient(0, 0, 0, 256);
		grad.addColorStop(0, "#" + high.clone().multiplyScalar(0.55).getHexString());
		grad.addColorStop(0.45, "#" + high.getHexString());
		grad.addColorStop(0.72, "#" + low.getHexString());
		grad.addColorStop(1, "#" + low.clone().multiplyScalar(0.8).getHexString());
		g.fillStyle = grad; g.fillRect(0, 0, 2, 256);
		const tex = new THREE.CanvasTexture(c);
		tex.colorSpace = THREE.SRGBColorSpace;
		scene.background = tex;
		scene.fog = new THREE.Fog(low, 160, 300 / L.sky.thick);
		const sun = new THREE.DirectionalLight(sunny, L.brightness * 0.62);
		sun.position.set(-160, 330, 220);
		sun.castShadow = true;
		sun.shadow.mapSize.set(4096, 4096);
		const ssc = sun.shadow.camera;
		ssc.left = -320; ssc.right = 320; ssc.top = 320; ssc.bottom = -320; ssc.near = 1; ssc.far = 1400;
		sun.shadow.bias = -0.0006;
		scene.add(sun, sun.target);
		moon.intensity = 0;
	} else if (clock >= 6 && clock <= 19) {
		const golden = Math.max(0, 1 - Math.min(Math.abs(clock - 18), Math.abs(clock - 6.5)) / 2.2);
		const top = new THREE.Color().setRGB(0.16, 0.36, 0.72);
		const horizon = new THREE.Color().setRGB(0.78, 0.86, 0.95).lerp(new THREE.Color(1.0, 0.72, 0.5), golden);
		const c = document.createElement("canvas");
		c.width = 2; c.height = 256;
		const g = c.getContext("2d");
		const grad = g.createLinearGradient(0, 0, 0, 256);
		grad.addColorStop(0, "#" + top.getHexString());
		grad.addColorStop(0.62, "#" + horizon.getHexString());
		grad.addColorStop(1, "#" + horizon.clone().multiplyScalar(0.92).getHexString());
		g.fillStyle = grad; g.fillRect(0, 0, 2, 256);
		const tex = new THREE.CanvasTexture(c);
		tex.colorSpace = THREE.SRGBColorSpace;
		scene.background = tex;
		scene.fog = new THREE.Fog(horizon, 420, 2600);
		const elev = Math.max(0.08, Math.sin(((clock - 6) / 13) * Math.PI)) ;
		const sunColour = new THREE.Color(1, 0.96, 0.88).lerp(new THREE.Color(1, 0.7, 0.45), golden);
		const sun = new THREE.DirectionalLight(sunColour, 2.6 * (0.6 + 0.4 * elev));
		sun.position.set(-260 * Math.cos(elev), 400 * elev + 40, 220);
		sun.target.position.set(0, 0, 0);
		sun.castShadow = true;
		sun.shadow.mapSize.set(4096, 4096);
		const ssc = sun.shadow.camera;
		ssc.left = -320; ssc.right = 320; ssc.top = 320; ssc.bottom = -320; ssc.near = 1; ssc.far = 1400;
		sun.shadow.bias = -0.0006;
		scene.add(sun, sun.target);
		scene.add(new THREE.HemisphereLight(new THREE.Color(0.6, 0.75, 1.0), new THREE.Color(0.35, 0.3, 0.22), 1.1));
		moon.intensity = 0;
	}

	const pmrem = new THREE.PMREMGenerator(renderer);
	if (L.shiny && scene.background && scene.background.isTexture) {
		// (What's polished shows the sky it's under, as Lighting.EnvironmentSpecularScale has it.)
		const dome = new THREE.Scene();
		dome.add(new THREE.Mesh(new THREE.SphereGeometry(50, 32, 24), new THREE.MeshBasicMaterial({ map: scene.background, side: THREE.BackSide })));
		dome.add(new THREE.Mesh(new THREE.CircleGeometry(50, 24).rotateX(-Math.PI / 2).translate(0, -6, 0), new THREE.MeshBasicMaterial({ color: 0x3a3a44 })));
		scene.environment = pmrem.fromScene(dome, 0.01).texture;
		scene.environmentIntensity = 0.9 * L.shiny;
	} else {
		scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
		scene.environmentIntensity = 0.35;
	}
	renderer.toneMappingExposure = Math.pow(2, L.exposure || 0) * 1.0;
	return world;
}

const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const bloom = new UnrealBloomPass(new THREE.Vector2(W, H), 0.55, 0.5, 0.92);
composer.addPass(bloom);
composer.addPass(new OutputPass());

window.ready = build().then((w) => ({ parts: w.parts.length, lights: w.lights.length, guis: w.guis.length }));

window.shoot = async (shot) => {
	// cutY: a plan view, with everything that starts above this height taken away (the ceilings).
	for (const mesh of cuttable) mesh.visible = shot.cutY === undefined || mesh.userData.bottom < shot.cutY;
	camera.fov = shot.fov || 70;
	camera.aspect = W / H;
	camera.near = shot.near || 0.1;
	camera.updateProjectionMatrix();
	camera.position.set(...shot.pos);
	camera.lookAt(new THREE.Vector3(...shot.look));
	camera.updateMatrixWorld();
	// The lamps that light this view: the nearest whose light reaches toward the camera.
	const at = camera.position;
	const ranked = lightObjects
		.map((l) => ({ l, d: l.position.distanceTo(at) - l.userData.range }))
		.sort((a, b) => a.d - b.d);
	const max = shot.lights || 40;
	ranked.forEach((r, i) => {
		r.l.visible = i < max;
		r.l.castShadow = !!shot.shadows && r.l.userData.shadows && i < 6;
	});
	if (shot.exposure !== undefined) renderer.toneMappingExposure = Math.pow(2, shot.exposure);
	bloom.strength = shot.bloom ?? 0.55;
	if (shot.clear) {
		// (A small picture for a button: nothing behind it.)
		const [back, fog] = [scene.background, scene.fog];
		scene.background = null;
		scene.fog = null;
		renderer.setClearColor(0x000000, 0);
		// (With no bloom to soften it, light can be turned down to its own colour.)
		const lit = new Set();
		if (shot.glow) scene.traverse((o) => o.material && o.material.userData.lit && lit.add(o.material));
		for (const m of lit) m.color.multiplyScalar(shot.glow / 2.6);
		renderer.render(scene, camera);
		for (const m of lit) m.color.multiplyScalar(2.6 / shot.glow);
		scene.background = back;
		scene.fog = fog;
		return renderer.domElement.toDataURL("image/png");
	}
	composer.render();
	return renderer.domElement.toDataURL("image/png");
};
