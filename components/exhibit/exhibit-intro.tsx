"use client";

import { ArrowDown } from "lucide-react";
import type { SourceId } from "@/lib/catalog";
import { accentValue, collectionHeads, sourceAccent } from "@/lib/exhibit";
import { defaultPreviewSettings } from "@/lib/showcase-types";
import { Button } from "@/components/ui/button";
import { PreviewCanvas } from "@/components/preview-canvas";

type ExhibitIntroProps = {
  total: number;
  onEnter: () => void;
  onCollection: (source: SourceId) => void;
};

export function ExhibitIntro({ total, onEnter, onCollection }: ExhibitIntroProps) {
  return (
    <section data-plate-index={-1} aria-labelledby="hall-title" className="plate is-active relative flex h-[100svh] snap-start flex-col md:flex-row">
      <div className="plate-stage relative flex shrink-0 flex-col justify-end px-5 pb-5 pt-20 md:flex-1 md:justify-center md:px-12">
        <div aria-hidden="true" className="preview-grid absolute inset-0 text-stage-foreground" />
        <p className="reveal relative mb-3 font-mono text-[11px] uppercase tracking-[0.18em] text-stage-foreground/70">Six collections · pick a wing</p>
        <ul className="relative grid grid-cols-3 gap-2 md:max-w-2xl md:gap-3">
          {collectionHeads.map((head, order) => (
            <li key={head.source} className="reveal" style={{ transitionDelay: `${80 + order * 50}ms` }}>
              <button
                type="button"
                onClick={() => onCollection(head.source)}
                className="group flex w-full flex-col overflow-hidden rounded-xl border border-stage-foreground/10 bg-stage-panel text-left transition-colors hover:border-stage-foreground/30"
                aria-label={`Enter the ${head.label} wing, ${head.count} pieces`}
              >
                <span className="pointer-events-none block aspect-square w-full overflow-hidden">
                  <PreviewCanvas entry={head.entry} settings={{ ...defaultPreviewSettings, accent: sourceAccent[head.source] }} runId={0} thumbnail />
                </span>
                <span className="flex items-center justify-between gap-1 px-2 py-2">
                  <span className="truncate text-xs font-medium text-stage-foreground">{head.label}</span>
                  <span className="font-mono text-[10px]" style={{ color: accentValue(head.source) }}>{head.count}</span>
                </span>
              </button>
            </li>
          ))}
        </ul>
      </div>

      <div className="plate-placard flex flex-1 flex-col justify-between gap-5 border-t bg-background px-5 pb-[max(1.5rem,env(safe-area-inset-bottom))] pt-6 md:w-[440px] md:flex-none md:justify-center md:border-l md:border-t-0 md:px-10">
        <div className="flex flex-col gap-3">
          <p className="reveal font-mono text-[11px] uppercase tracking-[0.18em] text-muted-foreground">The Whimsy Hall · {total} pieces</p>
          <h1 id="hall-title" className="reveal text-balance text-4xl font-semibold leading-[0.95] tracking-[-0.05em] md:text-6xl">
            Every component gets the whole room.
          </h1>
          <p className="reveal text-pretty text-base leading-relaxed text-muted-foreground">
            SwiftUI motion, one piece at a time. Swipe through the hall, then study any piece for its controls and Swift source.
          </p>
        </div>
        <Button className="reveal min-h-12 w-full md:w-auto" onClick={onEnter}>
          Enter the hall
          <ArrowDown aria-hidden="true" data-icon="inline-end" />
        </Button>
      </div>
    </section>
  );
}
