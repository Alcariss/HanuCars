import * as THREE from './lib/three.module.js';
import { makeFaceTexture } from './scene.js';

const C = {
  yellow: '#f4c20d',
  red: '#d1302b',
  blue: '#2f6fb0',
  lightBlue: '#7ec6dd',
  paleBlue: '#a9d6e5',
  white: '#f2eee2',
  green: '#8bc34a',
  lime: '#b6d43a',
  paleGreen: '#d3e3c8',
  mint: '#c3dbd0',
  orange: '#e8622c',
  teal: '#1f9e8f',
  darkTeal: '#2c8f83',
  black: '#1b1b1f',
};

const matCache = new Map();
function mat(color) {
  if (!matCache.has(color)) {
    matCache.set(color, new THREE.MeshStandardMaterial({ color, roughness: 0.33, metalness: 0.02 }));
  }
  return matCache.get(color);
}

function box(w, h, d, color) {
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat(color));
  m.castShadow = true;
  m.receiveShadow = true;
  return m;
}

function cyl(rt, rb, h, color, seg = 22) {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, seg), mat(color));
  m.castShadow = true;
  m.receiveShadow = true;
  return m;
}

function addStuds(parent, w, d, color, y) {
  const step = 0.7;
  const cols = Math.max(1, Math.floor(w / step));
  const rows = Math.max(1, Math.floor(d / step));
  const sx = w / cols;
  const sz = d / rows;
  for (let i = 0; i < cols; i++) {
    for (let j = 0; j < rows; j++) {
      const s = cyl(0.245, 0.245, 0.16, color, 14);
      s.position.set(-w / 2 + sx / 2 + i * sx, y + 0.08, -d / 2 + sz / 2 + j * sz);
      parent.add(s);
    }
  }
}

function part(parent, { w, h, d, color, x = 0, y = 0, z = 0, rotX = 0, rotZ = 0, studs = false }) {
  const m = box(w, h, d, color);
  m.position.set(x, y, z);
  m.rotation.x = rotX;
  m.rotation.z = rotZ;
  parent.add(m);
  if (studs) addStuds(parent, w, d, color, y + h / 2);
  return m;
}

function dome(parent, { w, h, d, color, x = 0, y = 0, z = 0 }) {
  const m = new THREE.Mesh(new THREE.SphereGeometry(1, 24, 16), mat(color));
  m.scale.set(w / 2, h, d / 2);
  m.position.set(x, y, z);
  m.castShadow = true;
  m.receiveShadow = true;
  parent.add(m);
  return m;
}

function halfDisc(parent, { r, color, x, y, z, rotY = 0 }) {
  const m = new THREE.Mesh(new THREE.CircleGeometry(r, 20, 0, Math.PI), mat(color));
  m.position.set(x, y, z);
  m.rotation.y = rotY;
  parent.add(m);
  return m;
}

function wheel(parent, { x, y, z, r, w, color, hub }) {
  const g = new THREE.Group();
  const tire = cyl(r, r, w, color, 24);
  tire.rotation.z = Math.PI / 2;
  g.add(tire);
  const disc = cyl(r * 0.58, r * 0.58, w * 1.05, hub, 18);
  disc.rotation.z = Math.PI / 2;
  g.add(disc);
  const axle = cyl(r * 0.16, r * 0.16, w * 1.12, '#3a3a40', 12);
  axle.rotation.z = Math.PI / 2;
  g.add(axle);
  g.position.set(x, y, z);
  g.userData.spin = true;
  parent.add(g);
  return g;
}

function addWheels(group, look, r = 0.9, w = 0.78, xoff = 1.2, zoff = 1.45) {
  group.userData.wheels = [];
  for (const x of [-xoff, xoff]) {
    for (const z of [zoff, -zoff]) {
      group.userData.wheels.push(wheel(group, { x, y: r, z, r, w, color: look.wheel, hub: look.hub }));
    }
  }
}

function faceDecal(group, w, h, color, z, y, rotY = 0) {
  if (typeof document === 'undefined') return null;
  const tex = makeFaceTexture(color);
  const m = new THREE.Mesh(
    new THREE.PlaneGeometry(w, h),
    new THREE.MeshStandardMaterial({ map: tex, roughness: 0.5 })
  );
  m.position.set(0, y, z);
  m.rotation.y = rotY;
  group.add(m);
  return m;
}

