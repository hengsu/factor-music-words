// test.js — Node test suite for the Stage 1 Factor subset interpreter.
// Run: node js/test.js
'use strict';
const assert = require('node:assert');
const { createInterpreter, Rat } = require('./factor.js');
const R = (n, d) => new Rat(BigInt(n), BigInt(d));

let passed = 0;
function check(source, expected, note) {
  const f = createInterpreter();
  f.run(source);
  assert.deepStrictEqual(f.stack, expected, note + ' :: ' + source);
  passed++;
}
function checkOutput(source, expected, note) {
  const f = createInterpreter();
  f.run(source);
  assert.deepStrictEqual(f.output, expected, note + ' :: ' + source);
  passed++;
}

// arithmetic
check('3 4 +', [7], 'add');
check('3 4 + 2 *', [14], 'add-mul');
check('10 3 -', [7], 'sub');
check('9/8 8 *', [9], 'rational literal (Stage 1 float)');
check('7 2 mod', [1], 'mod');
check('5 neg', [-5], 'neg');
check('3 7 min', [3], 'min');
check('3 7 max', [7], 'max');
check('4 1- ', [3], '1-');
check('4 sq', [16], 'sq');

// comparisons and logic
check('3 4 <', [true], 'lt');
check('3 3 <=', [true], 'le');
check('3 4 =', [false], 'eq');
check('3 4 /=', [true], 'ne');
check('0 zero?', [true], 'zero?');
check('t f or', [true], 'or');
check('t not', [false], 'not');

// shuffles
check('1 2 swap', [2, 1], 'swap');
check('1 2 over', [1, 2, 1], 'over');
check('1 2 nip', [2], 'nip');
check('1 2 tuck', [2, 1, 2], 'tuck');
check('1 2 3 rot', [2, 3, 1], 'rot');
check('1 2 3 -rot', [3, 1, 2], '-rot');
check('1 2 2dup', [1, 2, 1, 2], '2dup');
check('1 2 3 4 2swap', [3, 4, 1, 2], '2swap');
check('1 2 3 pick', [1, 2, 3, 1], 'pick');
check('5 dup *', [25], 'dup');

// definitions and recursion
check(': square ( n -- n2 ) dup * ; 5 square', [25], 'define square');
check(': fact ( n -- n! ) dup 1 <= [ drop 1 ] [ dup 1 - fact * ] if ; 5 fact', [120], 'recursion fact');
// a parenthesised word name, (ratio^), with its real music.forms body
{
  const f = createInterpreter();
  f.run(': (ratio^) ( ratio k -- ratio^k ) swap <array> 1 [ * ] reduce ;');
  f.run('3/2 3 (ratio^)');
  assert.deepStrictEqual(f.stack, [R(27, 8)], 'paren-named word (ratio^): (3/2)^3 = 27/8 exactly');
  passed++;
}

// quotations and combinators
check('[ 3 4 + ] call', [7], 'call');
check('t [ 1 ] [ 2 ] if', [1], 'if true');
check('f [ 1 ] [ 2 ] if', [2], 'if false');
check('5 dup 3 > [ "big" ] [ "small" ] if', [5, 'big'], 'if with string');
check('t [ 9 ] when', [9], 'when');
check('f [ 9 ] unless', [9], 'unless');
check('10 3 [ 2 * ] dip', [20, 3], 'dip');
check('5 [ 1 + ] keep', [6, 5], 'keep');
check('5 [ 1 + ] [ 2 * ] bi', [6, 10], 'bi');
check('3 4 [ 1 + ] bi@', [4, 5], 'bi@');
check('5 { [ 1 + ] [ 2 * ] } cleave', [6, 10], 'cleave');
check('4 3 [ + ] curry call', [7], 'curry');
check('5 [ 1 + ] [ 2 * ] compose call', [12], 'compose');
check('0 3 [ 1 + ] times', [3], 'times');

// sequences
check('{ 1 2 3 } length', [3], 'length');
check('{ 1 2 3 } first', [1], 'first');
check('{ 1 2 3 } second', [2], 'second');
check('{ 1 2 3 } rest', [[2, 3]], 'rest');
check('0 { 1 2 3 } nth', [1], 'nth index-first');
check('2 { 1 2 3 } nth', [3], 'nth 2');
check('{ 1 2 } { 3 } append', [[1, 2, 3]], 'append');
check('{ 1 2 3 } reverse', [[3, 2, 1]], 'reverse');
check('{ { 1 2 } { 3 } } concat', [[1, 2, 3]], 'concat');
check('{ } empty?', [true], 'empty?');
check('2 { 1 2 3 } member?', [true], 'member?');
check('{ 1 2 } 3 suffix', [[1, 2, 3]], 'suffix');
check('1 2 2array', [[1, 2]], '2array');
check('7 1array', [[7]], '1array');
check('3 9 <array>', [[9, 9, 9]], '<array>');
check('4 <iota>', [[0, 1, 2, 3]], '<iota>');
check('{ 1 2 3 4 } [ 2 * ] map', [[2, 4, 6, 8]], 'map');
check('{ 1 2 3 4 5 } [ 2 mod 0 = ] filter', [[2, 4]], 'filter');
check('{ 1 2 3 } 0 [ + ] reduce', [6], 'reduce');
check('{ 10 10 10 } [ + ] map-index', [[10, 11, 12]], 'map-index');
check('1 2 3 3 narray', [[1, 2, 3]], 'narray');
check('{ 7 8 9 } third', [9], 'third');
check('{ 7 8 9 } first3', [7, 8, 9], 'first3');
check('3 [ 7 ] replicate', [[7, 7, 7]], 'replicate');
check('{ { 1 1 } { 9/8 1 } } [ first ] map', [[1, R(9, 8)]], 'nested arrays + map first');

