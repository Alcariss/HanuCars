// Reusable "Duplo Re-Volt" intro screen.
// Drop this folder on any static server and open index.html.
// Hook your own start logic where it dispatches the "intro:play" event.
import * as THREE from './lib/three.module.js';
import { CARS } from './config.js';
import { buildCarMesh } from './carFactory.js';

const app = document.getElementById('app');
const ui = document.getElementById('ui');

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
renderer.setSize(innerWidth, innerHeight);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
app.appendChild(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color('#12344c');

const camera = new THREE.PerspectiveCamera(42, innerWidth / innerHeight, 0.1, 200);

scene.add(new THREE.HemisphereLight('#eaf7ff', '#2a4a3a', 2.2));
const sun = new THREE.DirectionalLight('#fff6e0', 2.6);
sun.position.set(7, 14, 9);
sun.castShadow = true;
sun.shadow.mapSize.set(1024, 1024);
Object.assign(sun.shadow.camera, { left: -12, right: 12, top: 12, bottom: -12, near: 1, far: 45 });
scene.add(sun);

const pedestal = new THREE.Mesh(
  new THREE.CylinderGeometry(4.4, 4.8, 0.6, 40),
  new THREE.MeshStandardMaterial({ color: '#1d3a52', roughness: 0.6 })
);
pedestal.position.y = -0.35;
pedestal.receiveShadow = true;
scene.add(pedestal);

const ring = new THREE.Mesh(
  new THREE.TorusGeometry(4.6, 0.18, 12, 48),
  new THREE.MeshStandardMaterial({ color: '#ffe14d', roughness: 0.4 })
);
ring.rotation.x = Math.PI / 2;
scene.add(ring);

let car = null;
let angle = 0.6;
let selected = CARS.find((c) => c.id === 'car3') || CARS[0];

function setCar(spec) {
  selected = spec;
  if (car) {
    scene.remove(car);
    car.traverse?.((o) => {
      if (o.geometry) o.geometry.dispose();
    });
  }
  car = buildCarMesh(spec);
  car.scale.setScalar(1.1);
  scene.add(car);
  for (const chip of ui.querySelectorAll('.chip')) {
    chip.classList.toggle('active', chip.dataset.id === spec.id);
  }
}

function buildUi() {
  const wrap = document.createElement('div');
  wrap.className = 'title-wrap';
  wrap.innerHTML = `
    <h1>DUPLO <span>RE-VOLT</span></h1>
    <p>Your LEGO Duplo toy cars, brought to life and ready to race.</p>
    <button class="big-btn">PLAY</button>
    <div class="controls">Drive: <kbd>WASD</kbd> / <kbd>Arrows</kbd> &nbsp; Drift: <kbd>Space</kbd> &nbsp; Weapon: <kbd>E</kbd></div>
    <div class="controls" style="font-size:12px;opacity:0.5">Unofficial fan project. Not affiliated with LEGO or Acclaim. Keyboard or gamepad.</div>
    <div class="chips"></div>
  `;
  const chips = wrap.querySelector('.chips');
  for (const spec of CARS) {
    const chip = document.createElement('button');
    chip.className = 'chip';
    chip.dataset.id = spec.id;
    chip.innerHTML = `<span class="swatch" style="background:${spec.look.body}"></span>${spec.name}`;
    chip.addEventListener('click', () => setCar(spec));
    chips.appendChild(chip);
  }
  wrap.querySelector('.big-btn').addEventListener('click', () => {
    wrap.classList.add('hidden');
    window.dispatchEvent(new CustomEvent('intro:play', { detail: { car: selected } }));
    setTimeout(() => { location.href = 'game/?car=' + encodeURIComponent(selected.id); }, 400);
  });
  ui.appendChild(wrap);
}

buildUi();
setCar(selected);

addEventListener('resize', () => {
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(innerWidth, innerHeight);
});

renderer.setAnimationLoop(() => {
  angle += 0.004;
  camera.position.set(Math.sin(angle) * 20, 9, Math.cos(angle) * 20);
  camera.lookAt(0, 2.3, 0);
  if (car) car.rotation.y += 0.008;
  renderer.render(scene, camera);
});
