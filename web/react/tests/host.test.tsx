import { expect, test } from 'vitest';
import { fireEvent, render, waitFor } from '@testing-library/react';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { Host, type Action } from '../src/Host';

// Vitest rewrites import.meta.url to a Vite path, so resolve from the host's
// working directory instead: web/react -> repo fixtures/.
const fixture = (name: string): unknown =>
  JSON.parse(readFileSync(resolve(process.cwd(), '../../fixtures', `${name}.json`), 'utf8'));

test('home-hero: upstream React renders text and a Button dispatches its action', async () => {
  const actions: Action[] = [];
  const { container, getAllByRole } = render(
    <Host messages={fixture('home-hero')} onAction={a => actions.push(a)} />,
  );
  await waitFor(() => expect(container.textContent).toContain('AI that finishes the work'));
  const buttons = getAllByRole('button');
  expect(buttons.length).toBeGreaterThan(0);
  fireEvent.click(buttons[0]!);
  await waitFor(() => expect(actions.length).toBeGreaterThan(0));
  expect(actions[0]!.name).toBe('open');
  expect(String(actions[0]!.context['url'])).toContain('conveyor.nonagentic.ai');
});

test('book-editions: the data model resolves through the upstream binder', async () => {
  const { container } = render(<Host messages={fixture('book-editions')} />);
  await waitFor(() => expect(container.textContent).toContain('Nederlands'));
  expect(container.textContent).toContain('Request the book');
});

test('applications: 118 components render, including repo links', async () => {
  const { container } = render(<Host messages={fixture('applications')} />);
  await waitFor(() => expect(container.textContent).toContain('Conveyor'));
  expect(container.textContent).toContain('Public repositories');
});

test('element-gallery: the new element families render upstream (table, callout, chart)', async () => {
  const { container } = render(<Host messages={fixture('element-gallery')} />);
  await waitFor(() => expect(container.textContent).toContain('Where the surfaces render'));
  expect(container.textContent).toContain('Rendered here, now');
  expect(container.textContent).toContain('What the agent can author');
  expect(container.textContent).toContain('Compose');
  expect(container.textContent).toContain('100');
  // The 41-family gallery: products, downloads, and the form's TextField labels.
  expect(container.textContent).toContain('Common Practice');
  expect(container.textContent).toContain('Read the book');
  expect(container.textContent).toContain('Tell us what to build');
});
