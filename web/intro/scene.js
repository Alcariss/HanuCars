import * as THREE from './lib/three.module.js';

const STUD_COLORS = ['#f4c20d', '#d1302b', '#2f6fb0', '#8bc34a', '#f2eee2', '#7ec6dd'];

function drawStud(context, cx, cy, r) {
  const g = context.createRadialGradient(cx - r * 0.3, cy - r * 0.3, r * 0.1, cx, cy, r);
  g.addColorStop(0, 'rgba(255,255,255,0.55)');
  g.addColorStop(0.55, 'rgba(255,255,255,0.05)');
  g.addColorStop(1, 'rgba(0,0,0,0.28)');
  context.fillStyle = g;
  context.beginPath();
  context.arc(cx, cy, r, 0, Math.PI * 2);
  context.fill();
  context.strokeStyle = 'rgba(0,0,0,0.18)';
  context.lineWidth = r * 0.14;
  context.stroke();
}

function makeBaseplateTexture() {
  const size = 1024;
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = size;
  const ctx = canvas.getContext('2d');

  ctx.fillStyle = '#2f7d3a';
  ctx.fillRect(0, 0, size, size);
  for (let i = 0; i < 600; i++) {
    ctx.fillStyle = `rgba(${20 + Math.random() * 40}, ${90 + Math.random() * 50}, ${40 + Math.random() * 40}, 0.25)`;
    ctx.fillRect(Math.random() * size, Math.random() * size, 40, 40);
  }

  const cell = size / 8;
  ctx.strokeStyle = 'rgba(0,0,0,0.14)';
  ctx.lineWidth = 6;
  for (let i = 0; i <= 8; i++) {
    ctx.beginPath();
    ctx.moveTo(i * cell, 0);
    ctx.lineTo(i * cell, size);
    ctx.moveTo(0, i * cell);
    ctx.lineTo(size, i * cell);
    ctx.stroke();
  }
  for (let x = 0; x < 8; x++) {
    for (let y = 0; y < 8; y++) {
      drawStud(ctx, x * cell + cell / 2, y * cell + cell / 2, cell * 0.33);
    }
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(110, 110);
  tex.anisotropy = 8;
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

export function makeFaceTexture(bg = '#f4c20d') {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 256;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = bg;
  ctx.fillRect(0, 0, 256, 256);
  ctx.fillStyle = '#e8622c';
  ctx.beginPath();
  ctx.arc(128, 150, 74, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#1b1b1f';
  ctx.beginPath();
  ctx.ellipse(96, 108, 20, 30, -0.2, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#f2eee2';
  ctx.beginPath();
  ctx.arc(90, 98, 8, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = '#1b1b1f';
  ctx.lineWidth = 12;
  ctx.lineCap = 'round';
  ctx.beginPath();
  ctx.arc(118, 150, 44, 0.15 * Math.PI, 0.85 * Math.PI);
  ctx.stroke();
  ctx.fillStyle = '#e8622c';
  ctx.beginPath();
  ctx.arc(72, 150, 18, 0, Math.PI * 2);
  ctx.fill();
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

export function createScene(container) {
  const lite = new URLSearchParams(location.search).has('lite');
  const renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(lite ? 0.7 : Math.min(devicePixelRatio, 1.5));
  renderer.setSize(innerWidth, innerHeight);
  renderer.shadowMap.enabled = !lite;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.05;
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  container.appendChild(renderer.domElement);

  const scene = new THREE.Scene();
  scene.background = new THREE.Color('#8fd3e8');
  scene.fog = new THREE.Fog('#8fd3e8', 160, 320);

  const camera = new THREE.PerspectiveCamera(62, innerWidth / innerHeight, 0.1, 800);
  camera.position.set(0, 8, 18);

  const sky = new THREE.Mesh(
    new THREE.SphereGeometry(400, 24, 16),
    new THREE.ShaderMaterial({
      side: THREE.BackSide,
      uniforms: { top: { value: new THREE.Color('#4aa3d8') }, bottom: { value: new THREE.Color('#dff3f7') } },
      vertexShader: 'varying float h; void main(){ vec4 wp = modelMatrix*vec4(position,1.0); h = normalize(wp.xyz).y; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0); }',
      fragmentShader: 'varying float h; uniform vec3 top; uniform vec3 bottom; void main(){ gl_FragColor = vec4(mix(bottom, top, clamp(h*0.5+0.5,0.0,1.0)), 1.0); }',
    })
  );
  scene.add(sky);

  const hemi = new THREE.HemisphereLight('#eaf7ff', '#3d6b48', 1.6);
  scene.add(hemi);

  const sun = new THREE.DirectionalLight('#fff6e0', 2.4);
  sun.position.set(60, 110, 40);
  sun.castShadow = !lite;
  sun.shadow.mapSize.set(lite ? 512 : 1024, lite ? 512 : 1024);
  const s = 140;
  sun.shadow.camera.left = -s;
  sun.shadow.camera.right = s;
  sun.shadow.camera.top = s;
  sun.shadow.camera.bottom = -s;
  sun.shadow.camera.near = 1;
  sun.shadow.camera.far = 400;
  sun.shadow.bias = -0.0006;
  scene.add(sun);

  const ground = new THREE.Mesh(
    new THREE.PlaneGeometry(800, 800),
    new THREE.MeshStandardMaterial({ map: makeBaseplateTexture(), roughness: 0.95, metalness: 0 })
  );
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  scene.add(ground);

  function onResize() {
    camera.aspect = innerWidth / innerHeight;
    camera.updateProjectionMatrix();
    renderer.setSize(innerWidth, innerHeight);
  }
  addEventListener('resize', onResize);

  return { renderer, scene, camera, sun, STUD_COLORS };
}
