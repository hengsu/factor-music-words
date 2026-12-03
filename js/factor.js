// factor.js — a minimal Factor subset interpreter in JavaScript.
// Route A, Stage 1 of the factor-js experiment (see js/README.md).
//
// Design: a tokeniser + structural parser for Factor source text,
// a dictionary of words, and a data-stack machine. Quotations are
// first-class values; user words are looked up at run time, so
// recursion works naturally. Numbers follow Factor's tower:
// integers are JavaScript numbers, rational literals and exact
// division produce Rat values (BigInt numerator/denominator,
// always reduced), and any operation involving a float falls back
// to JavaScript doubles. `::` words run with lexical locals;
// quotations capture the locals in scope where they were written.
//
// Works in Node.js (module.exports) and in the browser (global
// FactorJS). No dependencies.
'use strict';

class Quotation {
  constructor(body) { this.body = body; } // body: array of tokens
}

// Exact rational number: BigInt numerator/denominator, d > 0,
// always reduced. A Rat is never integer-valued by construction
// (ratCanon turns d == 1 results back into JavaScript integers).
function bgcd(a, b) {
  a = a < 0n ? -a : a; b = b < 0n ? -b : b;
  while (b) { const t = a % b; a = b; b = t; }
  return a;
}
class Rat {
  constructor(n, d) {
    if (d === 0n) throw new Error('division by zero');
    if (d < 0n) { n = -n; d = -d; }
    const g = bgcd(n, d) || 1n;
    this.n = n / g; this.d = d / g;
    Object.freeze(this);
  }
  add(o) { return new Rat(this.n * o.d + o.n * this.d, this.d * o.d); }
  sub(o) { return new Rat(this.n * o.d - o.n * this.d, this.d * o.d); }
  mul(o) { return new Rat(this.n * o.n, this.d * o.d); }
  div(o) {
    if (o.n === 0n) throw new Error('division by zero');
    return new Rat(this.n * o.d, this.d * o.n);
  }
  neg() { return new Rat(-this.n, this.d); }
  abs() { return this.n < 0n ? new Rat(-this.n, this.d) : this; }
  cmp(o) {
    const l = this.n * o.d, r = o.n * this.d;
    return l < r ? -1 : l > r ? 1 : 0;
  }
  floor() { // BigInt floor (d > 0)
    let q = this.n / this.d;
    if (this.n % this.d !== 0n && this.n < 0n) q -= 1n;
    return q;
  }
  toNumber() { return Number(this.n) / Number(this.d); }
}
function ratCanon(r) { return r.d === 1n ? Number(r.n) : r; }
const isNumVal = (v) => typeof v === 'number' || v instanceof Rat;
const isFloatVal = (v) => typeof v === 'number' && !Number.isInteger(v);
function toRatVal(v) { return v instanceof Rat ? v : new Rat(BigInt(v), 1n); }
function toFloatVal(v) { return v instanceof Rat ? v.toNumber() : v; }
// Binary numeric op across the tower: float wins, then Rat, then int.
function numBin(a, b, intOp, ratOp, floatOp) {
  if (isFloatVal(a) || isFloatVal(b)) return floatOp(toFloatVal(a), toFloatVal(b));
  if (a instanceof Rat || b instanceof Rat) return ratCanon(ratOp(toRatVal(a), toRatVal(b)));
  return intOp(a, b);
}
function numUn(a, intOp, ratOp, floatOp) {
  if (isFloatVal(a)) return floatOp(a);
  if (a instanceof Rat) return ratCanon(ratOp(a));
  return intOp(a);
}
function numCmp(a, b) {
  if (isFloatVal(a) || isFloatVal(b)) {
    const x = toFloatVal(a), y = toFloatVal(b);
    return x < y ? -1 : x > y ? 1 : 0;
  }
  if (a instanceof Rat || b instanceof Rat) return toRatVal(a).cmp(toRatVal(b));
  return a < b ? -1 : a > b ? 1 : 0;
}

// Tokens: { t: 'num'|'str'|'bool'|'word'|'quot'|'arr'|'val', v }
// 'arr' holds already-evaluated element values; 'val' wraps an
// arbitrary stack value (produced by curry/compose).

