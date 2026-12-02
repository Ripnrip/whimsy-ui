"use client";

import { useEffect, useRef, useState, type CSSProperties, type RefObject } from "react";
import { ArrowUpRight, GitBranch } from "lucide-react";
import type { ComponentEntry } from "@/lib/catalog";
import { accentValue, plateNumber, previewKindLabel, sourceAccent } from "@/lib/exhibit";
import { defaultPreviewSettings, type PreviewState } from "@/lib/showcase-types";
import { Button } from "@/components/ui/button";
import { PreviewCanvas } from "@/components/preview-canvas";
import { cn } from "@/lib/utils";

type ExhibitPlateProps = {
  entry: ComponentEntry;
  index: number;
  total: number;
  rootRef: RefObject<HTMLDivElement | null>;
  onActive: (index: number) => void;
  onStudy: (id: string) => void;
};

export function ExhibitPlate({ entry, index, total, rootRef, onActive, onStudy }: ExhibitPlateProps) {
  const ref = useRef<HTMLElement>(null);
  const [near, setNear] = useState(index < 2);
  const [active, setActive] = useState(false);
  const [state, setState] = useState<PreviewState>("active");
  const accent = accentValue(entry.source);

  useEffect(() => {
    const node = ref.current;
    if (!node) return;
    const root = rootRef.current;
    const nearObserver = new IntersectionObserver(([item]) => setNear(item.isIntersecting), { root, rootMargin: "120% 0px" });
    const activeObserver = new IntersectionObserver(
      ([item]) => {
        setActive(item.isIntersecting);
        if (item.isIntersecting) onActive(index);
      },
      { root, threshold: 0.6 },
    );
    nearObserver.observe(node);
    activeObserver.observe(node);
    return () => {
      nearObserver.disconnect();
      activeObserver.disconnect();
    };
  }, [index, onActive, rootRef]);

  const settings = { ...defaultPreviewSettings, accent: sourceAccent[entry.source], playing: active, state };
  const titleId = `plate-${entry.id}`;

  return (
    <section
      ref={ref}
      data-plate-index={index}
      aria-labelledby={titleId}
      aria-roledescription="exhibit"
      className={cn("plate relative flex h-[100svh] snap-start snap-always flex-col md:flex-row", active && "is-active")}
      style={{ "--plate-accent": accent } as CSSProperties}
    >
      <div className="plate-stage relative flex min-h-0 flex-1 items-center justify-center overflow-hidden pt-16">
        <div aria-hidden="true" className="preview-grid absolute inset-0 text-stage-foreground" />
        <span className="absolute right-4 top-20 z-10 rounded-full border border-stage-foreground/15 px-2.5 py-1 font-mono text-[10px] uppercase tracking-[0.16em] text-stage-foreground/70">
          {previewKindLabel(entry)}
        </span>
        <div className="plate-piece relative flex h-full w-full items-center justify-center px-4">
          {near ? (
            <PreviewCanvas entry={entry} settings={settings} runId={0} onToggleState={() => setState((current) => (current === "idle" ? "active" : "idle"))} />
          ) : (
            <span className="size-24 rounded-3xl border border-stage-foreground/10" aria-hidden="true" />
          )}
        </div>
        <div aria-hidden="true" className="plate-plinth absolute inset-x-6 bottom-5 h-px" />
      </div>

      <div className="plate-placard flex shrink-0 flex-col gap-4 border-t bg-background px-5 pb-[max(1.5rem,env(safe-area-inset-bottom))] pt-5 md:w-[440px] md:justify-center md:gap-5 md:border-l md:border-t-0 md:px-10">
        <div className="reveal flex items-center justify-between gap-3 font-mono text-[11px] uppercase tracking-[0.16em] text-muted-foreground">
          <span className="flex min-w-0 items-center gap-2">
            <span className="size-2 shrink-0 rounded-full" style={{ background: accent }} aria-hidden="true" />
            <span className="truncate">
              <span className="text-foreground">No. {plateNumber(index)}</span>
              <span className="sr-only"> of {total}</span> · {entry.sourceLabel}
            </span>
          </span>
          <span className="shrink-0">{entry.category}</span>
        </div>
        <h2 id={titleId} className="reveal line-clamp-2 text-balance text-4xl font-semibold leading-[0.95] tracking-[-0.05em] md:text-6xl">
          {entry.name}
        </h2>
        <p className="reveal line-clamp-2 text-pretty text-base leading-relaxed text-muted-foreground md:line-clamp-none">{entry.subtitle}</p>
        <div className="reveal flex items-center gap-2">
          <Button className="min-h-12 flex-1 text-primary-foreground hover:opacity-90 md:flex-none md:px-6" style={{ background: accent }} onClick={() => onStudy(entry.id)}>
            Study this piece
            <ArrowUpRight aria-hidden="true" data-icon="inline-end" />
          </Button>
          <Button asChild variant="outline" size="icon" className="size-12">
            <a href={entry.sourceUrl} target="_blank" rel="noreferrer" aria-label={`Open ${entry.name} source`}>
              <GitBranch aria-hidden="true" />
            </a>
          </Button>
        </div>
        <span className="reveal hidden font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground md:block">{entry.platforms}</span>
      </div>
    </section>
  );
}
