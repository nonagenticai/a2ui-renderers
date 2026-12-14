// The fixtures are copies of artifacts the live site serves; SOURCES.md records
// the hash of each. A stale copy is exactly what this proves: the host renders
// the surface it names, not a fixture that drifted from the site.
import { describe, expect, test } from 'vitest';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const root = resolve(process.cwd(), '../../fixtures');

describe('fixture provenance', () => {
  test('every fixture matches the SHA-256 recorded in SOURCES.md', () => {
    const sources = readFileSync(resolve(root, 'SOURCES.md'), 'utf8');
    const rows = [...sources.matchAll(/^\| `([^`]+\.json)` \|[^|]*\| `([0-9a-f]{64})` \|$/gm)];
    expect(rows.length).toBeGreaterThan(0);
    for (const [, name, expected] of rows) {
      const actual = createHash('sha256').update(readFileSync(resolve(root, name!))).digest('hex');
      expect(actual, `${name} does not match SOURCES.md`).toBe(expected);
    }
  });
});