// car2 — patchwork dumper truck: big yellow rounded nose, pale cabin, blue hump.
function buildTruck(g, look) {
  part(g, { w: 2.7, h: 0.8, d: 4.5, color: look.wheel, y: 1.5 });
  // rounded yellow nose at the front
  part(g, { w: 2.5, h: 1.4, d: 1.2, color: C.yellow, y: 2.15, z: 1.8 });
  dome(g, { w: 2.5, h: 1.35, d: 2.3, color: C.yellow, y: 2.55, z: 1.85 });
  // yellow tall cargo bricks just behind the nose
  for (const sx of [-0.62, 0.62]) {
    part(g, { w: 1.15, h: 1.75, d: 1.2, color: C.yellow, x: sx, y: 2.95, z: 0.55, studs: true });
  }
  // blue rounded hump
  part(g, { w: 2.4, h: 0.9, d: 1.35, color: C.blue, y: 2.5, z: -0.35, studs: true });
  // white rounded block
  part(g, { w: 2.4, h: 0.85, d: 1.15, color: C.white, y: 2.5, z: -1.25 });
  // red block low at the rear
  part(g, { w: 2.35, h: 0.8, d: 0.9, color: C.red, y: 2.25, z: -1.95, studs: true });
  // pale mint tall cabin
  part(g, { w: 2.0, h: 2.15, d: 1.55, color: C.mint, y: 3.25, z: -1.25 });
  part(g, { w: 1.0, h: 0.7, d: 0.9, color: C.green, x: -0.75, y: 1.55, z: -1.5 });
  part(g, { w: 1.0, h: 0.6, d: 0.9, color: C.orange, x: 0.75, y: 1.5, z: -1.5 });
  addWheels(g, look, 0.9, 0.82);
}

// car3 — sleek light-blue sports car with black wheels, white hubs, teal spinner.
function buildSports(g, look) {
  part(g, { w: 2.2, h: 0.7, d: 3.7, color: C.lightBlue, y: 1.4 });
  // rounded fenders
  for (const z of [1.15, -1.15]) {
    dome(g, { w: 2.5, h: 0.55, d: 1.7, color: C.lightBlue, y: 1.45, z });
  }
  // sloping hood and rear deck
  part(g, { w: 2.05, h: 0.55, d: 1.7, color: C.lightBlue, y: 1.75, z: 1.0, rotX: -0.3 });
  part(g, { w: 2.05, h: 0.55, d: 1.5, color: C.lightBlue, y: 1.8, z: -1.0, rotX: 0.28 });
  // cockpit side walls
  for (const x of [-1.0, 1.0]) part(g, { w: 0.32, h: 0.7, d: 1.5, color: C.lightBlue, x, y: 2.0, z: 0.0 });
  // rear deck studs
  part(g, { w: 1.1, h: 0.3, d: 0.9, color: C.lightBlue, y: 2.15, z: -1.35, studs: true });
  // teal spinner stack + lime cap
  for (let i = 0; i < 4; i++) {
    const ring = cyl(0.86, 0.9, 0.14, i % 2 ? C.darkTeal : C.teal, 20);
    ring.position.set(0, 2.15 + i * 0.17, -0.1);
    g.add(ring);
  }
  part(g, { w: 1.05, h: 0.34, d: 0.9, color: C.lime, y: 3.0, z: -0.1, studs: true });
  // little tail pipe
  const pipe = cyl(0.16, 0.16, 0.7, C.lightBlue, 12);
  pipe.rotation.z = Math.PI / 2;
  pipe.position.set(-1.15, 1.7, -1.5);
  g.add(pipe);
  addWheels(g, look, 0.86, 0.8);
}

// car4 — colourful camper: layered stripes, red roof wedge, big yellow rounded front.
function buildCamper(g, look) {
  part(g, { w: 2.6, h: 0.75, d: 4.4, color: C.lightBlue, y: 1.4 });
  part(g, { w: 2.6, h: 0.55, d: 4.35, color: C.blue, y: 1.95 });
  part(g, { w: 2.6, h: 0.55, d: 4.35, color: C.white, y: 2.45 });
  // body row: rear light-blue, front yellow
  part(g, { w: 2.55, h: 1.0, d: 1.9, color: C.lightBlue, y: 3.05, z: -1.0, studs: true });
  part(g, { w: 2.55, h: 1.0, d: 1.5, color: C.yellow, y: 3.05, z: 0.45 });
  // red roof wedge
  part(g, { w: 2.6, h: 0.85, d: 2.4, color: C.red, y: 3.75, z: -0.5, rotX: 0.05 });
  part(g, { w: 2.6, h: 0.6, d: 0.9, color: C.red, y: 3.55, z: 0.8, rotX: -0.28 });
  // big rounded yellow front
  part(g, { w: 2.5, h: 1.1, d: 1.0, color: C.yellow, y: 2.3, z: 1.75 });
  dome(g, { w: 2.5, h: 1.15, d: 2.1, color: C.yellow, y: 2.6, z: 1.8 });
  part(g, { w: 1.15, h: 0.5, d: 0.9, color: C.yellow, y: 3.6, z: 1.0, studs: true });
  addWheels(g, look, 0.86, 0.8);
}

