"use client";

import {
  useEffect,
  useRef,
  useState,
  type CSSProperties,
  type ComponentType,
  type HTMLAttributes,
  type Ref,
} from "react";
import {
  ArrowUpRight,
  Bell,
  Check,
  CheckCircle2,
  Heart,
  Radio,
  Sparkles,
  Wifi,
} from "lucide-react";
import { accentOptions, type ComponentEntry } from "@/lib/catalog";
import type { PreviewSettings } from "@/lib/showcase-types";
import { cn } from "@/lib/utils";

type PreviewCanvasProps = {
  entry: ComponentEntry;
  settings: PreviewSettings;
  runId: number;
  thumbnail?: boolean;
  onToggleState?: () => void;
};

type PreviewProps = {
  settings: PreviewSettings;
  thumbnail: boolean;
  onToggleState: () => void;
};

function accentFor(settings: PreviewSettings) {
  return accentOptions.find((accent) => accent.id === settings.accent)?.value ?? "#d8f878";
}

function previewVariables(settings: PreviewSettings): CSSProperties {
  return {
    "--preview-accent": accentFor(settings),
    "--preview-speed": settings.speed,
    "--preview-response": `${settings.response}s`,
    "--preview-damping": settings.damping,
    "--preview-bg": settings.appearance === "dark" ? "#101512" : "#f2eee5",
    "--preview-panel": settings.appearance === "dark" ? "#18201b" : "#fffdf8",
    "--preview-fg": settings.appearance === "dark" ? "#eef3e8" : "#20271f",
    "--preview-muted": settings.appearance === "dark" ? "#9aa895" : "#687261",
  } as CSSProperties;
}

export function PreviewCanvas({ entry, settings, runId, thumbnail = false, onToggleState }: PreviewCanvasProps) {
  const style = previewVariables(settings);
  const toggle = onToggleState ?? (() => undefined);
  const shared = { settings, thumbnail, onToggleState: toggle };
  const className = cn(
    "relative flex h-full w-full items-center justify-center overflow-hidden",
    !thumbnail && "min-h-[320px] sm:min-h-[400px]",
    !settings.playing && "preview-play-paused",
    settings.reduceMotion && "preview-reduce-motion",
    thumbnail && "preview-thumbnail",
  );

  let content: React.ReactNode;
  switch (entry.preview) {
    case "symbols":
      content = <SymbolPreview {...shared} />;
      break;
    case "onair":
      content = <OnAirPreview {...shared} />;
      break;
    case "flare":
      content = <FlarePreview {...shared} />;
      break;
    case "waveform":
      content = <WaveformPreview {...shared} />;
      break;
    case "aura":
      content = <AuraPreview {...shared} />;
      break;
    case "dream":
      content = <AuraPreview {...shared} dream />;
      break;
    case "orbit":
      content = <OrbitPreview {...shared} />;
      break;
    case "context":
      content = <ContextPreview {...shared} />;
      break;
    case "spring":
      content = <SpringPreview {...shared} />;
      break;
    case "typewriter":
      content = <TypewriterPreview {...shared} />;
      break;
    case "counter":
      content = <CounterPreview {...shared} runId={runId} />;
      break;
    case "scroll":
      content = <ScrollPreview {...shared} />;
      break;
    case "lottie":
      content = <LottiePreview entry={entry} settings={settings} runId={runId} thumbnail={thumbnail} />;
      break;
    case "image":
      content = (
        <img
          key={`${entry.id}-${runId}`}
          src={entry.image}
          alt={`${entry.name} native Orion golden snapshot`}
          className={cn(
            "select-none",
            thumbnail ? "h-full w-full object-contain p-2" : "max-h-[390px] w-auto max-w-full rounded-[22px] shadow-2xl",
          )}
          draggable={false}
          loading={thumbnail ? "lazy" : "eager"}
        />
      );
      break;
    case "gif":
    default:
      content = (
        <img
          key={`${entry.id}-${runId}`}
          src={`/preview/${entry.gif}${thumbnail ? "" : `?run=${runId}`}`}
          alt={`${entry.name} animated SwiftUI parity preview`}
          className={cn(
            "select-none",
            thumbnail ? "h-full w-full object-cover" : "max-h-[390px] w-auto max-w-full rounded-[22px] shadow-2xl",
          )}
          draggable={false}
          loading={thumbnail ? "lazy" : "eager"}
        />
      );
      break;
  }

  return (
    <div
      className={className}
      style={style}
      data-appearance={settings.appearance}
      data-testid={`preview-${entry.id}`}
    >
      {content}
    </div>
  );
}

