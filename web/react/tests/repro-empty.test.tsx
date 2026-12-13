// Regression guard for the empty-surface failure measured 2026-12-13: the
// MessageProcessor reported the surface while the DOM held an upgraded
// <a2ui-basic-column> whose Lit part comments had no children. That was the
// mismatched pair @a2ui/react 0.17.0 + @a2ui/web_core 0.18.0, which installed
// two copies of web_core (0.17.0 nested under the renderer). This test fails
// loudly, dumping the DOM, if a fixture renders a surface shell with no content.
import { expect, test } from 'vitest';
import { render, waitFor } from '@testing-library/react';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { Host } from '../src/Host';

const fixture = (name: string): unknown =>
  JSON.parse(readFileSync(resolve(process.cwd(), '../../fixtures', `${name}.json`), 'utf8'));

test('home-hero: the rendered surface is not empty (dumps innerHTML on failure)', async () => {
  const { container } = render(<Host messages={fixture('home-hero')} />);
  try {
    await waitFor(() => expect(container.textContent).toContain('AI that finishes the work'), {
      timeout: 3000,
    });
  } catch (error) {
    throw new Error(
      `home-hero rendered empty after 3s. container.innerHTML was:\n${container.innerHTML}`,
      { cause: error },
    );
  }

  // The measured failure produced whitespace-only textContent: the root custom
  // element upgraded but rendered nothing. Assert real content, not the shell.
  const visible = (container.textContent ?? '').trim();
  if (visible.length === 0) {
    throw new Error(`home-hero rendered no visible text. container.innerHTML was:\n${container.innerHTML}`);
  }
  expect(container.querySelector('a2ui-basic-column')).not.toBeNull();
  expect(container.innerHTML).toContain('AI that finishes the work');
  expect(container.textContent).toContain('Play the Conveyor game demo');
});