function tokenise(source) {
  const tokens = [];
  let i = 0;
  const n = source.length;
  const isDelim = (c) => /\s/.test(c) || '[]{}();'.includes(c) || c === '"';
  while (i < n) {
    const c = source[i];
    if (/\s/.test(c)) { i++; continue; }
    if (c === '!') { // comment to end of line (only at token start)
      while (i < n && source[i] !== '\n') i++;
      continue;
    }
    if (c === '"') {
      let j = i + 1, out = '';
      while (j < n && source[j] !== '"') {
        if (source[j] === '\\' && j + 1 < n) {
          const e = source[j + 1];
          out += e === 'n' ? '\n' : e === 't' ? '\t' : e;
          j += 2;
        } else { out += source[j]; j++; }
      }
      tokens.push({ t: 'str', v: out });
      i = j + 1;
      continue;
    }
    if ('[]{}();'.includes(c)) { tokens.push({ t: 'sym', v: c }); i++; continue; }
    let j = i;
    while (j < n && !isDelim(source[j])) j++;
    tokens.push({ t: 'raw', v: source.slice(i, j) });
    i = j;
  }
  return tokens;
}

const INT_RE = /^-?\d+$/;
const RAT_RE = /^(-?\d+)\/(\d+)$/;
const FLOAT_RE = /^-?(\d+\.\d*|\.\d+|\d+)([eE][+-]?\d+)?$/;

function classify(raw) {
  // Note: t/f are NOT classified here. They are word tokens, so a
  // :: local named f can shadow the false object (as in Factor);
  // callWord resolves bare t/f to the booleans.
  if (INT_RE.test(raw)) return { t: 'num', v: parseInt(raw, 10) };
  const m = RAT_RE.exec(raw);
  if (m) return { t: 'num', v: ratCanon(new Rat(BigInt(m[1]), BigInt(m[2]))) };
  if (FLOAT_RE.test(raw) && /\d/.test(raw)) return { t: 'num', v: parseFloat(raw) };
  return { t: 'word', v: raw };
}

// Structural parser over the raw token list.
class Parser {
  constructor(tokens) { this.toks = tokens; this.pos = 0; }
  peek() { return this.toks[this.pos]; }
  next() { return this.toks[this.pos++]; }
  atEnd() { return this.pos >= this.toks.length; }

  // Parse a sequence of code tokens until `stop` (a sym value) or EOF.
  parseCode(stop) {
    const out = [];
    while (!this.atEnd()) {
      const tk = this.next();
      if (tk.t === 'sym') {
        if (tk.v === stop) return out;
        if (tk.v === '[') { out.push({ t: 'quot', v: this.parseCode(']') }); continue; }
        if (tk.v === '{') { out.push({ t: 'arr', v: this.parseArray() }); continue; }
        if (tk.v === '(') {
          // (name) with a single token inside is a parenthesised word
          // name such as (ratio^); anything else is an effect or a
          // call( a -- b ) annotation and is skipped.
          const a = this.toks[this.pos], b = this.toks[this.pos + 1];
          if (a && a.t === 'raw' && b && b.t === 'sym' && b.v === ')') {
            this.pos += 2;
            out.push({ t: 'word', v: '(' + a.v + ')' });
          } else {
            this.skipEffect();
          }
          continue;
        }
        throw new Error('unexpected symbol in code: ' + tk.v);
      }
      if (tk.t === 'str') { out.push({ t: 'str', v: tk.v }); continue; }
      out.push(classify(tk.v));
    }
    if (stop) throw new Error('unexpected end of input, expected ' + stop);
    return out;
  }

  // Array literal elements are values, not code: numbers, strings,
  // booleans, nested arrays and quotations.
  parseArray() {
    const out = [];
    while (!this.atEnd()) {
      const tk = this.next();
      if (tk.t === 'sym') {
        if (tk.v === '}') return out;
        if (tk.v === '{') { out.push(this.parseArray()); continue; }
        if (tk.v === '[') { out.push(new Quotation(this.parseCode(']'))); continue; }
        throw new Error('unexpected symbol in array literal: ' + tk.v);
      }
      if (tk.t === 'str') { out.push(tk.v); continue; }
      if (tk.t === 'raw' && tk.v === 't') { out.push(true); continue; }
      if (tk.t === 'raw' && tk.v === 'f') { out.push(false); continue; }
      const c = classify(tk.v);
      if (c.t === 'word') throw new Error('bare word in array literal: ' + c.v);
      out.push(c.v);
    }
    throw new Error('unexpected end of input, expected }');
  }