function SymbolPreview({ settings, thumbnail, onToggleState }: PreviewProps) {
  const icons = {
    "heart.fill": Heart,
    "bell.badge": Bell,
    wifi: Wifi,
    "checkmark.circle": CheckCircle2,
  } as const;
  const Icon = icons[settings.symbolName];
  const isActive = settings.state !== "idle";
  const effectClass = isActive ? `symbol-effect-${settings.symbolEffect}` : "";
  const color = accentFor(settings);
  const content = (
    <div className="relative flex flex-col items-center justify-center gap-5">
      <div className="relative flex size-32 items-center justify-center">
        {settings.symbolRendering !== "monochrome" && (
          <Icon
            aria-hidden="true"
            className="absolute size-20 opacity-25"
            style={{ color: settings.symbolRendering === "palette" ? "#ff9b83" : color, transform: "translate(5px, 5px)" }}
            fill={isActive ? "currentColor" : "none"}
          />
        )}
        <Icon
          aria-hidden="true"
          className={cn("relative size-20", effectClass)}
          style={{ color }}
          fill={isActive && settings.symbolName === "heart.fill" ? "currentColor" : "none"}
          strokeWidth={settings.symbolRendering === "monochrome" ? 1.5 : 1.8}
        />
        {isActive && settings.symbolEffect === "variable" && (
          <span className="absolute inset-0 rounded-full opacity-30 blur-2xl" style={{ background: color }} />
        )}
      </div>
      {!thumbnail && (
        <div className="flex flex-col items-center gap-1 text-center">
          <span className="font-mono text-[11px] tracking-[0.16em]" style={{ color: "var(--preview-fg)" }}>
            {settings.symbolName}
          </span>
          <span className="font-mono text-[10px] uppercase tracking-[0.18em]" style={{ color: "var(--preview-muted)" }}>
            .{settings.symbolEffect === "variable" ? "variableColor" : settings.symbolEffect} · tap to toggle
          </span>
        </div>
      )}
    </div>
  );

  return thumbnail ? content : (
    <button type="button" className="flex min-h-44 min-w-44 items-center justify-center" onClick={onToggleState} aria-label="Toggle SF Symbol animation">
      {content}
    </button>
  );
}

