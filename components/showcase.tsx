"use client";

import { useMemo, useState } from "react";
import { PackageSearch, Plus } from "lucide-react";
import { catalog, getEntry, sources, type SourceId } from "@/lib/catalog";
import { Button } from "@/components/ui/button";
import { CatalogFilters } from "@/components/catalog-filters";
import { ComponentCard } from "@/components/component-card";
import { LibrarySidebar } from "@/components/library-sidebar";
import { SiteHeader } from "@/components/site-header";
import { Workbench } from "@/components/workbench";

type SourceFilter = "all" | SourceId;

export function Showcase() {
  const [selectedId, setSelectedId] = useState("sf-symbol-lab");
  const [query, setQuery] = useState("");
  const [category, setCategory] = useState("All");
  const [source, setSource] = useState<SourceFilter>("all");
  const [visibleCount, setVisibleCount] = useState(24);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [isDark, setIsDark] = useState(true);

  const selected = getEntry(selectedId);
  const filtered = useMemo(() => {
    const normalized = query.trim().toLowerCase();
    return catalog.filter((entry) => {
      const matchesSource = source === "all" || entry.source === source;
      const matchesCategory = category === "All" || entry.category === category;
      const haystack = [entry.name, entry.subtitle, entry.sourceLabel, entry.category, ...entry.tags].join(" ").toLowerCase();
      return matchesSource && matchesCategory && (!normalized || haystack.includes(normalized));
    });
  }, [category, query, source]);

  function selectEntry(id: string) {
    setSelectedId(id);
    setMobileOpen(false);
    window.requestAnimationFrame(() => document.getElementById("workbench")?.scrollIntoView({ behavior: "smooth", block: "start" }));
  }

  function updateQuery(value: string) {
    setQuery(value);
    setVisibleCount(24);
  }

  function updateCategory(value: string) {
    setCategory(value);
    setVisibleCount(24);
  }

  function updateSource(value: SourceFilter) {
    setSource(value);
    setVisibleCount(24);
    setMobileOpen(false);
  }

  function clearFilters() {
    setQuery("");
    setCategory("All");
    setSource("all");
    setVisibleCount(24);
  }

  function toggleTheme() {
    setIsDark((current) => {
      const next = !current;
      document.documentElement.classList.toggle("dark", next);
      return next;
    });
  }

  return (
    <div className="min-h-screen">
      <SiteHeader isDark={isDark} onToggleTheme={toggleTheme} onMenu={() => setMobileOpen(true)} />
      <div className="mx-auto flex max-w-[1600px]">
        <LibrarySidebar source={source} onSourceChange={updateSource} onQuickSelect={selectEntry} mobileOpen={mobileOpen} onMobileOpenChange={setMobileOpen} />
        <main className="min-w-0 flex-1 px-4 py-6 sm:px-6 sm:py-8 xl:px-10" aria-label="SwiftUI component showcase">
          <div className="mb-5 flex flex-wrap items-center gap-x-5 gap-y-2 font-mono text-[10px] uppercase tracking-[0.14em] text-muted-foreground">
            <span><strong className="font-medium text-foreground">{catalog.length}</strong> studies</span>
            <span><strong className="font-medium text-foreground">55</strong> Whimsy components</span>
            <span><strong className="font-medium text-foreground">{sources.length - 1}</strong> source collections</span>
            <span className="text-primary">SwiftUI first</span>
          </div>
          <section id="workbench" className="scroll-mt-24" aria-label="Motion workbench">
            <Workbench key={selected.id} entry={selected} />
          </section>

          <section id="library" className="mt-12 scroll-mt-24" aria-labelledby="library-title">
            <div className="mb-5 flex flex-col gap-2 border-t pt-8 sm:flex-row sm:items-end sm:justify-between">
              <div className="flex flex-col gap-1">
                <div className="font-mono text-[10px] uppercase tracking-[0.18em] text-primary">The collection</div>
                <h2 id="library-title" className="text-2xl font-semibold tracking-[-0.035em]">Browse the library</h2>
                <p className="text-sm text-muted-foreground">Real Swift sources, animated states, and a preview for every experiment.</p>
              </div>
              <span className="font-mono text-[10px] text-muted-foreground">Select a card to inspect</span>
            </div>
            <CatalogFilters query={query} category={category} source={source} resultCount={filtered.length} onQueryChange={updateQuery} onCategoryChange={updateCategory} onSourceChange={updateSource} onClear={clearFilters} />
            {filtered.length > 0 ? (
              <>
                <div className="mt-5 grid grid-cols-2 gap-3 sm:gap-4 md:grid-cols-2 xl:grid-cols-3 2xl:grid-cols-4">
                  {filtered.slice(0, visibleCount).map((entry) => <ComponentCard key={entry.id} entry={entry} selected={entry.id === selected.id} onSelect={selectEntry} />)}
                </div>
                {visibleCount < filtered.length && (
                  <div className="mt-6 flex justify-center">
                    <Button variant="outline" className="min-h-11" onClick={() => setVisibleCount((count) => count + 24)}><Plus aria-hidden="true" data-icon="inline-start" />Show {Math.min(24, filtered.length - visibleCount)} more</Button>
                  </div>
                )}
              </>
            ) : (
              <div className="mt-5 flex min-h-64 flex-col items-center justify-center gap-3 rounded-xl border border-dashed text-center">
                <PackageSearch aria-hidden="true" className="size-8 text-muted-foreground" />
                <h3 className="text-sm font-medium">No components match those filters</h3>
                <p className="max-w-xs text-sm text-muted-foreground">Try a different effect, category, or source collection.</p>
                <Button variant="outline" className="min-h-11" onClick={clearFilters}>Clear filters</Button>
              </div>
            )}
          </section>

          <footer className="mt-14 flex flex-col gap-4 border-t pt-6 text-xs text-muted-foreground sm:flex-row sm:items-start sm:justify-between">
            <p className="max-w-xl leading-5">Whimsy UI previews are HTML5 Canvas parity GIFs. Live studies are browser approximations paired with real SwiftUI source. Orion entries are native ImageRenderer golden stills. Lottie animations remain © their respective authors.</p>
            <div className="flex shrink-0 gap-4"><a className="hover:text-foreground" href="https://github.com/Ripnrip/whimsy-ui" target="_blank" rel="noreferrer">GitHub</a><a className="hover:text-foreground" href="https://github.com/Ripnrip/lottie-harvest" target="_blank" rel="noreferrer">Lottie Harvest</a></div>
          </footer>
        </main>
      </div>
    </div>
  );
}