  // Skip a balanced ( ... ) group (stack effect or annotation).
  skipEffect() {
    let depth = 1;
    while (!this.atEnd() && depth > 0) {
      const tk = this.next();
      if (tk.t === 'sym' && tk.v === '(') depth++;
      if (tk.t === 'sym' && tk.v === ')') depth--;
    }
  }

  // Read one effect group and return { ins, outs } name lists.
  readEffect() {
    const names = [];
    let depth = 1, seenDashDash = false;
    const ins = [], outs = [];
    while (!this.atEnd() && depth > 0) {
      const tk = this.next();
      if (tk.t === 'sym' && tk.v === '(') { depth++; continue; }
      if (tk.t === 'sym' && tk.v === ')') { depth--; continue; }
      if (tk.t === 'raw') {
        if (tk.v === '--') { seenDashDash = true; continue; }
        (seenDashDash ? outs : ins).push(tk.v);
      }
    }
    return { ins, outs };
  }
}

function deepEqual(a, b) {
  if (a === b) return true;
  if (isNumVal(a) && isNumVal(b)) return numCmp(a, b) === 0;
  if (Array.isArray(a) && Array.isArray(b)) {
    return a.length === b.length && a.every((x, i) => deepEqual(x, b[i]));
  }
  if (a instanceof Quotation && b instanceof Quotation) {
    return a.body.length === b.body.length; // Stage 1: shallow
  }
  return false;
}

function formatValue(v) {
  if (v instanceof Rat) return v.d === 1n ? String(v.n) : v.n + '/' + v.d;
  if (typeof v === 'number') return String(v);
  if (typeof v === 'string') return v;
  if (typeof v === 'boolean') return v ? 't' : 'f';
  if (Array.isArray(v)) return '{ ' + v.map(formatValue).join(' ') + ' }';
  if (v instanceof Quotation) return '[ ... ]';
  return String(v);
}

