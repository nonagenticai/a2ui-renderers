// Upstream Lit host: the processor and Basic Catalog from @a2ui/web_core, the
// `a2ui-surface` element from @a2ui/lit. This file contains no rendering logic
// of its own — if the fixture appears, the protocol package rendered it.
import { html, render } from 'lit';
import { MessageProcessor } from '@a2ui/web_core';
import { basicCatalog } from '@a2ui/web_core/catalogs/basic/v1';
import '@a2ui/lit';

export type Action = {
  name: string;
  surfaceId: string;
  sourceComponentId: string;
  context: Record<string, unknown>;
};

export function mount(container: HTMLElement, messages: unknown, onAction?: (action: Action) => void): void {
  const processor = new MessageProcessor([basicCatalog], action => onAction?.(action as Action));
  processor.processMessages(messages as never);
  const surfaces = Array.from(processor.model.surfacesMap.values());
  render(
    html`${surfaces.map(surface => html`<a2ui-surface .surface=${surface as never}></a2ui-surface>`)}`,
    container,
  );
}
