// Offline reference generator. Uses Node's built-in TypeScript erasure, no npm.
// This file never loads or records expectations from the Godot implementation.
import { registerHooks } from 'node:module';
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { pathToFileURL } from 'node:url';
import { createHash } from 'node:crypto';

const root = resolve(import.meta.dirname, '..');
const source = existsSync(resolve(root, 'legacy/web/src')) ? 'legacy/web/src' : 'src';
registerHooks({ resolve(specifier, context, next) {
  try { return next(specifier, context); }
  catch (error) {
    if (specifier.startsWith('.') && !/\.[a-z]+$/i.test(specifier)) return next(specifier + '.ts', context);
    throw error;
  }
} });
const load = path => import(pathToFileURL(resolve(root, source, path)).href);
const arena = await load('arena/sim/engine.ts');
const classic = await load('game/engine.ts');
const { CARDS } = await load('arena/shared/card-catalog.ts');
// JSON normally erases Infinity/NaN into null; preserve reference sentinels.
const copy = x => JSON.parse(JSON.stringify(x, (_key, value) =>
  typeof value === 'number' && !Number.isFinite(value) ? { $number: String(value) } : value));
const cases = [];
function record(name, kind, state, commands) {
  const initial = copy(state), steps = [];
  for (const command of commands) {
    let result = null;
    if (command.op === 'advance') {
      if (kind === 'arena') arena.advanceArena(state, command.seconds);
      else classic.advanceBattle(state, command.seconds);
    } else if (command.op === 'toggle') {
      (kind === 'arena' ? arena.toggleArena : classic.toggleBattle)(state);
    } else if (command.op === 'play') {
      const card = CARDS.find(c => c.id === state.hand[0].cardId);
      const payment = arena.findPayment(state, card.cost) ?? [];
      result = arena.playCard(state, state.hand[0].id, command.target, payment);
    } else if (command.op === 'choose') {
      result = arena.chooseDeliberation(state, state.pendingDeliberation, command.index);
    } else if (command.op === 'redraw') {
      result = arena.redrawStones(state, state.hand[0].id, state.stones.slice(0, command.count).map(s => s.id));
    } else if (command.op === 'cheat') result = classic.useCheat(state, command.targetId);
    steps.push({ command, result, expected: copy(state) });
  }
  cases.push({ name, kind, initial, steps });
}
for (const seed of [42, 2026, 73021]) {
  const state = arena.createArena(seed);
  record(`arena-seed-${seed}`, 'arena', state, [{op:'toggle'}, ...[1/30, .5, 5, 30, 300].map(seconds => ({op:'advance',seconds}))]);
}
for (const card of CARDS) {
  const state = arena.createArena(42);
  state.status = 'paused';
  state.hand = [{ id:state.nextId++, cardId:card.id }];
  state.stones = ['yellow','blue','green','black','red'].flatMap(color => Array.from({length:5}, () => ({id:state.nextId++, color})));
  state.fighters.forEach((fighter, i) => {
    fighter.x = i === 0 ? 0 : 5;
    fighter.y = i === 0 ? 0 : i * .15;
    fighter.nextAttack = 9999;
    fighter.speed = 0;
  });
  state.fighters[0].hp -= 5;
  const commands = [{op:'play',target:{fighterId:state.fighters[0].id,x:0,y:0}}];
  if (card.id === 'deliberate') commands.push({op:'choose',index:1});
  commands.push({op:'advance',seconds:1},{op:'toggle'}, ...[.7,3,6].map(seconds => ({op:'advance',seconds})));
  record(`card-${card.id}`, 'arena', state, commands);
}
record('redraw-cooldown', 'arena', {...arena.createArena(2026),status:'paused'}, [
  {op:'redraw',count:2},{op:'redraw',count:1},{op:'advance',seconds:5},{op:'toggle'},
  {op:'advance',seconds:3.1},{op:'redraw',count:1},
]);
for (const mode of ['duel','melee']) for (const seed of [42,2026]) {
  const state = classic.createBattle(mode, seed);
  state.units[0].hp -= 20;
  record(`classic-${mode}-${seed}`, 'classic', state, [{op:'toggle'},
    {op:'cheat',targetId:state.units[0].id}, ...[.05,.5,5,30,400].map(seconds=>({op:'advance',seconds}))]);
}
const body = {
  sourceCommit:'c9f520f17c9fa7b78d6544618bdfb660a1879467',
  source:'Original TypeScript engines, offline Node built-in type erasure',
  balanceSha256:createHash('sha256').update(readFileSync(resolve(root,source,'arena/data/arena-balance.json'))).digest('hex'),
  cases,
};
const target = resolve(root, 'tests/parity/fixtures.json');
mkdirSync(dirname(target), {recursive:true});
writeFileSync(target, JSON.stringify(body) + '\n');
console.log(`${cases.length} reference cases; ${Buffer.byteLength(JSON.stringify(body))} bytes`);
