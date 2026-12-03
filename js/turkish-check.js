// turkish-check.js — Stage 3 golden comparison.
// Runs examples/turkish-march.factor on the JS interpreter and
// compares the full event list (1,614 events) with the golden file
// produced by the real Factor interpreter (js/turkish-golden.txt,
// one "start midi dur" line per event, sorted).
// Run: node js/turkish-check.js
'use strict';
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const { createInterpreter } = require('./factor.js');

const exampleCandidates = [
  path.join(__dirname, '..', 'examples', 'turkish-march.factor'),
  '/home/hatch/workspace/factor-music-words/examples/turkish-march.factor',
];
const examplePath = exampleCandidates.find((p) => fs.existsSync(p));
assert.ok(examplePath, 'turkish-march.factor not found');
const goldenPath = path.join(__dirname, 'turkish-golden.txt');
assert.ok(fs.existsSync(goldenPath), 'turkish-golden.txt not found next to this script');

const f = createInterpreter();
f.run(fs.readFileSync(examplePath, 'utf8'));
f.run('score score-events');
assert.strictEqual(f.stack.length, 1, 'score-events should leave exactly one value');
const events = f.stack[0];
const lines = events.map((e) => e.map(String).join(' ')).sort();
const golden = fs.readFileSync(goldenPath, 'utf8').split('\n').filter((l) => l.length > 0);

assert.strictEqual(lines.length, 1614, 'event count should be 1614, got ' + lines.length);
assert.deepStrictEqual(lines, golden, 'event multiset differs from the Factor golden');
console.log('turkish-check: all 1,614 events match the Factor golden');
