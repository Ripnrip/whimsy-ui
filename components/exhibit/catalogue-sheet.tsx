"use client";

import { useState } from "react";
import { PackageSearch, Plus, Search } from "lucide-react";
import { catalog, sources, type ComponentEntry } from "@/lib/catalog";
import { accentValue, plateNumber, sourceAccent, type SourceFilter } from "@/lib/exhibit";
import { defaultPreviewSettings } from "@/lib/showcase-types";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Sheet, SheetContent, SheetDescription, SheetHeader, SheetTitle } from "@/components/ui/sheet";
import { PreviewCanvas } from "@/components/preview-canvas";
import { cn } from "@/lib/utils";

type CatalogueSheetProps = {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  exhibits: ComponentEntry[];
  source: SourceFilter;
  query: string;
  onSourceChange: (source: SourceFilter) => void;
  onQueryChange: (query: string) => void;
  onPick: (index: number) => void;
};

const PAGE = 24;

export function CatalogueSheet({ open, onOpenChange, exhibits, source, query, onSourceChange, onQueryChange, onPick }: CatalogueSheetProps) {
  const [visible, setVisible] = useState(PAGE);

  return (
    <Sheet open={open} onOpenChange={onOpenChange}>
      <SheetContent side="bottom" className="flex h-[92svh] flex-col gap-0 rounded-t-2xl p-0">
        <SheetHeader className="shrink-0 gap-1 border-b px-5 pb-4 pt-5">
          <SheetTitle className="text-2xl font-semibold tracking-[-0.04em]">The index</SheetTitle>
          <SheetDescription>{exhibits.length} of {catalog.length} pieces on view</SheetDescription>
          <div className="relative mt-3">
            <Search aria-hidden="true" className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-muted-foreground" />
            <Input
              type="search"
              value={query}
              onChange={(event) => {
                onQueryChange(event.target.value);
                setVisible(PAGE);
              }}
              placeholder="Search springs, symbols, HUD…"
              aria-label="Search pieces"
              className="h-11 pl-9 text-base"
            />
          </div>
          <div className="code-scroll -mx-5 mt-3 flex gap-2 overflow-x-auto px-5 pb-1" role="group" aria-label="Filter by collection">
            {sources.map((item) => {
              const pressed = source === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  aria-pressed={pressed}
                  onClick={() => {
                    onSourceChange(item.id);
                    setVisible(PAGE);
                  }}
                  className={cn(
                    "flex min-h-11 shrink-0 items-center gap-2 rounded-full border px-4 text-sm transition-colors",
                    pressed ? "border-foreground bg-foreground text-background" : "text-muted-foreground hover:text-foreground",
                  )}
                >
                  {item.id !== "all" && <span className="size-2 rounded-full" style={{ background: accentValue(item.id) }} aria-hidden="true" />}
                  {item.label}
                </button>
              );
            })}
          </div>
        </SheetHeader>

        <div className="code-scroll min-h-0 flex-1 overflow-y-auto px-5 py-5">
          {exhibits.length > 0 ? (
            <>
              <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-5">
                {exhibits.slice(0, visible).map((entry, index) => (
                  <li key={entry.id}>
                    <button type="button" onClick={() => onPick(index)} className="group flex w-full flex-col gap-2 text-left" aria-label={`Go to ${entry.name}`}>
                      <span className="pointer-events-none block aspect-[4/3] w-full overflow-hidden rounded-xl border bg-stage transition-colors group-hover:border-foreground/40">
                        <PreviewCanvas entry={entry} settings={{ ...defaultPreviewSettings, accent: sourceAccent[entry.source] }} runId={0} thumbnail />
                      </span>
                      <span className="flex flex-col gap-0.5">
                        <span className="flex items-center gap-1.5 font-mono text-[10px] uppercase tracking-[0.14em] text-muted-foreground">
                          <span className="size-1.5 rounded-full" style={{ background: accentValue(entry.source) }} aria-hidden="true" />
                          No. {plateNumber(index)}
                        </span>
                        <span className="line-clamp-1 text-sm font-medium">{entry.name}</span>
                      </span>
                    </button>
                  </li>
                ))}
              </ul>
              {visible < exhibits.length && (
                <div className="mt-6 flex justify-center">
                  <Button variant="outline" className="min-h-11" onClick={() => setVisible((count) => count + PAGE)}>
                    <Plus aria-hidden="true" data-icon="inline-start" />
                    Show {Math.min(PAGE, exhibits.length - visible)} more
                  </Button>
                </div>
              )}
            </>
          ) : (
            <div className="flex min-h-64 flex-col items-center justify-center gap-3 text-center">
              <PackageSearch aria-hidden="true" className="size-8 text-muted-foreground" />
              <p className="text-sm font-medium">Nothing on view matches that</p>
              <Button variant="outline" className="min-h-11" onClick={() => { onQueryChange(""); onSourceChange("all"); }}>Show everything</Button>
            </div>
          )}
        </div>
      </SheetContent>
    </Sheet>
  );
}
