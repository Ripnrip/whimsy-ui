"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import { getEntry, sources, type SourceId } from "@/lib/catalog";
import { accentValue, filterExhibits, type SourceFilter } from "@/lib/exhibit";
import { CatalogueSheet } from "@/components/exhibit/catalogue-sheet";
import { ExhibitHeader } from "@/components/exhibit/exhibit-header";
import { ExhibitIntro } from "@/components/exhibit/exhibit-intro";
import { ExhibitOutro } from "@/components/exhibit/exhibit-outro";
import { ExhibitPlate } from "@/components/exhibit/exhibit-plate";
import { StudySheet } from "@/components/exhibit/study-sheet";

function prefersReducedMotion() {
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
}

export function Exhibition() {
  const stageRef = useRef<HTMLDivElement>(null);
  const [source, setSource] = useState<SourceFilter>("all");
  const [query, setQuery] = useState("");
  const [activeIndex, setActiveIndex] = useState(-1);
  const [catalogueOpen, setCatalogueOpen] = useState(false);
  const [studyId, setStudyId] = useState<string | null>(null);
  const [isDark, setIsDark] = useState(true);

  const exhibits = useMemo(() => filterExhibits(source, query), [source, query]);
  const active = activeIndex >= 0 ? exhibits[activeIndex] : undefined;
  const filterLabel = source === "all" ? null : sources.find((item) => item.id === source)?.label ?? null;

  function goTo(index: number) {
    const target = stageRef.current?.querySelector(`[data-plate-index="${index}"]`);
    target?.scrollIntoView({ behavior: prefersReducedMotion() ? "auto" : "smooth", block: "start" });
  }

  function resetStage() {
    stageRef.current?.scrollTo({ top: 0 });
    setActiveIndex(-1);
  }

  function changeSource(next: SourceFilter) {
    setSource(next);
    resetStage();
  }

  function changeQuery(next: string) {
    setQuery(next);
    resetStage();
  }

  function enterCollection(next: SourceId) {
    setSource(next);
    window.requestAnimationFrame(() => goTo(0));
  }

  function pick(index: number) {
    setCatalogueOpen(false);
    window.requestAnimationFrame(() => goTo(index));
  }

  function toggleTheme() {
    setIsDark((current) => {
      const next = !current;
      document.documentElement.classList.toggle("dark", next);
      return next;
    });
  }

  const keyState = useRef({ activeIndex, count: exhibits.length, active, blocked: false });
  keyState.current = { activeIndex, count: exhibits.length, active, blocked: catalogueOpen || studyId !== null };

  useEffect(() => {
    function onKey(event: KeyboardEvent) {
      const { activeIndex: current, count, active: piece, blocked } = keyState.current;
      const target = event.target as HTMLElement | null;
      if (blocked || target?.closest("input, textarea, [contenteditable='true']")) return;
      if (event.key === "ArrowDown" || event.key === "j") {
        event.preventDefault();
        goTo(Math.min(current + 1, count - 1));
      } else if (event.key === "ArrowUp" || event.key === "k") {
        event.preventDefault();
        goTo(Math.max(current - 1, -1));
      } else if (event.key === "Enter" && piece && target === document.body) {
        setStudyId(piece.id);
      }
    }
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, []);

  return (
    <>
      <ExhibitHeader
        position={activeIndex + 1}
        total={exhibits.length}
        accent={active ? accentValue(active.source) : "var(--primary)"}
        filterLabel={filterLabel}
        isDark={isDark}
        onHome={() => goTo(-1)}
        onClearFilter={() => changeSource("all")}
        onCatalogue={() => setCatalogueOpen(true)}
        onToggleTheme={toggleTheme}
      />
      <main ref={stageRef} className="hall h-[100svh] snap-y snap-mandatory overflow-y-auto overscroll-contain" aria-label="The Whimsy Hall">
        <ExhibitIntro total={exhibits.length} onEnter={() => goTo(0)} onCollection={enterCollection} />
        {exhibits.map((entry, index) => (
          <ExhibitPlate key={entry.id} entry={entry} index={index} total={exhibits.length} rootRef={stageRef} onActive={setActiveIndex} onStudy={setStudyId} />
        ))}
        <ExhibitOutro count={exhibits.length} onRestart={() => goTo(-1)} onCatalogue={() => setCatalogueOpen(true)} />
      </main>
      <CatalogueSheet
        open={catalogueOpen}
        onOpenChange={setCatalogueOpen}
        exhibits={exhibits}
        source={source}
        query={query}
        onSourceChange={changeSource}
        onQueryChange={changeQuery}
        onPick={pick}
      />
      <StudySheet entry={studyId ? getEntry(studyId) : null} onClose={() => setStudyId(null)} />
    </>
  );
}
