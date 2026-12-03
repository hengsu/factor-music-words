// build-page.js — generate the self-contained js/index.html from
// js/page.html by inlining js/factor.js, so the demo page is a
// single file that can be opened anywhere.
// Run: node js/build-page.js
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const dir = __dirname;
const page = fs.readFileSync(path.join(dir, 'page.html'), 'utf8');
const lib = fs.readFileSync(path.join(dir, 'factor.js'), 'utf8');
const tag = '<script src="factor.js"></script>';
if (!page.includes(tag)) throw new Error('page.html does not reference factor.js');
if (lib.includes('</script>')) throw new Error('factor.js contains </script>');
const out = page.replace(tag, '<script>\n' + lib + '\n</script>');
fs.writeFileSync(path.join(dir, 'index.html'), out);
console.log('index.html written (' + out.length + ' chars)');