function OnAirPreview({ settings, thumbnail, onToggleState }: PreviewProps) {
  const active = settings.state !== "idle";
  const complete = settings.state === "complete";
  const accent = accentFor(settings);
  const lamp = (
    <div className="relative flex h-14 w-36 items-center rounded-full border border-white/40 bg-gradient-to-b from-[#f8f5f1] via-[#b7b1a8] to-[#d4cfc7] p-2 shadow-2xl">
      <div className="absolute inset-2 rounded-full bg-gradient-to-b from-[#5c564f] to-[#252321]" />
      <div
        className={cn(
          "relative z-10 size-10 rounded-full border-2 border-white/60 bg-[#121416] shadow-inner transition-transform",
          active ? "translate-x-[76px]" : "translate-x-0",
          active && "lamp-lens-live",
        )}
        style={{
          background: active
            ? `radial-gradient(circle at 35% 28%, #fff0e8 0%, ${accent} 18%, #e6321f 52%, #4b0d0a 100%)`
            : "radial-gradient(circle at 35% 28%, #5c6268 0%, #121416 72%)",
          transitionDuration: "var(--preview-response)",
        }}
      />
    </div>
  );

  const room = (
    <div
      className="relative h-[282px] w-[238px] max-w-full overflow-hidden rounded-[26px] border shadow-2xl transition-colors"
      style={{
        background: active ? "#171614" : "#e9e0d0",
        borderColor: active ? "#3b3029" : "#c4b5a0",
        color: active ? "#f5e9d4" : "#3a3632",
        transitionDuration: "var(--preview-response)",
      }}
    >
      <div className="absolute left-[142px] top-[38px] h-[92px] w-[76px] rounded-lg border-4 border-[#c4b5a0] bg-gradient-to-b from-[#8eb8d8] to-[#f3d7b0] p-1 opacity-90">
        <div className="absolute inset-x-1 bottom-1 h-8 rounded-b-sm bg-[#7f9a78] [clip-path:polygon(0_100%,0_45%,45%_0,100%_55%,100%_100%)]" />
        <div className="absolute left-1/2 top-0 h-full w-1 -translate-x-1/2 bg-[#c4b5a0]" />
        <div className="absolute left-0 top-1/2 h-1 w-full -translate-y-1/2 bg-[#c4b5a0]" />
      </div>
      <div className="absolute left-[28px] top-[116px] size-8 rounded-full bg-[#587449] shadow-[14px_8px_0_#748b5c,-8px_12px_0_#6b8258]" />
      <div className="absolute left-[34px] top-[148px] h-6 w-8 rounded-sm bg-[#8b4f3c]" />
      <div className="absolute left-[82px] top-[142px] h-[76px] w-1 bg-[#3a3632]" />
      <div className="absolute left-[70px] top-[214px] h-2 w-8 rounded-full bg-[#3a3632]" />
      <div className="absolute left-[70px] top-[116px] h-10 w-8 rounded-2xl bg-gradient-to-b from-[#c9a27a] to-[#7a5d46] ring-4 ring-[#2a2725]" />
      <div className="absolute inset-x-0 top-[22px] text-center font-serif text-[22px] tracking-wide">STUDIO</div>
      <div className="absolute inset-x-0 top-[50px] text-center font-mono text-[7px] tracking-[0.28em] opacity-60">ROOM 04 · LIVE SOUND</div>
      <div className="absolute inset-x-0 top-[142px] flex justify-center">
        {thumbnail ? lamp : (
          <button type="button" onClick={onToggleState} aria-label={active ? "Turn off on air lamp" : "Turn on on air lamp"} className="rounded-full focus-visible:outline-2 focus-visible:outline-offset-4">
            {lamp}
          </button>
        )}
      </div>
      <div className="absolute inset-x-0 bottom-[22px] flex flex-col items-center gap-1">
        <div className="flex items-center gap-2 font-mono text-[10px] font-semibold tracking-[0.2em]">
          <span className="size-1.5 rounded-full" style={{ background: active ? accent : "#8a8178" }} />
          {active ? "ON AIR" : "OFF AIR"}
        </div>
        <span className="font-mono text-[9px] opacity-60">{complete ? "00:42:18" : active ? "00:00:07" : "ready when you are"}</span>
      </div>
    </div>
  );

  return room;
}

function FlarePreview({ settings, thumbnail, onToggleState }: PreviewProps) {
  const active = settings.state !== "idle";
  const accent = accentFor(settings);
  const heart = (
    <div className="relative flex size-24 items-center justify-center">
      {active && Array.from({ length: 8 }, (_, index) => (
        <span
          key={index}
          className="flare-ribbon absolute h-12 w-2 rounded-full"
          style={{
            "--angle": `${index * 45}deg`,
            "--delay": `${index * 0.055}s`,
            background: `linear-gradient(to top, #f5cf70, ${accent}, #ff9b83)`,
          } as CSSProperties}
        />
      ))}
      <Heart
        aria-hidden="true"
        className={cn("relative z-10 size-20", active && "flare-heart")}
        style={{ color: active ? accent : "var(--preview-muted)" }}
        fill={active ? "currentColor" : "none"}
        strokeWidth={1.5}
      />
    </div>
  );

  const content = (
    <div className="flex flex-col items-center gap-5">
      {heart}
      {!thumbnail && (
        <span className="font-mono text-[10px] uppercase tracking-[0.18em]" style={{ color: "var(--preview-muted)" }}>
          {active ? "Liked · flare settled" : "Tap the heart"}
        </span>
      )}
    </div>
  );

  return thumbnail ? content : (
    <button type="button" onClick={onToggleState} className="flex min-h-44 min-w-44 items-center justify-center" aria-label={active ? "Unlike with solar flare" : "Like with solar flare"}>
      {content}
    </button>
  );
}

