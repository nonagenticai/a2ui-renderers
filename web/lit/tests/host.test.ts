import { expect, test, vi } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { mount, type Action } from '../src/host';

const fixture = (name: string): unknown =>
  JSON.parse(readFileSync(resolve(process.cwd(), '../../fixtures', `${name}.json`), 'utf8'));

test('home-hero renders through @a2ui/lit and a Button dispatches its action', async () => {
  const actions: Action[] = [];
  // Custom elements only render once CONNECTED, unlike React: attach the host.
  const container = document.createElement('div');
  document.body.appendChild(container);
  mount(container, fixture('home-hero'), a => actions.push(a));
  await vi.waitFor(() => expect(container.textContent).toContain('AI that finishes the work'));
  const button = container.querySelector('button');
  expect(button).not.toBeNull();
  button!.click();
  await vi.waitFor(() => expect(actions.length).toBeGreaterThan(0));
  expect(actions[0]!.name).toBe('open');
  expect(String(actions[0]!.context['url'])).toContain('conveyor.nonagentic.ai');
});

test('book-editions resolves its data model', async () => {
  const container = document.createElement('div');
  document.body.appendChild(container);
  mount(container, fixture('book-editions'));
  await vi.waitFor(() => expect(container.textContent).toContain('Nederlands'));
  expect(container.textContent).toContain('Request the book');
});

test('element-gallery renders the table, callout and chart', async () => {
  const container = document.createElement('div');
  document.body.appendChild(container);
  mount(container, fixture('element-gallery'));
  await vi.waitFor(() => expect(container.textContent).toContain('Where the surfaces render'));
  expect(container.textContent).toContain('Rendered here, now');
  expect(container.textContent).toContain('What the agent can author');
  expect(container.textContent).toContain('100');
  expect(container.textContent).toContain('Common Practice');
  expect(container.textContent).toContain('Read the book');
});
