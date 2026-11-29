export const PALETTE = {
  yellow: '#f4c20d',
  red: '#d1302b',
  blue: '#2f6fb0',
  lightBlue: '#7ec6dd',
  paleBlue: '#a9d6e5',
  white: '#f2eee2',
  green: '#8bc34a',
  lime: '#b6d43a',
  paleGreen: '#cfe0c4',
  orange: '#e8622c',
  teal: '#1f9e8f',
  grey: '#8a8f98',
  black: '#1b1b1f',
};

export const CARS = [
  {
    id: 'car2',
    name: 'Dumper Truck',
    hint: 'Chunky cargo hauler',
    stats: { maxSpeed: 18, accel: 9, steer: 1.3, grip: 6, mass: 1.45 },
    look: { style: 'truck', body: PALETTE.lightBlue, roof: PALETTE.yellow, trim: PALETTE.red, wheel: PALETTE.yellow, hub: PALETTE.white },
  },
  {
    id: 'car3',
    name: 'Blue Bullet',
    hint: 'Sleek sports car, best handling',
    stats: { maxSpeed: 26, accel: 16, steer: 1.95, grip: 9.2, mass: 0.9 },
    look: { style: 'sports', body: PALETTE.lightBlue, roof: PALETTE.teal, trim: PALETTE.lime, wheel: PALETTE.black, hub: PALETTE.white },
  },
  {
    id: 'car4',
    name: 'Caravan',
    hint: 'Colourful road camper',
    stats: { maxSpeed: 19, accel: 9.5, steer: 1.35, grip: 6.1, mass: 1.35 },
    look: { style: 'camper', body: PALETTE.blue, roof: PALETTE.red, trim: PALETTE.white, wheel: PALETTE.paleBlue, hub: PALETTE.blue },
  },
  {
    id: 'car6',
    name: 'Smiley Hauler',
    hint: 'Friendly little van',
    stats: { maxSpeed: 20, accel: 10.5, steer: 1.45, grip: 6.6, mass: 1.2 },
    look: { style: 'van', body: PALETTE.blue, roof: PALETTE.green, trim: PALETTE.yellow, wheel: PALETTE.red, hub: PALETTE.lime },
  },
  {
    id: 'car7',
    name: 'Green Grazer',
    hint: 'Smiley farm pick-up',
    stats: { maxSpeed: 18.5, accel: 9.2, steer: 1.3, grip: 6.0, mass: 1.3 },
    look: { style: 'pickup', body: PALETTE.green, roof: PALETTE.yellow, trim: PALETTE.paleGreen, wheel: PALETTE.red, hub: PALETTE.lime },
  },
  {
    id: 'car8',
    name: 'Firebolt',
    hint: 'Tall blocky racer',
    stats: { maxSpeed: 24, accel: 14, steer: 1.7, grip: 8.0, mass: 1.0 },
    look: { style: 'racer', body: PALETTE.blue, roof: PALETTE.red, trim: PALETTE.yellow, wheel: PALETTE.paleBlue, hub: PALETTE.blue },
  },
  {
    id: 'car9',
    name: 'Sidewinder',
    hint: 'Racer with a side exhaust',
    stats: { maxSpeed: 25, accel: 15, steer: 1.8, grip: 8.1, mass: 1.0 },
    look: { style: 'racer2', body: PALETTE.blue, roof: PALETTE.red, trim: PALETTE.yellow, wheel: PALETTE.white, hub: PALETTE.blue },
  },
];

export function getCar(id) {
  const car = CARS.find((c) => c.id === id);
  if (!car) throw new Error(`Unknown car id: ${id}`);
  return car;
}

function roundedLoop(cx, cz, rx, rz, n) {
  const pts = [];
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2;
    pts.push({ x: +(cx + Math.cos(a) * rx).toFixed(2), z: +(cz + Math.sin(a) * rz).toFixed(2) });
  }
  return pts;
}

const waypoints = roundedLoop(0, 0, 78, 58, 16);

export const TRACK = {
  name: 'Brick Yard',
  width: 16,
  waypoints,
  checkpoints: [4, 8, 12, 0],
  ramps: [
    { x: waypoints[4].x, z: waypoints[4].z, dir: 'x' },
    { x: waypoints[12].x, z: waypoints[12].z, dir: 'x' },
  ],
  startLine: { x: waypoints[0].x, z: waypoints[0].z, index: 0 },
};
