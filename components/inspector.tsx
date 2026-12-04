"use client";

import { Moon, Pause, Play, RotateCcw, SlidersHorizontal, Sun } from "lucide-react";
import { accentOptions, type ComponentEntry } from "@/lib/catalog";
import type { PreviewSettings, PreviewState, SymbolEffectId, SymbolName, SymbolRendering } from "@/lib/showcase-types";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Separator } from "@/components/ui/separator";
import { Slider } from "@/components/ui/slider";
import { Switch } from "@/components/ui/switch";
import { ToggleGroup, ToggleGroupItem } from "@/components/ui/toggle-group";
import { cn } from "@/lib/utils";

type InspectorProps = {
  entry: ComponentEntry;
  settings: PreviewSettings;
  onChange: (patch: Partial<PreviewSettings>) => void;
  onReplay: () => void;
};

export function Inspector({ entry, settings, onChange, onReplay }: InspectorProps) {
  const isStatic = entry.preview === "gif" || entry.preview === "image";
  const isLottie = entry.preview === "lottie";
  const isSymbol = entry.preview === "symbols";
  const hasState = ["symbols", "onair", "flare", "waveform", "aura", "dream", "context", "spring", "counter", "scroll"].includes(entry.preview);

  return (
    <Card className="gap-0 py-0">
      <CardHeader className="gap-1 border-b px-4 py-4">
        <CardTitle className="flex items-center gap-2 text-sm"><SlidersHorizontal aria-hidden="true" className="size-4 text-primary" />Inspector</CardTitle>
        <CardDescription className="text-xs">Tune the study, then copy the matching SwiftUI.</CardDescription>
      </CardHeader>
      <CardContent className="flex flex-col gap-5 p-4">
        <section className="flex flex-col gap-2" aria-labelledby="appearance-label">
          <span id="appearance-label" className="font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground">Preview appearance</span>
          <ToggleGroup type="single" value={settings.appearance} onValueChange={(value) => value && onChange({ appearance: value as PreviewSettings["appearance"] })} className="w-full" aria-label="Preview appearance">
            <ToggleGroupItem value="light" className="min-h-11 flex-1 text-xs"><Sun aria-hidden="true" />Light</ToggleGroupItem>
            <ToggleGroupItem value="dark" className="min-h-11 flex-1 text-xs"><Moon aria-hidden="true" />Dark</ToggleGroupItem>
          </ToggleGroup>
        </section>

        <section className="flex flex-col gap-2" aria-labelledby="accent-label">
          <div className="flex items-center justify-between">
            <span id="accent-label" className="font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground">Accent</span>
            <span className="font-mono text-[10px] text-muted-foreground">{settings.accent}</span>
          </div>
          <div className="flex items-center gap-1">
            {accentOptions.map((accent) => (
              <button
                key={accent.id}
                type="button"
                aria-label={`Use ${accent.label} accent`}
                aria-pressed={settings.accent === accent.id}
                onClick={() => onChange({ accent: accent.id })}
                className={cn("flex size-11 items-center justify-center rounded-lg border transition-colors", settings.accent === accent.id ? "border-foreground bg-secondary" : "border-transparent hover:bg-secondary/60")}
              >
                <span className="size-5 rounded-full ring-1 ring-black/10" style={{ background: accent.value }} />
              </button>
            ))}
          </div>
        </section>

        {isSymbol && (
          <>
            <Separator />
            <section className="flex flex-col gap-3" aria-labelledby="symbol-effect-label">
              <span id="symbol-effect-label" className="font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground">SF Symbol effect</span>
              <ToggleGroup type="single" value={settings.symbolEffect} onValueChange={(value) => value && onChange({ symbolEffect: value as SymbolEffectId })} className="grid w-full grid-cols-2" aria-label="SF Symbol effect">
                {(["bounce", "pulse", "variable", "replace"] as const).map((effect) => <ToggleGroupItem key={effect} value={effect} className="min-h-11 text-xs">{effect === "variable" ? "variableColor" : effect}</ToggleGroupItem>)}
              </ToggleGroup>
              <label className="flex flex-col gap-2 font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground" htmlFor="symbol-name">Symbol</label>
              <select id="symbol-name" value={settings.symbolName} onChange={(event) => onChange({ symbolName: event.target.value as SymbolName })} className="min-h-11 rounded-md border bg-background px-3 text-sm text-foreground">
                <option value="heart.fill">heart.fill</option>
                <option value="bell.badge">bell.badge</option>
                <option value="wifi">wifi</option>
                <option value="checkmark.circle">checkmark.circle</option>
              </select>
              <ToggleGroup type="single" value={settings.symbolRendering} onValueChange={(value) => value && onChange({ symbolRendering: value as SymbolRendering })} className="w-full" aria-label="Symbol rendering mode">
                {(["monochrome", "hierarchical", "palette"] as const).map((mode) => <ToggleGroupItem key={mode} value={mode} className="min-h-11 flex-1 px-2 text-[10px]">{mode}</ToggleGroupItem>)}
              </ToggleGroup>
            </section>
          </>
        )}

        {hasState && (
          <section className="flex flex-col gap-2" aria-labelledby="state-label">
            <span id="state-label" className="font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground">Animation state</span>
            <ToggleGroup type="single" value={settings.state} onValueChange={(value) => value && onChange({ state: value as PreviewState })} className="w-full" aria-label="Animation state">
              <ToggleGroupItem value="idle" className="min-h-11 flex-1 text-xs">Idle</ToggleGroupItem>
              <ToggleGroupItem value="active" className="min-h-11 flex-1 text-xs">Active</ToggleGroupItem>
              <ToggleGroupItem value="complete" className="min-h-11 flex-1 text-xs">Done</ToggleGroupItem>
            </ToggleGroup>
          </section>
        )}

        <Separator />

        <section className="flex flex-col gap-3" aria-labelledby="playback-label">
          <div className="flex items-center justify-between">
            <span id="playback-label" className="font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground">Playback</span>
            <span className="font-mono text-[10px] text-muted-foreground">{entry.preview === "image" ? "golden still" : isStatic ? "recorded loop" : `${settings.speed.toFixed(2)}×`}</span>
          </div>
          <div className="flex gap-2">
            <Button variant="secondary" className="min-h-11 flex-1" onClick={() => onChange({ playing: !settings.playing })} disabled={isStatic}>
              {settings.playing ? <Pause aria-hidden="true" data-icon="inline-start" /> : <Play aria-hidden="true" data-icon="inline-start" />}
              {settings.playing ? "Pause" : "Play"}
            </Button>
            <Button variant="outline" className="min-h-11 flex-1" onClick={onReplay}>
              <RotateCcw aria-hidden="true" data-icon="inline-start" />Replay
            </Button>
          </div>
          {!isStatic && (
            <>
              <div className="flex items-center justify-between font-mono text-[10px] text-muted-foreground"><label htmlFor="speed">Speed</label><span>{settings.speed.toFixed(2)}×</span></div>
              <Slider id="speed" aria-label="Animation speed" min={0.25} max={2} step={0.25} value={[settings.speed]} onValueChange={([value]) => onChange({ speed: value })} />
            </>
          )}
        </section>

        {!isStatic && !isLottie && (
          <section className="flex flex-col gap-4" aria-labelledby="spring-label">
            <span id="spring-label" className="font-mono text-[10px] uppercase tracking-[0.16em] text-muted-foreground">Spring tuning</span>
            <div className="flex flex-col gap-2">
              <div className="flex items-center justify-between font-mono text-[10px] text-muted-foreground"><label htmlFor="response">Response</label><span>{settings.response.toFixed(2)}s</span></div>
              <Slider id="response" aria-label="Spring response" min={0.1} max={1.2} step={0.05} value={[settings.response]} onValueChange={([value]) => onChange({ response: value })} />
            </div>
            <div className="flex flex-col gap-2">
              <div className="flex items-center justify-between font-mono text-[10px] text-muted-foreground"><label htmlFor="damping">Damping</label><span>{settings.damping.toFixed(2)}</span></div>
              <Slider id="damping" aria-label="Spring damping" min={0.1} max={1} step={0.05} value={[settings.damping]} onValueChange={([value]) => onChange({ damping: value })} />
            </div>
          </section>
        )}

        <div className="flex min-h-11 items-center justify-between gap-3 rounded-lg bg-secondary/60 px-3">
          <div className="flex flex-col gap-0.5"><label htmlFor="reduce-motion" className="text-xs font-medium">Reduce Motion</label><span className="font-mono text-[9px] text-muted-foreground">freeze ambient movement</span></div>
          <Switch id="reduce-motion" aria-label="Reduce Motion" checked={settings.reduceMotion} onCheckedChange={(checked) => onChange({ reduceMotion: checked })} />
        </div>

        {(isStatic || isLottie) && (
          <p className="text-xs leading-5 text-muted-foreground">{entry.preview === "image" ? "This is an actual Orion ImageRenderer golden still. Open the SwiftUI preview in Xcode for live motion and model-level tuning." : isStatic ? "This entry is a recorded parity GIF. Replay restarts the loop; use the SwiftUI preview in Xcode for model-level tuning." : "Playback controls call the local Lottie player. Spring tuning is not applicable to this asset."}</p>
        )}
      </CardContent>
    </Card>
  );
}