function WaveformPreview({ settings, thumbnail }: PreviewProps) {
  const active = settings.state !== "idle";
  const accent = accentFor(settings);
  return (
    <div className="flex w-full max-w-[310px] flex-col gap-6 rounded-[24px] border p-6" style={{ background: "var(--preview-panel)", borderColor: "var(--preview-muted)" }}>
      <div className="flex items-center justify-between font-mono text-[10px] tracking-[0.16em]" style={{ color: "var(--preview-muted)" }}>
        <span>ANDROMEDA / INPUT</span>
        <Radio aria-hidden="true" className="size-4" style={{ color: accent }} />
      </div>
      <div className="flex h-24 items-center justify-center gap-2">
        {Array.from({ length: thumbnail ? 8 : 12 }, (_, index) => (
          <span
            key={index}
            className={cn("w-1.5 rounded-full", active && "waveform-bar")}
            style={{
              height: `${22 + ((index * 17) % 58)}%`,
              background: accent,
              "--delay": `${index * 0.07}s`,
              opacity: active ? 1 : 0.35,
            } as CSSProperties}
          />
        ))}
      </div>
      <div className="flex items-center justify-between font-mono text-[10px]" style={{ color: "var(--preview-fg)" }}>
        <span>{active ? "LISTENING" : "DORMANT"}</span>
        <span style={{ color: accent }}>0.9s / phase</span>
      </div>
    </div>
  );
}

function AuraPreview({ settings, thumbnail, dream = false }: PreviewProps & { dream?: boolean }) {
  const accent = accentFor(settings);
  const label = dream ? "DREAM FIELD" : settings.state === "idle" ? "DORMANT" : settings.state === "complete" ? "STREAMING" : "THINKING";
  return (
    <div className="relative h-[270px] w-full max-w-[340px] overflow-hidden rounded-[26px] border border-[#203839] bg-[#040f12] text-[#e6f1f2]">
      <div className="absolute inset-0 opacity-70" style={{ background: `radial-gradient(circle at 30% 30%, ${accent}22, transparent 52%), radial-gradient(circle at 72% 70%, #00a8aa33, transparent 56%)` }} />
      <div className="aura-shape absolute left-1/2 top-1/2 size-40 -translate-x-1/2 -translate-y-1/2 border border-white/20" style={{ background: `radial-gradient(circle at 35% 30%, ${accent}99, #00a8aa33 48%, transparent 72%)`, filter: "blur(1px)" }} />
      <div className="absolute left-1/2 top-1/2 size-28 -translate-x-1/2 -translate-y-1/2 rounded-full border border-dashed border-white/30 orbit-ring" />
      <div className="absolute left-1/2 top-1/2 flex size-16 -translate-x-1/2 -translate-y-1/2 items-center justify-center rounded-full border border-white/30 bg-[#081619]/80">
        {dream ? <Sparkles aria-hidden="true" className="size-7" style={{ color: accent }} /> : <span className="size-3 rounded-full" style={{ background: accent, boxShadow: `0 0 24px ${accent}` }} />}
      </div>
      {dream && Array.from({ length: 9 }, (_, index) => (
        <span key={index} className="absolute size-1 rounded-full bg-[#e6f1f2]/70" style={{ left: `${12 + ((index * 29) % 76)}%`, top: `${14 + ((index * 37) % 68)}%` }} />
      ))}
      <div className="absolute inset-x-5 top-5 flex items-center justify-between font-mono text-[9px] tracking-[0.18em] text-[#8b9c9e]">
        <span>{dream ? "MEMORY / NIGHTLY" : "PRESENCE / AURA"}</span>
        <span className="size-1.5 rounded-full" style={{ background: accent }} />
      </div>
      <div className="absolute inset-x-5 bottom-5 flex items-center justify-between font-mono text-[10px] tracking-[0.16em]">
        <span>{label}</span>
        <span className="text-[#8b9c9e]">{dream ? "07 SCENES" : "REDUCE MOTION READY"}</span>
      </div>
    </div>
  );
}

