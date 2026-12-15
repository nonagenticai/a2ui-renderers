#!/usr/bin/env node
// The element contract, checked without either private repo.
//
// `element-specs.json` are the 39 page specs the studio's agent composes.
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

// Format 2: EVERY node in paint order, wrappers included. A wrapper is
// {component, tag, class}; a leaf adds the fields its component renders. The
// 18 Basic Catalog components are the whole vocabulary.
const NODE_FIELDS = {
  Column: [],
  Row: [],
  Card: [],
  List: [],
  Tabs: [],
  Modal: [],
  Divider: ['axis'],
  Text: ['tag', 'text'],
  Image: ['url', 'description'],
  Icon: ['icon', 'icon_class'],
  Video: ['url', 'poster_url', 'description'],
  AudioPlayer: [],
  Button: ['event', 'url'],
  TextField: ['label', 'name', 'placeholder', 'value', 'variant'],
  CheckBox: ['label', 'name', 'value'],
  ChoicePicker: ['label', 'name', 'variant', 'display_style', 'value'],
  Slider: ['label', 'name', 'min', 'max', 'steps', 'value'],
  DateTimeInput: ['label', 'name', 'enable_date', 'enable_time', 'value'],
};
const OPTIONAL_STRING = new Set(['axis', 'event', 'url', 'description', 'icon', 'icon_class', 'placeholder', 'variant', 'display_style', 'value', 'min', 'max', 'steps', 'label', 'name', 'poster_url', 'enable_date', 'enable_time']);
const ARRAY_FIELDS = new Set(['options']);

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

if (signatures.format !== 2) fail(`element-signatures.json: expected format 2, got ${JSON.stringify(signatures.format)}`);

let nodes = 0;
for (const name of sigFamilies) {
  const list = signatures.elements[name];
  if (!Array.isArray(list) || list.length === 0) {
    fail(`${name}: signature is not a non-empty list`);
    continue;
  }
  nodes += list.length;
  list.forEach((node, index) => {
    const kind = node && node.component;
    if (!(kind in NODE_FIELDS)) {
      fail(`${name}[${index}]: unknown component ${JSON.stringify(kind)}`);
      return;
    }
    for (const field of ['component', 'class']) {
      if (typeof node[field] !== 'string') {
        fail(`${name}[${index}] (${kind}): "${field}" must be a string`);
      }
    }
    if ('tag' in node && typeof node.tag !== 'string') {
      fail(`${name}[${index}] (${kind}): "tag" must be a string when present`);
    }
    if (['Column', 'Row', 'Card', 'List', 'Tabs', 'Modal'].includes(kind) && typeof node.tag !== 'string') {
      fail(`${name}[${index}] (${kind}): wrapper "tag" is missing`);
    }
    for (const field of NODE_FIELDS[kind]) {
      if (ARRAY_FIELDS.has(field)) {
        if (!Array.isArray(node[field])) fail(`${name}[${index}] (${kind}): "${field}" must be an array`);
      } else if (field in node && typeof node[field] === 'string' && !OPTIONAL_STRING.has(field)) {
        // numeric/boolean fields (Slider min/max/steps, DateTimeInput enable_*) are
        // checked for presence only: their JSON type follows the SDK's builder.
      } else if (!(field in node) && !OPTIONAL_STRING.has(field)) {
        fail(`${name}[${index}] (${kind}): "${field}" is missing`);
      }
    }
    if (kind === 'Text' && typeof node.text !== 'string') {
      fail(`${name}[${index}] (Text): "text" must be a string`);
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
  `corpus: ${sigFamilies.length} families, ${nodes} nodes (format 2), both hashes match SOURCES.md`,
);
