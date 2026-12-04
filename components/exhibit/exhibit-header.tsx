"use client";

import { LayoutGrid, Moon, Sparkles, Sun, X } from "lucide-react";
import { Button } from "@/components/ui/button";

type ExhibitHeaderProps = {
  position: number;
  total: number;
  accent: string;
  filterLabel: string | null;
  isDark: boolean;
  onHome: () => void;
  onClearFilter: () => void;
  onCatalogue: () => void;
  onToggleTheme: () => void;
};

export function ExhibitHeader({ position, total, accent, filterLabel, isDark, onHome, onClearFilter, onCatalogue, onToggleTheme }: ExhibitHeaderProps) {
  const progress = total > 0 && position > 0 ? Math.min(position / total, 1) : 0;

  return (
    <header className="fixed inset-x-0 top-0 z-40 bg-background/80 backdrop-blur-xl">
      <div className="flex h-16 items-center justify-between gap-2 px-3 sm:px-5">
        <button type="button" onClick={onHome} className="flex min-h-11 min-w-0 items-center gap-2.5 rounded-md px-1" aria-label="Back to the hall entrance">
          <span className="flex size-8 shrink-0 items-center justify-center rounded-lg bg-primary text-primary-foreground"><Sparkles aria-hidden="true" className="size-4" /></span>
          <span className={filterLabel ? "hidden text-lg font-semibold tracking-[-0.05em] sm:inline" : "text-lg font-semibold tracking-[-0.05em]"}>whimsy</span>
        </button>

        <div className="flex min-w-0 items-center gap-1.5">
          {filterLabel && (
            <Button variant="secondary" className="h-9 min-w-0 gap-1 rounded-full px-3 text-xs" onClick={onClearFilter} aria-label={`Clear ${filterLabel} filter`}>
              <span className="truncate">{filterLabel}</span>
              <X aria-hidden="true" className="size-3.5" />
            </Button>
          )}
          <span className="px-1 font-mono text-xs tabular-nums text-muted-foreground" aria-live="polite">
            {position > 0 ? (
              <>
                <span className="text-foreground">{String(position).padStart(3, "0")}</span>/{String(total).padStart(3, "0")}
              </>
            ) : (
              <span className="sr-only">Hall entrance</span>
            )}
          </span>
          <Button variant="ghost" size="icon" className="size-11" onClick={onCatalogue} aria-label="Open the index of all pieces">
            <LayoutGrid aria-hidden="true" />
          </Button>
          <Button variant="ghost" size="icon" className="size-11" onClick={onToggleTheme} aria-label={isDark ? "Switch to light mode" : "Switch to dark mode"}>
            {isDark ? <Sun aria-hidden="true" /> : <Moon aria-hidden="true" />}
          </Button>
        </div>
      </div>
      <div className="h-0.5 w-full bg-border/60" aria-hidden="true">
        <div className="h-full transition-[width,background-color] duration-500 ease-out motion-reduce:transition-none" style={{ width: `${progress * 100}%`, background: accent }} />
      </div>
    </header>
  );
}