function OrbitPreview({ settings, thumbnail }: PreviewProps) {
  const accent = accentFor(settings);
  return (
    <div className="relative flex size-56 items-center justify-center">
      <div className="orbit-ring absolute inset-5 rounded-full border border-dashed" style={{ borderColor: `${accent}88` }} />
      <div className="absolute inset-12 rounded-full border" style={{ borderColor: `${accent}33` }} />
      <div className="relative z-10 flex size-16 items-center justify-center rounded-full border bg-[var(--preview-panel)]" style={{ borderColor: accent }}>
        <span className="size-3 rounded-full" style={{ background: accent, boxShadow: `0 0 22px ${accent}` }} />
      </div>
      {[0, 120, 240].map((angle) => (
        <span key={angle} className="absolute left-1/2 top-1/2 size-3 rounded-full" style={{ background: accent, transform: `rotate(${angle}deg) translateY(-88px)`, transformOrigin: "0 0" }} />
      ))}
      {!thumbnail && <span className="absolute bottom-0 font-mono text-[10px] tracking-[0.18em]" style={{ color: "var(--preview-muted)" }}>ORBIT DOTS · 3 SATELLITES</span>}
    </div>
  );
}

function ContextPreview({ settings, thumbnail }: PreviewProps) {
  const [showBreakdown, setShowBreakdown] = useState(!thumbnail);
  const used = settings.state === "idle" ? 18_000 : settings.state === "complete" ? 59_000 : 39_000;
  const fraction = Math.round((used / 64_000) * 100);
  const accent = accentFor(settings);
  const rows = [["system prompt", "2,400"], ["tools", "5,100"], ["memory", "6,800"], ["conversation", "21,500"]];
  return (
    <div className="flex w-full max-w-[330px] flex-col gap-4 rounded-[22px] border p-5" style={{ background: "var(--preview-panel)", borderColor: "var(--preview-muted)" }}>
      <div className="flex items-center justify-between font-mono text-[10px] tracking-[0.14em]" style={{ color: "var(--preview-muted)" }}>
        <span>CONTEXT WINDOW</span>
        <span style={{ color: fraction > 90 ? "#f5cf70" : accent }}>{fraction > 90 ? "CRITICAL" : "NOMINAL"}</span>
      </div>
      <div className="flex items-end justify-between">
        <span className="font-mono text-4xl" style={{ color: "var(--preview-fg)" }}>{fraction}<span className="text-lg">%</span></span>
        <span className="font-mono text-[10px]" style={{ color: "var(--preview-muted)" }}>{used.toLocaleString()} / 64,000</span>
      </div>
      <div className="h-2 overflow-hidden rounded-full bg-[var(--preview-muted)]/20">
        <div className="h-full rounded-full transition-all" style={{ width: `${fraction}%`, background: fraction > 90 ? "#f5cf70" : accent, transitionDuration: "var(--preview-response)" }} />
      </div>
      {thumbnail ? (
        <span className="font-mono text-[9px]" style={{ color: "var(--preview-muted)" }}>4 categories · popover</span>
      ) : (
        <>
          <button type="button" className="flex min-h-11 items-center justify-between rounded-lg border px-3 font-mono text-[10px]" style={{ borderColor: "var(--preview-muted)", color: "var(--preview-fg)" }} onClick={() => setShowBreakdown((value) => !value)} aria-expanded={showBreakdown}>
            <span>Category breakdown</span>
            <ArrowUpRight aria-hidden="true" className={cn("size-4 transition-transform", showBreakdown && "rotate-45")} />
          </button>
          {showBreakdown && <div className="flex flex-col gap-2">
            {rows.map(([label, value]) => <div key={label} className="flex items-center justify-between font-mono text-[10px]" style={{ color: "var(--preview-muted)" }}><span>{label}</span><span style={{ color: "var(--preview-fg)" }}>{value}</span></div>)}
          </div>}
        </>
      )}
    </div>
  );
}

