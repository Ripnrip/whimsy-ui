"use client";

import { GitBranch, Menu, Moon, Sparkles, Sun } from "lucide-react";
import { Button } from "@/components/ui/button";

export function SiteHeader({ isDark, onToggleTheme, onMenu }: { isDark: boolean; onToggleTheme: () => void; onMenu: () => void }) {
  return (
    <header className="sticky top-0 z-40 border-b bg-background/90 backdrop-blur-xl">
      <div className="mx-auto flex h-16 max-w-[1600px] items-center justify-between gap-3 px-4 sm:px-6">
        <div className="flex min-w-0 items-center gap-3">
          <Button variant="ghost" size="icon" className="size-11 lg:hidden" onClick={onMenu} aria-label="Open library navigation"><Menu aria-hidden="true" /></Button>
          <a href="#workbench" className="flex min-w-0 items-center gap-2.5 rounded-md">
            <span className="flex size-8 shrink-0 items-center justify-center rounded-lg bg-primary text-primary-foreground"><Sparkles aria-hidden="true" className="size-4" /></span>
            <span className="flex min-w-0 items-baseline gap-2"><span className="text-lg font-semibold tracking-[-0.05em]">whimsy</span><span className="hidden font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground sm:inline">motion library</span></span>
          </a>
        </div>
        <nav className="hidden items-center gap-1 lg:flex" aria-label="Primary navigation">
          <a href="#workbench" className="rounded-md px-3 py-2 text-sm text-muted-foreground transition-colors hover:bg-secondary hover:text-foreground">Workbench</a>
          <a href="#library" className="rounded-md px-3 py-2 text-sm text-muted-foreground transition-colors hover:bg-secondary hover:text-foreground">Library</a>
          <a href="#collections" className="rounded-md px-3 py-2 text-sm text-muted-foreground transition-colors hover:bg-secondary hover:text-foreground">Collections</a>
        </nav>
        <div className="flex items-center gap-1">
          <Button asChild variant="ghost" size="icon" className="size-11">
            <a href="https://github.com/Ripnrip/whimsy-ui" target="_blank" rel="noreferrer" aria-label="Open Whimsy UI on GitHub"><GitBranch aria-hidden="true" /></a>
          </Button>
          <Button variant="outline" size="icon" className="size-11" onClick={onToggleTheme} aria-label={isDark ? "Switch site to light mode" : "Switch site to dark mode"}>
            {isDark ? <Sun aria-hidden="true" /> : <Moon aria-hidden="true" />}
          </Button>
        </div>
      </div>
    </header>
  );
}
