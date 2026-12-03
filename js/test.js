// test.js — Node test suite for the Stage 1 Factor subset interpreter.
// Run: node js/test.js
'use strict';
const assert = require('node:assert');
const { createInterpreter } = require('./factor.js');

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
  assert.deepStrictEqual(f.stack, [3.375], 'paren-named word (ratio^): (3/2)^3');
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
check('3 [ 7 ] replicate', [[7, 7, 7]], 'replicate');
check('{ { 1 1 } { 9/8 1 } } [ first ] map', [[1, 1.125]], 'nested arrays + map first');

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

// :: definitions are parsed and stored, but refuse to run in Stage 1
{
  const f = createInterpreter();
  f.run(':: later ( a -- b ) a ;');
  assert.throws(() => f.run('1 later'), /Stage 2/);
  passed++;
}

console.log('factor.js Stage 1: all ' + passed + ' tests passed');