function SpringPreview({ settings, thumbnail, onToggleState }: PreviewProps) {
  const active = settings.state !== "idle";
  const accent = accentFor(settings);
  const cards = [
    { label: "Hover", icon: ArrowUpRight },
    { label: "Press", icon: Heart },
    { label: "Spring", icon: Sparkles },
  ];
  const content = (
    <div className="flex items-center justify-center gap-3">
      {cards.map(({ label, icon: Icon }, index) => (
        <div key={label} className={cn("flex size-[86px] flex-col items-center justify-center gap-2 rounded-[20px] border text-[10px] font-medium", index === 1 && active && "card-float")} style={{ background: index === 1 && active ? accent : "var(--preview-panel)", color: index === 1 && active ? "#20271f" : "var(--preview-fg)", borderColor: index === 1 && active ? accent : "var(--preview-muted)", transform: index === 1 && active ? "scale(1.06)" : "scale(1)", transitionDuration: "var(--preview-response)" }}>
          <Icon aria-hidden="true" className="size-6" />
          <span>{label}</span>
        </div>
      ))}
    </div>
  );
  return thumbnail ? content : <button type="button" onClick={onToggleState} className="flex min-h-44 min-w-44 items-center justify-center" aria-label="Toggle spring card press state">{content}</button>;
}

function TypewriterPreview({ settings, thumbnail }: PreviewProps) {
  const accent = accentFor(settings);
  return (
    <div className="flex w-full max-w-[340px] flex-col gap-5 rounded-[22px] border p-6" style={{ background: "var(--preview-panel)", borderColor: "var(--preview-muted)" }}>
      <div className="flex items-center gap-2 font-mono text-[10px] tracking-[0.16em]" style={{ color: "var(--preview-muted)" }}><span className="size-1.5 rounded-full" style={{ background: accent }} /> TYPEWRITER / TASK</div>
      <div className="min-h-16 font-mono text-lg" style={{ color: "var(--preview-fg)" }}>
        <span className="typewriter-text">Make something feel alive.</span><span className="type-caret ml-1 inline-block h-5 w-0.5 align-middle" style={{ background: accent }} />
      </div>
      <div className="font-mono text-[10px]" style={{ color: "var(--preview-muted)" }}>45 ms / character · cancellable</div>
    </div>
  );
}

function CounterPreview({ settings, thumbnail, runId }: PreviewProps & { runId: number }) {
  const target = settings.state === "complete" ? 10_000 : 2_082;
  const [value, setValue] = useState(settings.reduceMotion ? target : 0);
  const accent = accentFor(settings);

  useEffect(() => {
    if (settings.reduceMotion) {
      setValue(target);
      return;
    }
    if (!settings.playing) return;
    let frame = 0;
    const started = performance.now();
    const duration = 2000 / settings.speed;
    const tick = (now: number) => {
      const progress = Math.min(1, (now - started) / duration);
      const eased = 1 - Math.pow(1 - progress, 3);
      setValue(Math.round(target * eased));
      if (progress < 1) frame = requestAnimationFrame(tick);
    };
    frame = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(frame);
  }, [settings.playing, settings.reduceMotion, settings.speed, target, runId]);

  return (
    <div className="flex w-full max-w-[320px] flex-col gap-4 rounded-[22px] border p-6" style={{ background: "var(--preview-panel)", borderColor: "var(--preview-muted)" }}>
      <div className="font-mono text-[10px] tracking-[0.16em]" style={{ color: "var(--preview-muted)" }}>BASIC · 2 SEC</div>
      <div key={`${target}-${runId}`} className="counter-settle font-mono text-5xl tabular-nums" style={{ color: accent }}>{value.toLocaleString("en-US")}</div>
      <div className="flex items-center justify-between font-mono text-[10px]" style={{ color: "var(--preview-muted)" }}><span>Math.round</span><span>bounce 0</span></div>
      {!thumbnail && <div className="flex gap-2"><span className="rounded-md px-2 py-1 font-mono text-[9px]" style={{ background: `${accent}22`, color: accent }}>locale grouping</span><span className="rounded-md px-2 py-1 font-mono text-[9px]" style={{ background: `${accent}22`, color: accent }}>numericText</span></div>}
    </div>
  );
}

