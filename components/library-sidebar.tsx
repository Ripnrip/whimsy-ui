"use client";

import { Boxes, ChevronRight, Library, Sparkles } from "lucide-react";
import { getSourceCount, sources, type SourceId } from "@/lib/catalog";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Sheet, SheetContent, SheetDescription, SheetHeader, SheetTitle } from "@/components/ui/sheet";
import { cn } from "@/lib/utils";

type SourceFilter = "all" | SourceId;

type SidebarProps = {
  source: SourceFilter;
  onSourceChange: (source: SourceFilter) => void;
  onQuickSelect: (id: string) => void;
  mobileOpen: boolean;
  onMobileOpenChange: (open: boolean) => void;
};

export function LibrarySidebar(props: SidebarProps) {
  return (
    <>
      <aside className="sticky top-16 hidden h-[calc(100vh-4rem)] w-60 shrink-0 flex-col gap-6 overflow-y-auto border-r px-3 py-6 lg:flex">
        <SidebarContents {...props} />
      </aside>
      <Sheet open={props.mobileOpen} onOpenChange={props.onMobileOpenChange}>
        <SheetContent side="left" className="w-[300px] gap-0 p-0">
          <SheetHeader className="border-b px-4 py-5">
            <SheetTitle className="flex items-center gap-2"><Library aria-hidden="true" className="size-4 text-primary" />Library navigation</SheetTitle>
            <SheetDescription>Browse source collections and jump to a workbench.</SheetDescription>
          </SheetHeader>
          <div className="overflow-y-auto px-3 py-5"><SidebarContents {...props} /></div>
        </SheetContent>
      </Sheet>
    </>
  );
}

function SidebarContents({ source, onSourceChange, onQuickSelect }: SidebarProps) {
  function jump(id: string) {
    document.getElementById(id)?.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  return (
    <div className="flex flex-col gap-6">
      <section className="flex flex-col gap-1" aria-labelledby="browse-label">
        <div id="browse-label" className="px-3 pb-2 font-mono text-[10px] uppercase tracking-[0.18em] text-muted-foreground">Browse</div>
        <Button variant="ghost" className="min-h-11 justify-start" onClick={() => jump("workbench")}><Sparkles aria-hidden="true" data-icon="inline-start" />Motion workbench</Button>
        <Button variant="ghost" className="min-h-11 justify-start" onClick={() => jump("library")}><Boxes aria-hidden="true" data-icon="inline-start" />All components</Button>
        <Button variant="ghost" className="min-h-11 justify-start" onClick={() => onQuickSelect("sf-symbol-lab")}><span className="flex size-4 items-center justify-center font-mono text-xs">SF</span>Symbol lab<ChevronRight aria-hidden="true" className="ml-auto" data-icon="inline-end" /></Button>
      </section>
      <section id="collections" className="flex flex-col gap-1" aria-labelledby="collections-label">
        <div id="collections-label" className="px-3 pb-2 font-mono text-[10px] uppercase tracking-[0.18em] text-muted-foreground">Source collections</div>
        {sources.map((item) => {
          const count = item.id === "all" ? sources.slice(1).reduce((total, current) => total + getSourceCount(current.id as SourceId), 0) : getSourceCount(item.id as SourceId);
          const active = source === item.id;
          return (
            <button key={item.id} type="button" onClick={() => { onSourceChange(item.id); jump("library"); }} className={cn("flex min-h-11 items-center justify-between rounded-md px-3 text-left text-sm transition-colors", active ? "bg-secondary font-medium text-foreground" : "text-muted-foreground hover:bg-secondary/60 hover:text-foreground")} aria-pressed={active}>
              <span>{item.label}</span><Badge variant={active ? "default" : "outline"} className="font-mono text-[10px] font-normal">{count}</Badge>
            </button>
          );
        })}
      </section>
      <section className="rounded-xl border bg-secondary/40 p-3">
        <div className="mb-2 font-mono text-[10px] uppercase tracking-[0.16em] text-primary">Built for handoff</div>
        <p className="text-xs leading-5 text-muted-foreground">Explore a state, tune the motion, then copy the SwiftUI and Xcode Preview code into your project.</p>
      </section>
      <div className="px-3 font-mono text-[9px] leading-5 text-muted-foreground">iOS 17+ / macOS 14+<br />Swift 6 · SwiftUI · Reduce Motion</div>
    </div>
  );
}
