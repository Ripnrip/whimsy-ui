"use client";

import { useState } from "react";
import { ArrowDownToLine, ExternalLink, GitBranch, Radio } from "lucide-react";
import type { ComponentEntry } from "@/lib/catalog";
import { defaultPreviewSettings, type PreviewSettings } from "@/lib/showcase-types";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { CodePanel } from "@/components/code-panel";
import { Inspector } from "@/components/inspector";
import { PreviewCanvas } from "@/components/preview-canvas";

export function Workbench({ entry }: { entry: ComponentEntry }) {
  const [settings, setSettings] = useState<PreviewSettings>(defaultPreviewSettings);
  const [runId, setRunId] = useState(0);

  function updateSettings(patch: Partial<PreviewSettings>) {
    setSettings((current) => ({ ...current, ...patch }));
  }

  function replay() {
    setRunId((value) => value + 1);
    setSettings((current) => ({ ...current, playing: true }));
  }

  function toggleState() {
    setSettings((current) => ({ ...current, state: current.state === "idle" ? "active" : "idle" }));
  }

  const previewTitle = entry.preview === "image" ? "Native golden snapshot" : entry.preview === "gif" ? "Parity preview" : "Live web study";

  return (
    <div className="flex flex-col gap-5">
      <header className="flex flex-col gap-4 pt-1 sm:flex-row sm:items-end sm:justify-between">
        <div className="flex min-w-0 flex-col gap-2">
          <div className="flex items-center gap-2 font-mono text-[10px] uppercase tracking-[0.18em] text-muted-foreground">
            <span className="text-primary">Motion workbench</span><span>/</span><span>{entry.sourceLabel}</span>
          </div>
          <h1 className="max-w-3xl text-3xl font-semibold tracking-[-0.04em] sm:text-4xl">{entry.name}</h1>
          <p className="max-w-2xl text-sm leading-6 text-muted-foreground sm:text-base">{entry.subtitle}</p>
          <div className="flex flex-wrap items-center gap-2 pt-1">
            <Badge variant="secondary" className="font-mono text-[10px] font-normal">{entry.category}</Badge>
            <Badge variant="outline" className="font-mono text-[10px] font-normal">{entry.platforms}</Badge>
            {entry.author && <Badge variant="outline" className="font-mono text-[10px] font-normal">by {entry.author}</Badge>}
          </div>
        </div>
        <div className="flex shrink-0 gap-2">
          <Button variant="outline" className="min-h-11" onClick={() => document.getElementById("code")?.scrollIntoView({ behavior: "smooth", block: "start" })}>
            <ArrowDownToLine aria-hidden="true" data-icon="inline-start" />Code
          </Button>
          <Button asChild variant="ghost" className="min-h-11">
            <a href={entry.sourceUrl} target="_blank" rel="noreferrer"><GitBranch aria-hidden="true" data-icon="inline-start" />Source<ExternalLink aria-hidden="true" data-icon="inline-end" /></a>
          </Button>
        </div>
      </header>

      <div className="grid items-start gap-5 xl:grid-cols-[minmax(0,1fr)_320px]">
        <Card className="gap-0 overflow-hidden py-0">
          <CardHeader className="flex-row items-center justify-between gap-3 border-b px-4 py-3 sm:px-5">
            <div className="flex items-center gap-2">
              <span className="relative flex size-2"><span className="absolute inline-flex size-full animate-ping rounded-full bg-primary opacity-50" /><span className="relative inline-flex size-2 rounded-full bg-primary" /></span>
              <CardTitle className="text-xs font-medium">{previewTitle}</CardTitle>
            </div>
            <CardDescription className="font-mono text-[10px] uppercase tracking-[0.14em]">{entry.preview === "image" ? "Orion · still frame" : `${settings.appearance} · ${settings.playing ? "playing" : "paused"}`}</CardDescription>
          </CardHeader>
          <CardContent className="p-0">
            <div className="preview-grid min-h-[320px] sm:min-h-[400px]" style={{ background: settings.appearance === "dark" ? "#101512" : "#f2eee5" }}>
              <PreviewCanvas entry={entry} settings={settings} runId={runId} onToggleState={toggleState} />
            </div>
          </CardContent>
          <CardFooter className="flex items-start justify-between gap-4 border-t px-4 py-3 sm:px-5">
            <p className="max-w-2xl text-[11px] leading-5 text-muted-foreground">{entry.note}</p>
            <span className="shrink-0 font-mono text-[10px] text-muted-foreground">run {String(runId + 1).padStart(2, "0")}</span>
          </CardFooter>
        </Card>
        <Inspector entry={entry} settings={settings} onChange={updateSettings} onReplay={replay} />
      </div>

      <CodePanel entry={entry} settings={settings} />
      <div className="flex items-center gap-2 text-[11px] text-muted-foreground"><Radio aria-hidden="true" className="size-3.5 text-primary" />Native rendering, haptics and Metal shaders belong in Xcode; this browser surface is for exploration and handoff.</div>
    </div>
  );
}