function ScrollPreview({ settings, thumbnail }: PreviewProps) {
  const accent = accentFor(settings);
  const activeIndex = settings.state === "idle" ? 0 : settings.state === "complete" ? 2 : 1;
  const sections = ["Work together", "See every change", "Stay in the loop"];
  return (
    <div className="flex w-full max-w-[340px] flex-col gap-3">
      <div className="mb-2 flex items-center gap-3 rounded-[20px] border p-4" style={{ background: `linear-gradient(120deg, ${accent}55, var(--preview-panel))`, borderColor: accent }}>
        <div className="flex size-12 items-center justify-center rounded-2xl" style={{ background: accent, color: "#20271f" }}><Sparkles aria-hidden="true" className={cn("size-6", settings.state !== "idle" && "symbol-effect-bounce")} /></div>
        <div><div className="font-mono text-[9px] tracking-[0.14em]" style={{ color: "var(--preview-muted)" }}>0{activeIndex + 1} / ACTIVE</div><div className="font-semibold" style={{ color: "var(--preview-fg)" }}>{sections[activeIndex]}</div></div>
      </div>
      {sections.map((section, index) => <div key={section} className={cn("scroll-card flex items-center gap-3 rounded-[16px] border p-3", index === activeIndex && "border-[var(--preview-accent)]")} style={{ "--delay": `${index * 0.18}s`, background: "var(--preview-panel)", borderColor: index === activeIndex ? accent : "var(--preview-muted)", opacity: index === activeIndex ? 1 : 0.62 } as CSSProperties}><span className="size-2 rounded-full" style={{ background: index === activeIndex ? accent : "var(--preview-muted)" }} /><span className="text-sm" style={{ color: "var(--preview-fg)" }}>{section}</span>{index === activeIndex && <Check aria-hidden="true" className="ml-auto size-4" style={{ color: accent }} />}</div>)}
      {!thumbnail && <span className="mt-2 text-center font-mono text-[9px] tracking-[0.16em]" style={{ color: "var(--preview-muted)" }}>scrollTransition · symbolEffect(.bounce)</span>}
    </div>
  );
}

type LottieElement = HTMLElement & {
  play?: () => void;
  pause?: () => void;
  setSpeed?: (speed: number) => void;
};

type LottiePlayerProps = HTMLAttributes<HTMLElement> & {
  src?: string;
  autoplay?: boolean;
  loop?: boolean;
  speed?: number;
  ref?: Ref<LottieElement>;
};

const LottiePlayer = "lottie-player" as unknown as ComponentType<LottiePlayerProps>;

function LottiePreview({ entry, settings, runId, thumbnail }: { entry: ComponentEntry; settings: PreviewSettings; runId: number; thumbnail: boolean }) {
  const playerRef = useRef<LottieElement>(null);

  useEffect(() => {
    const player = playerRef.current;
    if (!player) return;
    player.setSpeed?.(settings.speed);
    if (settings.playing && !settings.reduceMotion) player.play?.();
    else player.pause?.();
  }, [settings.playing, settings.reduceMotion, settings.speed]);

  return (
    <div className="relative flex w-full flex-col items-center justify-center gap-2">
      <LottiePlayer
        key={`${entry.id}-${runId}`}
        ref={playerRef}
        src={entry.lottie}
        autoplay={settings.playing && !settings.reduceMotion}
        loop
        speed={settings.speed}
        aria-label={`${entry.name} Lottie animation`}
        suppressHydrationWarning
      />
      {!thumbnail && <span className="font-mono text-[10px] tracking-[0.14em]" style={{ color: "var(--preview-muted)" }}>LOCAL JSON · LOTTIE PLAYER</span>}
    </div>
  );
}
