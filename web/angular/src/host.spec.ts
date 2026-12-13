// Upstream Angular host. The renderer, the processor and the Basic Catalog all
// come from @a2ui/angular + @a2ui/web_core; this spec only proves the committed
// fixture renders through them and that a Button's action reaches the configured
// handler.
import { describe, expect, it } from 'vitest';
import { TestBed } from '@angular/core/testing';
import { ApplicationRef, provideZonelessChangeDetection } from '@angular/core';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import {
  A2UI_RENDERER_CONFIG,
  A2uiRendererService,
  BasicCatalog,
  SurfaceComponent,
} from '@a2ui/angular';

const fixturePath = (name: string): string => {
  const direct = resolve(process.cwd(), '../../fixtures', `${name}.json`);
  if (existsSync(direct)) return direct;
  // ng test runs from the workspace root in some CLI versions.
  return resolve(process.cwd(), '..', '..', 'fixtures', `${name}.json`);
};

const fixture = (name: string): any => JSON.parse(readFileSync(fixturePath(name), 'utf8'));

const actions: Array<{ name: string; context: Record<string, unknown> }> = [];

function setup(): { service: A2uiRendererService } {
  TestBed.configureTestingModule({
    imports: [SurfaceComponent],
    providers: [
      provideZonelessChangeDetection(),
      {
        provide: A2UI_RENDERER_CONFIG,
        useValue: {
          catalogs: [new BasicCatalog()],
          useUniversalComponents: true,
          actionHandler: (action: any) => actions.push({ name: action.name, context: action.context }),
        },
      },
      A2uiRendererService,
    ],
  });
  return { service: TestBed.inject(A2uiRendererService) };
}

describe('A2UI upstream Angular renderer', () => {
  it('renders home-hero text and dispatches a Button action', async () => {
    const message = fixture('home-hero');
    const { service } = setup();
    service.processMessages(message);
    expect(service.surfaceGroup.surfacesMap.has(message.createSurface.surfaceId)).toBe(true);
    const f = TestBed.createComponent(SurfaceComponent);
    f.componentRef.setInput('surfaceId', message.createSurface.surfaceId);
    f.detectChanges();
    await TestBed.inject(ApplicationRef).whenStable();
    f.detectChanges();
    await new Promise(resolve => setTimeout(resolve, 0));
    f.detectChanges();
    expect(f.nativeElement.textContent).toContain('AI that finishes the work');
    const button = f.nativeElement.querySelector('button');
    expect(button).not.toBeNull();
    button.click();
    await f.whenStable();
    expect(actions.length).toBeGreaterThan(0);
    expect(actions[0]!.name).toBe('open');
    expect(String(actions[0]!.context['url'])).toContain('conveyor.nonagentic.ai');
  });

  it('resolves the book-editions data model', async () => {
    const message = fixture('book-editions');
    const { service } = setup();
    service.processMessages(message);
    expect(service.surfaceGroup.surfacesMap.has(message.createSurface.surfaceId)).toBe(true);
    const f = TestBed.createComponent(SurfaceComponent);
    f.componentRef.setInput('surfaceId', message.createSurface.surfaceId);
    f.detectChanges();
    await TestBed.inject(ApplicationRef).whenStable();
    f.detectChanges();
    await new Promise(resolve => setTimeout(resolve, 0));
    f.detectChanges();
    expect(f.nativeElement.textContent).toContain('Nederlands');
    expect(f.nativeElement.textContent).toContain('Request the book');
  });

  it('renders the new element families: table, callout and chart', async () => {
    const message = fixture('element-gallery');
    const { service } = setup();
    service.processMessages(message);
    const f = TestBed.createComponent(SurfaceComponent);
    f.componentRef.setInput('surfaceId', message.createSurface.surfaceId);
    f.detectChanges();
    await TestBed.inject(ApplicationRef).whenStable();
    f.detectChanges();
    await new Promise(resolve => setTimeout(resolve, 0));
    f.detectChanges();
    expect(f.nativeElement.textContent).toContain('Where the surfaces render');
    expect(f.nativeElement.textContent).toContain('Rendered here, now');
    expect(f.nativeElement.textContent).toContain('What the agent can author');
    expect(f.nativeElement.textContent).toContain('100');
    expect(f.nativeElement.textContent).toContain('Common Practice');
    expect(f.nativeElement.textContent).toContain('Read the book');
  });
});
