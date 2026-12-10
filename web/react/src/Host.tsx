// The smallest honest host: one A2UI 1.0 createSurface JSON in, the upstream
// React renderer out. Nothing here re-implements the protocol — the processor,
// the Basic Catalog and the surface renderer all come from @a2ui/web_core and
// @a2ui/react. If this renders, the protocol package renders.
import { useEffect, useState } from 'react';
import { MessageProcessor } from '@a2ui/web_core';
import { basicCatalog } from '@a2ui/web_core/catalogs/basic/v1';
import { A2uiSurface } from '@a2ui/react';

export type Action = {
  name: string;
  surfaceId: string;
  sourceComponentId: string;
  context: Record<string, unknown>;
};

export function Host({ messages, onAction }: { messages: unknown; onAction?: (action: Action) => void }) {
  const [processor] = useState(
    () => new MessageProcessor([basicCatalog], action => onAction?.(action as Action)),
  );
  const [, setTick] = useState(0);

  useEffect(() => {
    const created = processor.onSurfaceCreated(() => setTick(t => t + 1));
    const deleted = processor.onSurfaceDeleted(() => setTick(t => t + 1));
    // The fixtures are complete createSurface messages; the processor applies
    // them in one call and the surface model is what the renderer reads.
    processor.processMessages(messages as never);
    setTick(t => t + 1);
    return () => {
      created.unsubscribe();
      deleted.unsubscribe();
    };
  }, [processor, messages]);

  const surfaces = Array.from(processor.model.surfacesMap.values());
  return (
    <div className="a2ui-host">
      {surfaces.map(surface => (
        <A2uiSurface key={surface.id} surface={surface as never} />
      ))}
    </div>
  );
}
