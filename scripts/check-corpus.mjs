#!/usr/bin/env node
// The element contract, checked without either private repo.
//
// `element-specs.json` are the 36 page specs the studio's agent composes.
// `element-signatures.json` are the user-visible leaves the site's Python macros
// build for the same content, in paint order. Both are byte-for-byte copies of
// artefacts committed in `nonagenticai/nonagentic_homepage`; each side's own CI
// compiles the specs and byte-compares its output with the signatures, so this
// file only has to prove the corpus is intact and internally consistent:
//
//   * every spec has a signature and every signature has a spec (the sets match);
//   * a signature is a non-empty list of known leaf kinds with the right fields;
//   * each file's SHA-256 is the one recorded in fixtures/SOURCES.md.
//
// A failure here means the corpus was edited by hand, half-copied, or copied
// from a tree that was not the compiled one. Fix the copy, not the table.
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const fixtures = join(root, 'fixtures');

const LEAF_FIELDS = {
  Text: ['tag', 'class', 'text'],
  Button: ['class'],
  Image: ['class', 'url', 'description'],
  Icon: ['class', 'icon', 'icon_class'],
};

const sha256 = path => createHash('sha256').update(readFileSync(path)).digest('hex');
const parse = path => JSON.parse(readFileSync(path, 'utf8'));

const problems = [];
const fail = message => problems.push(message);

const specs = parse(join(fixtures, 'element-specs.json'));
const signatures = parse(join(fixtures, 'element-signatures.json'));

const specPages = specs.pages && typeof specs.pages === 'object' ? Object.keys(specs.pages) : [];
const sigFamilies =
  signatures.elements && typeof signatures.elements === 'object' ? Object.keys(signatures.elements) : [];

if (specPages.length === 0) fail('element-specs.json has no pages');
if (sigFamilies.length === 0) fail('element-signatures.json has no elements');

const onlySpec = specPages.filter(name => !sigFamilies.includes(name));
const onlySig = sigFamilies.filter(name => !specPages.includes(name));
if (onlySpec.length) fail(`families with a spec but no signature: ${onlySpec.join(', ')}`);
if (onlySig.length) fail(`families with a signature but no spec: ${onlySig.join(', ')}`);

let leaves = 0;
for (const name of sigFamilies) {
  const list = signatures.elements[name];
  if (!Array.isArray(list) || list.length === 0) {
    fail(`${name}: signature is not a non-empty list`);
    continue;
  }
  leaves += list.length;
  list.forEach((leaf, index) => {
    const kind = leaf && leaf.component;
    if (!(kind in LEAF_FIELDS)) {
      fail(`${name}[${index}]: unknown leaf component ${JSON.stringify(kind)}`);
      return;
    }
    for (const field of LEAF_FIELDS[kind]) {
      if (typeof leaf[field] !== 'string') {
        fail(`${name}[${index}] (${kind}): "${field}" must be a string`);
      }
    }
  });
}

// The hash table is the record of WHICH artefact this corpus is. A corpus that
// cannot name its own origin cannot be used to grade anything.
const sources = readFileSync(join(fixtures, 'SOURCES.md'), 'utf8');
const recorded = new Map();
for (const line of sources.split('\n')) {
  const row = line.match(/^\|\s*`([^`]+)`\s*\|[^|]*\|\s*`([0-9a-f]{64})`\s*\|/);
  if (row) recorded.set(row[1], row[2]);
}

for (const name of ['element-specs.json', 'element-signatures.json']) {
  const actual = sha256(join(fixtures, name));
  const expected = recorded.get(name);
  if (!expected) fail(`fixtures/SOURCES.md records no SHA-256 for ${name} (found ${actual})`);
  else if (expected !== actual) fail(`${name}: SHA-256 is ${actual}, SOURCES.md says ${expected}`);
}

if (problems.length) {
  for (const problem of problems) console.error(`corpus: ${problem}`);
  process.exit(1);
}
console.log(
  `corpus: ${sigFamilies.length} families, ${leaves} visible leaves, both hashes match SOURCES.md`,
);
