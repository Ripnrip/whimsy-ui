"use client";

import { ArrowUpRight, Download } from "lucide-react";
import type { ComponentEntry } from "@/lib/catalog";
import { defaultPreviewSettings } from "@/lib/showcase-types";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { PreviewCanvas } from "@/components/preview-canvas";
import { cn } from "@/lib/utils";

export function ComponentCard({ entry, selected, onSelect }: { entry: ComponentEntry; selected: boolean; onSelect: (id: string) => void }) {
  return (
    <Card className={cn("group gap-0 overflow-hidden py-0 transition-[border-color,box-shadow] hover:border-foreground/30 hover:shadow-lg", selected && "border-primary ring-1 ring-primary/40")}>
      <CardContent className="p-0">
        <button type="button" onClick={() => onSelect(entry.id)} className="block h-36 w-full overflow-hidden bg-secondary text-left sm:h-40" aria-label={`Preview ${entry.name}`}>
          <PreviewCanvas entry={entry} settings={defaultPreviewSettings} runId={0} thumbnail />
        </button>
      </CardContent>
      <CardHeader className="gap-1 px-3 pb-2 pt-3">
        <div className="flex items-start justify-between gap-2">
          <CardTitle className="text-sm leading-5 tracking-[-0.01em]">{entry.name}</CardTitle>
          <Badge variant="outline" className="shrink-0 px-1.5 font-mono text-[9px] font-normal">{entry.category}</Badge>
        </div>
        <CardDescription className="line-clamp-2 min-h-8 text-xs leading-4">{entry.subtitle}</CardDescription>
      </CardHeader>
      <CardFooter className="flex items-center justify-between gap-2 px-3 pb-2 pt-0">
        <span className="flex min-w-0 items-center gap-1.5 truncate font-mono text-[9px] uppercase tracking-[0.1em] text-muted-foreground">
          <span className="size-1.5 shrink-0 rounded-full bg-primary/70" />{entry.sourceLabel}
        </span>
        <div className="flex shrink-0 items-center gap-1">
          {entry.downloads && <span className="hidden items-center gap-1 font-mono text-[9px] text-muted-foreground sm:flex"><Download aria-hidden="true" className="size-3" />{Math.round(entry.downloads / 1000)}k</span>}
          <Button variant="ghost" size="icon" className="size-11 -my-2 -mr-2" onClick={() => onSelect(entry.id)} aria-label={`Open ${entry.name} in workbench`}>
            <ArrowUpRight aria-hidden="true" />
          </Button>
        </div>
      </CardFooter>
    </Card>
  );
}