function createInterpreter() {
  const dict = new Map();
  const stack = [];
  const output = []; // lines produced by . / print / .s (for tests and the page)

  const push = (v) => { stack.push(v); };
  const pop = () => {
    if (stack.length === 0) throw new Error('data stack underflow');
    return stack.pop();
  };
  const peek = () => {
    if (stack.length === 0) throw new Error('data stack underflow');
    return stack[stack.length - 1];
  };
  const truthy = (v) => v !== false;

  // Lexical locals: the environment in scope for the tokens being
  // executed. Quotations capture it when they are pushed; called
  // words start from their own environment (or none).
  let currentEnv = null;

  function execTokens(tokens, env) {
    const prev = currentEnv;
    currentEnv = env || null;
    try {
      for (const tk of tokens) {
        switch (tk.t) {
          case 'num': case 'str': case 'bool': case 'val': push(tk.v); break;
          case 'arr': push(tk.v.slice()); break;
          case 'quot': {
            const q = new Quotation(tk.v);
            q.env = currentEnv;
            push(q);
            break;
          }
          case 'word':
            if (currentEnv && currentEnv.has(tk.v)) push(currentEnv.get(tk.v));
            else callWord(tk.v);
            break;
          default: throw new Error('bad token: ' + tk.t);
        }
      }
    } finally { currentEnv = prev; }
  }

  function callWord(name) {
    if (name === 't') { push(true); return; }
    if (name === 'f') { push(false); return; }
    const w = dict.get(name);
    if (!w) throw new Error('no word named: ' + name);
    if (w.kind === 'prim') { w.fn(); return; }
    if (w.locals) {
      const ins = w.effect.ins;
      const vals = [];
      for (let i = 0; i < ins.length; i++) vals.push(pop());
      vals.reverse();
      const env = new Map();
      ins.forEach((nm, i) => env.set(nm, vals[i]));
      execTokens(w.body, env);
      return;
    }
    execTokens(w.body, null);
  }

  function execQuot(q) {
    if (!(q instanceof Quotation)) throw new Error('expected a quotation');
    execTokens(q.body, q.env || null);
  }

  const prim = (name, fn) => dict.set(name, { kind: 'prim', fn });
  const binop = (name, f) => prim(name, () => { const b = pop(), a = pop(); push(f(a, b)); });
  const unop = (name, f) => prim(name, () => push(f(pop())));

  // ---- stack shuffles ----
  prim('dup', () => push(peek()));
  prim('drop', () => { pop(); });
  prim('swap', () => { const b = pop(), a = pop(); push(b); push(a); });
  prim('over', () => push(stack[stack.length - 2]));
  prim('nip', () => { const b = pop(); pop(); push(b); });
  prim('tuck', () => { const b = pop(), a = pop(); push(b); push(a); push(b); });
  prim('rot', () => { const c = pop(), b = pop(), a = pop(); push(b); push(c); push(a); });
  prim('-rot', () => { const c = pop(), b = pop(), a = pop(); push(c); push(a); push(b); });
  prim('2dup', () => { const a = stack[stack.length - 2], b = peek(); push(a); push(b); });
  prim('2drop', () => { pop(); pop(); });
  prim('2swap', () => { const d = pop(), c = pop(), b = pop(), a = pop(); push(c); push(d); push(a); push(b); });
  prim('pick', () => push(stack[stack.length - 3]));
  prim('clear', () => { stack.length = 0; });
  prim('depth', () => push(stack.length));

  // ---- arithmetic and comparison ----
  binop('+', (a, b) => numBin(a, b, (x, y) => x + y, (x, y) => x.add(y), (x, y) => x + y));
  binop('-', (a, b) => numBin(a, b, (x, y) => x - y, (x, y) => x.sub(y), (x, y) => x - y));
  binop('*', (a, b) => numBin(a, b, (x, y) => x * y, (x, y) => x.mul(y), (x, y) => x * y));
  binop('/', (a, b) => numBin(a, b,
    (x, y) => y !== 0 && x % y === 0 ? x / y : ratCanon(new Rat(BigInt(x), BigInt(y))),
    (x, y) => x.div(y), (x, y) => x / y));
  binop('mod', (a, b) => numBin(a, b,
    (x, y) => ((x % y) + y) % y,
    (x, y) => x.sub(y.mul(new Rat(x.div(y).floor(), 1n))),
    (x, y) => x - y * Math.floor(x / y)));
  binop('min', (a, b) => numCmp(a, b) <= 0 ? a : b);
  binop('max', (a, b) => numCmp(a, b) >= 0 ? a : b);
  unop('neg', (a) => numUn(a, (x) => -x, (x) => x.neg(), (x) => -x));
  unop('abs', (a) => numUn(a, (x) => Math.abs(x), (x) => x.abs(), (x) => Math.abs(x)));
  unop('1+', (a) => numBin(a, 1, (x, y) => x + y, (x, y) => x.add(y), (x, y) => x + y));
  unop('1-', (a) => numBin(a, 1, (x, y) => x - y, (x, y) => x.sub(y), (x, y) => x - y));
  unop('sq', (a) => numUn(a, (x) => x * x, (x) => x.mul(x), (x) => x * x));
  binop('<', (a, b) => numCmp(a, b) < 0);
  binop('<=', (a, b) => numCmp(a, b) <= 0);
  binop('>', (a, b) => numCmp(a, b) > 0);
  binop('>=', (a, b) => numCmp(a, b) >= 0);
  binop('=', (a, b) => deepEqual(a, b));
  binop('/=', (a, b) => !deepEqual(a, b));
  unop('zero?', (a) => a instanceof Rat ? a.n === 0n : a === 0);
  unop('even?', (a) => a instanceof Rat ? false : a % 2 === 0);
  unop('odd?', (a) => a instanceof Rat ? false : a % 2 !== 0);
  unop('>float', (a) => a instanceof Rat ? a.toNumber() : a);
  unop('ceiling', (a) => numUn(a, (x) => x, (x) => Number(-x.neg().floor()), (x) => Math.ceil(x)));
  unop('floor', (a) => numUn(a, (x) => x, (x) => Number(x.floor()), (x) => Math.floor(x)));

  // ---- logic ----
  binop('and', (a, b) => truthy(a) && truthy(b));
  binop('or', (a, b) => truthy(a) || truthy(b));
  unop('not', (a) => !truthy(a));

  // ---- sequences (JS arrays) ----
  const seq = (v) => { if (!Array.isArray(v)) throw new Error('expected a sequence'); return v; };
  unop('length', (a) => typeof a === 'string' ? a.length : seq(a).length);
  unop('first', (a) => seq(a)[0]);
  unop('second', (a) => seq(a)[1]);
  unop('third', (a) => seq(a)[2]);
  unop('fourth', (a) => seq(a)[3]);
  prim('first2', () => { const s = seq(pop()); push(s[0]); push(s[1]); });
  prim('first3', () => { const s = seq(pop()); push(s[0]); push(s[1]); push(s[2]); });
  prim('first4', () => { const s = seq(pop()); push(s[0]); push(s[1]); push(s[2]); push(s[3]); });
  unop('rest', (a) => seq(a).slice(1));
  prim('nth', () => { const s = pop(), n = pop(); push(seq(s)[n]); }); // ( n seq -- elt )
  binop('append', (a, b) => seq(a).concat(seq(b)));
  unop('reverse', (a) => seq(a).slice().reverse());
  unop('concat', (a) => seq(a).reduce((acc, s) => acc.concat(seq(s)), []));
  unop('empty?', (a) => typeof a === 'string' ? a.length === 0 : seq(a).length === 0);
  prim('member?', () => { const s = pop(), elt = pop(); push(seq(s).some((x) => deepEqual(x, elt))); });
  prim('suffix', () => { const elt = pop(), s = seq(pop()); push(s.concat([elt])); });
  prim('1array', () => push([pop()]));
  prim('2array', () => { const b = pop(), a = pop(); push([a, b]); });
  prim('3array', () => { const c = pop(), b = pop(), a = pop(); push([a, b, c]); });
  prim('<array>', () => { const elt = pop(), n = pop(); push(Array.from({ length: n }, () => elt)); });
  prim('<iota>', () => { const n = pop(); push(Array.from({ length: n }, (_, i) => i)); });

  // ---- combinators ----
  prim('call', () => execQuot(pop()));
  prim('dip', () => { const q = pop(), x = pop(); execQuot(q); push(x); });
  prim('keep', () => { const q = pop(), x = peek(); execQuot(q); push(x); });
  prim('bi', () => { const q = pop(), p = pop(), x = peek(); execQuot(p); push(x); execQuot(q); });
  prim('bi@', () => { const q = pop(), y = pop(), x = pop(); push(x); execQuot(q); push(y); execQuot(q); });
  prim('cleave', () => {
    const quots = seq(pop()), x = pop();
    for (const q of quots) { push(x); execQuot(q); }
  });
  prim('if', () => { const f = pop(), t = pop(), c = pop(); execQuot(truthy(c) ? t : f); });
  prim('if*', () => { const f = pop(), t = pop(), c = pop(); if (truthy(c)) { push(c); execQuot(t); } else execQuot(f); });
  prim('when', () => { const q = pop(), c = pop(); if (truthy(c)) execQuot(q); });
  prim('unless', () => { const q = pop(), c = pop(); if (!truthy(c)) execQuot(q); });
  prim('curry', () => {
    const q = pop(), x = pop();
    if (!(q instanceof Quotation)) throw new Error('curry expects a quotation');
    const nq = new Quotation([{ t: 'val', v: x }].concat(q.body));
    nq.env = currentEnv;
    push(nq);
  });
  prim('compose', () => {
    const q2 = pop(), q1 = pop();
    if (!(q1 instanceof Quotation) || !(q2 instanceof Quotation)) throw new Error('compose expects quotations');
    const nq = new Quotation(q1.body.concat(q2.body));
    nq.env = currentEnv;
    push(nq);
  });
  prim('times', () => { const q = pop(), n = pop(); for (let i = 0; i < n; i++) execQuot(q); });
  prim('map', () => {
    const q = pop(), s = seq(pop());
    push(s.map((elt) => { push(elt); execQuot(q); return pop(); }));
  });
  prim('map-index', () => {
    const q = pop(), s = seq(pop());
    push(s.map((elt, i) => { push(elt); push(i); execQuot(q); return pop(); }));
  });
  prim('narray', () => {
    const n = pop(), out = [];
    for (let i = 0; i < n; i++) out.push(pop());
    out.reverse();
    push(out);
  });
  prim('filter', () => {
    const q = pop(), s = seq(pop());
    push(s.filter((elt) => { push(elt); execQuot(q); return truthy(pop()); }));
  });
  prim('each', () => {
    const q = pop(), s = seq(pop());
    for (const elt of s) { push(elt); execQuot(q); }
  });
  prim('reduce', () => {
    const q = pop(); let acc = pop(); const s = seq(pop());
    for (const elt of s) { push(acc); push(elt); execQuot(q); acc = pop(); }
    push(acc);
  });
  prim('replicate', () => {
    const q = pop(), n = pop();
    const out = [];
    for (let i = 0; i < n; i++) { execQuot(q); out.push(pop()); }
    push(out);
  });

  // ---- types ----
  unop('number?', (a) => isNumVal(a));
  unop('rational?', (a) => a instanceof Rat || (typeof a === 'number' && Number.isInteger(a)));
  unop('integer?', (a) => typeof a === 'number' && Number.isInteger(a));
  unop('float?', (a) => isFloatVal(a));
  unop('string?', (a) => typeof a === 'string');
  unop('array?', (a) => Array.isArray(a));
  unop('quotation?', (a) => a instanceof Quotation);
  unop('boolean?', (a) => typeof a === 'boolean');

  // ---- io (captured into `output`) ----
  prim('.', () => output.push(formatValue(pop())));
  prim('print', () => output.push(String(pop())));
  prim('.s', () => output.push('<' + stack.length + '> ' + stack.map(formatValue).join(' ')));
  prim('nl', () => output.push(''));

  // ---- loading source ----
  function load(source) {
    const p = new Parser(tokenise(source));
    while (!p.atEnd()) {
      const tk = p.peek();
      if (tk.t === 'raw') {
        if (tk.v === 'USING:') { // skip to ;
          p.next();
          while (!p.atEnd()) { const s = p.next(); if (s.t === 'sym' && s.v === ';') break; }
          continue;
        }
        if (tk.v === 'USE:' || tk.v === 'IN:' || tk.v === 'MAIN:') { p.next(); p.next(); continue; }
        if (tk.v === '<PRIVATE' || tk.v === 'PRIVATE>') { p.next(); continue; }
        if (tk.v === ':' || tk.v === '::') {
          const locals = tk.v === '::';
          p.next();
          let nameTok = p.next();
          let name;
          if (nameTok.t === 'sym' && nameTok.v === '(') {
            // a parenthesised word name such as (ratio^): the effect
            // reader would eat it, so reconstruct the name text.
            const inner = [];
            let d = 1;
            while (!p.atEnd() && d > 0) {
              const s = p.next();
              if (s.t === 'sym' && s.v === '(') d++;
              else if (s.t === 'sym' && s.v === ')') { d--; if (d === 0) break; }
              else inner.push(s.v);
            }
            name = '(' + inner.join('') + ')';
          } else {
            name = nameTok.v;
          }
          let effect = { ins: [], outs: [] };
          const nx = p.peek();
          if (nx && nx.t === 'sym' && nx.v === '(') { p.next(); effect = p.readEffect(); }
          const body = p.parseCode(';');
          dict.set(name, { kind: 'def', body, effect, locals });
          continue;
        }
      }
      // top-level code: parse one form's worth of tokens and run it.
      const code = p.parseCode(null);
      execTokens(code);
      break; // parseCode(null) consumes the rest
    }
  }

  return {
    stack, output, dict,
    run(source) { load(source); return stack; },
    reset() { stack.length = 0; output.length = 0; },
  };
}

const FactorJS = { createInterpreter, Quotation, Rat, formatValue };
if (typeof module !== 'undefined' && module.exports) module.exports = FactorJS;
if (typeof window !== 'undefined') window.FactorJS = FactorJS;