// strings, comments, headers
check('"hello" length', [5], 'string length');
check('! a comment\n3 4 + ! trailing', [7], 'comments');
{
  const f = createInterpreter();
  f.run('USING: kernel sequences ;\nIN: scratchpad\n: double ( n -- m ) 2 * ;');
  f.run('21 double');
  assert.deepStrictEqual(f.stack, [42], 'USING:/IN: headers');
  passed++;
}
checkOutput('3 4 + .', ['7'], 'dot output');
checkOutput('{ 1 2 } .', ['{ 1 2 }'], 'dot array');
checkOutput('1 2 .s', ['<2> 1 2'], 'dot-s');

// ---------- Stage 2: exact rationals ----------
check('9/8 9/8 +', [R(9, 4)], 'rat add');
check('1/2 1/3 +', [R(5, 6)], 'rat add 2');
check('1/2 1/3 -', [R(1, 6)], 'rat sub');
check('2 3/4 *', [R(3, 2)], 'int * rat');
check('3 2 /', [R(3, 2)], 'exact division');
check('4 2 /', [2], 'division that comes out integer');
check('3/4 2 /', [R(3, 8)], 'rat / int');
check('2/4', [R(1, 2)], 'literal reduction');
check('2/4 1/2 =', [true], 'rat equality after reduction');
check('1/3 1/2 <', [true], 'rat compare');
check('7/2 7/3 max', [R(7, 2)], 'rat max');
check('7/2 1/2 mod', [0], 'rat mod');
check('-7/2 2 mod', [R(1, 2)], 'rat mod floored');
check('9/8 >float', [1.125], '>float');
check('1/10 1/10 + 1/5 =', [true], 'exactness: 1/10+1/10 = 1/5 (floats would fail)');
checkOutput('9/8 .', ['9/8'], 'rat prints as n/d');
checkOutput('27/8 .', ['27/8'], 'rat print 2');

// ---------- Stage 2: :: locals ----------
check(':: add2 ( a b -- c ) a b + ; 3 4 add2', [7], ':: basic locals');
check(':: swap-add ( a b -- c ) b a + ; 3 4 swap-add', [7], ':: local order');
check(':: scale-all ( phrase f -- phrase\' ) phrase [ f * ] map ; { 1 2 3 } 10 scale-all',
  [[10, 20, 30]], ':: quotation captures a local');
check(':: f2 ( first -- y ) first 10 + ; 5 f2', [15], ':: local shadows a word name');
check(':: twice ( x -- y ) x x + ; :: quad ( x -- y ) x twice twice ; 3 quad',
  [12], ':: words calling :: words');
check(':: pick-note ( note ratio -- note\' ) note first ratio * note second 2array ; { 3/2 2 } 2 pick-note',
  [[3, 2]], ':: transpose-note shape');

// ---------- Stage 2: the whole music vocabulary on the real file ----------
{
  const fs = require('node:fs');
  const path = require('node:path');
  const candidates = [
    path.join(__dirname, '..', '..', 'factor-music-words', 'music', 'music.factor'),
    '/home/hatch/workspace/factor-music-words/music/music.factor',
  ];
  const musicPath = candidates.find((p) => fs.existsSync(p));
  if (musicPath) {
    const src = fs.readFileSync(musicPath, 'utf8');
    const J = '{ { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } }';
    const f = createInterpreter();
    f.run(src);
    f.run(J + ' total-dur');
    assert.deepStrictEqual(f.stack, [4], 'music: total-dur jacques1 = 4');
    f.reset();
    f.run(J + ' 3/2 up [ pitch ] map');
    assert.deepStrictEqual(f.stack, [[R(3, 2), R(27, 16), R(15, 8), R(3, 2)]],
      'music: pitches of up 3/2 (Lean-verified values)');
    f.reset();
    f.run(J + ' 3/2 augment total-dur');
    assert.deepStrictEqual(f.stack, [6], 'music: total-dur of augment 3/2 = 6');
    f.reset();
    f.run(J + ' retro [ pitch ] map');
    assert.deepStrictEqual(f.stack, [[1, R(5, 4), R(9, 8), 1]], 'music: retro pitches');
    f.reset();
    f.run(J + ' 1 freqs');
    assert.deepStrictEqual(f.stack, [[1, 1.125, 1.25, 1]], 'music: freqs at base 1 (via >float)');
    f.reset();
    f.run(J + ' 3/2 up 1 freqs');
    assert.deepStrictEqual(f.stack, [[1.5, 1.6875, 1.875, 1.5]], 'music: freqs of up 3/2');
    passed += 6;
  } else {
    console.log('(music.factor not found; skipped the music vocabulary checks)');
  }
}

console.log('factor.js Stage 1+2: all ' + passed + ' tests passed');
