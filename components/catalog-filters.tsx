"use client";

import { Search, X } from "lucide-react";
import { categories, sources, type SourceId } from "@/lib/catalog";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { cn } from "@/lib/utils";

type SourceFilter = "all" | SourceId;

type CatalogFiltersProps = {
  query: string;
  category: string;
  source: SourceFilter;
  resultCount: number;
  onQueryChange: (value: string) => void;
  onCategoryChange: (value: string) => void;
  onSourceChange: (value: SourceFilter) => void;
  onClear: () => void;
};

export function CatalogFilters({ query, category, source, resultCount, onQueryChange, onCategoryChange, onSourceChange, onClear }: CatalogFiltersProps) {
  const hasFilters = query.length > 0 || category !== "All" || source !== "all";
  return (
    <div className="flex flex-col gap-3">
      <div className="flex flex-col gap-2 sm:flex-row">
        <div className="relative min-w-0 flex-1">
          <Search aria-hidden="true" className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-muted-foreground" />
          <label htmlFor="component-search" className="sr-only">Search components</label>
          <Input id="component-search" type="search" value={query} onChange={(event) => onQueryChange(event.target.value)} placeholder="Search components, effects, sources…" className="min-h-12 pl-9 text-base" />
        </div>
        <div className="flex gap-2">
          <label htmlFor="source-filter" className="sr-only">Filter by source</label>
          <select id="source-filter" value={source} onChange={(event) => onSourceChange(event.target.value as SourceFilter)} className="min-h-12 min-w-0 flex-1 rounded-md border bg-background px-3 text-base text-foreground sm:flex-none sm:text-sm">
            {sources.map((item) => <option key={item.id} value={item.id}>{item.label}</option>)}
          </select>
          {hasFilters && <Button variant="ghost" size="icon" className="size-12 shrink-0" onClick={onClear} aria-label="Clear catalog filters"><X aria-hidden="true" /></Button>}
        </div>
      </div>
      <div className="flex items-center gap-2 overflow-x-auto pb-1" role="group" aria-label="Filter by category">
        {categories.map((item) => (
          <button key={item} type="button" onClick={() => onCategoryChange(item)} aria-pressed={category === item} className={cn("min-h-10 shrink-0 rounded-full border px-3 font-mono text-[10px] transition-colors", category === item ? "border-primary bg-primary text-primary-foreground" : "bg-transparent text-muted-foreground hover:bg-secondary hover:text-foreground")}>
            {item}
          </button>
        ))}
        <span className="ml-auto shrink-0 pl-2 font-mono text-[10px] text-muted-foreground">{resultCount} results</span>
      </div>
    </div>
  );
}