// car6 — smiley van: green chassis, blue arch body, green round roof, yellow face cab.
function buildVan(g, look) {
  part(g, { w: 2.5, h: 0.75, d: 4.3, color: C.green, y: 1.45 });
  // blue body block with arch on each side
  part(g, { w: 2.35, h: 1.7, d: 2.0, color: C.blue, y: 2.7, z: -0.55 });
  for (const rotY of [Math.PI / 2, -Math.PI / 2]) {
    halfDisc(g, { r: 0.75, color: C.darkTeal, x: rotY > 0 ? 1.19 : -1.19, y: 1.85, z: -0.55, rotY });
  }
  // green rounded roof
  dome(g, { w: 2.45, h: 0.9, d: 2.1, color: C.green, y: 3.45, z: -0.55 });
  part(g, { w: 2.3, h: 0.5, d: 1.9, color: C.green, y: 3.5, z: -0.55, studs: true });
  // yellow face cab at the front
  part(g, { w: 2.3, h: 1.5, d: 1.5, color: C.yellow, y: 2.6, z: 1.45 });
  part(g, { w: 2.3, h: 0.7, d: 1.2, color: C.yellow, y: 3.55, z: 1.5, rotX: -0.35 });
  faceDecal(g, 1.5, 1.25, C.yellow, 2.26, 2.55);
  addWheels(g, look, 0.82, 0.78);
}

// car7 — smiley green pick-up: yellow face cab, big pale cargo box behind.
function buildPickup(g, look) {
  part(g, { w: 2.4, h: 0.75, d: 4.3, color: C.green, y: 1.45 });
  // pale cargo box at the rear
  part(g, { w: 2.3, h: 1.9, d: 2.2, color: C.paleGreen, y: 2.85, z: -1.05, studs: true });
  // yellow face cab at the front
  part(g, { w: 2.25, h: 1.55, d: 1.6, color: C.yellow, y: 2.6, z: 1.4 });
  part(g, { w: 2.25, h: 0.65, d: 1.0, color: C.yellow, y: 3.5, z: 1.5, rotX: -0.35 });
  faceDecal(g, 1.45, 1.2, C.yellow, 2.21, 2.55);
  part(g, { w: 1.1, h: 0.5, d: 0.8, color: C.green, y: 1.7, z: 2.0 });
  addWheels(g, look, 0.82, 0.78);
}

// car8 / car9 — blocky racers: light-blue base, stripes, yellow+blue body, red roof,
// tall yellow column (rear for car8, front+side outrigger for car9).
function buildRacer(g, look, variant) {
  part(g, { w: 2.5, h: 0.7, d: 4.3, color: C.lightBlue, y: 1.4 });
  part(g, { w: 2.5, h: 0.55, d: 4.25, color: C.blue, y: 1.9 });
  part(g, { w: 2.5, h: 0.55, d: 4.25, color: C.white, y: 2.4 });
  // body row: yellow block + blue block
  const rearYellow = variant === 'car8';
  part(g, {
    w: 2.5, h: 1.0, d: 1.8, y: 3.0, z: -0.85,
    color: rearYellow ? C.yellow : C.lightBlue, studs: true,
  });
  part(g, {
    w: 2.5, h: 1.0, d: 1.6, y: 3.0, z: 0.75,
    color: rearYellow ? C.blue : C.yellow,
  });
  // red roof wedge
  part(g, { w: 2.55, h: 0.85, d: 2.0, color: C.red, y: 3.7, z: -0.15 });
  part(g, { w: 2.55, h: 0.6, d: 0.9, color: C.red, y: 3.5, z: 1.05, rotX: -0.28 });

  const colZ = variant === 'car8' ? -1.55 : 1.05;
  part(g, { w: 1.1, h: 2.2, d: 1.0, color: C.yellow, y: 4.2, z: colZ, studs: true });

  if (variant === 'car9') {
    // side outrigger block under the front column
    part(g, { w: 1.0, h: 0.7, d: 1.0, color: C.blue, x: 1.55, y: 2.9, z: 1.05 });
  }
  addWheels(g, look, 0.86, 0.8);
}

const BUILDERS = {
  truck: (g, l) => buildTruck(g, l),
  sports: (g, l) => buildSports(g, l),
  camper: (g, l) => buildCamper(g, l),
  van: (g, l) => buildVan(g, l),
  pickup: (g, l) => buildPickup(g, l),
  racer: (g, l) => buildRacer(g, l, 'car8'),
  racer2: (g, l) => buildRacer(g, l, 'car9'),
};

export function buildCarMesh(spec) {
  const group = new THREE.Group();
  BUILDERS[spec.look.style](group, spec.look);
  group.userData.spec = spec;
  return group;
}

const brickCache = new Map();
export function listBricks(spec) {
  if (brickCache.has(spec.id)) return brickCache.get(spec.id);
  const bricks = [];
  const g = { userData: {}, add: (m) => bricks.push(m) };
  BUILDERS[spec.look.style](g, spec.look);
  const result = bricks.map((m) => ({
    type: m.userData?.spin || m.isGroup ? 'wheel' : (m.geometry?.type || 'mesh'),
    color: m.material?.color?.getHexString?.() || null,
    pos: { x: m.position.x, y: m.position.y, z: m.position.z },
  }));
  brickCache.set(spec.id, result);
  return result;
}
