import type { AccentId } from "./catalog";

export type PreviewAppearance = "light" | "dark";
export type PreviewState = "idle" | "active" | "complete";
export type SymbolEffectId = "bounce" | "pulse" | "variable" | "replace";
export type SymbolName = "heart.fill" | "bell.badge" | "wifi" | "checkmark.circle";
export type SymbolRendering = "monochrome" | "hierarchical" | "palette";

export type PreviewSettings = {
  appearance: PreviewAppearance;
  accent: AccentId;
  playing: boolean;
  speed: number;
  response: number;
  damping: number;
  reduceMotion: boolean;
  state: PreviewState;
  symbolEffect: SymbolEffectId;
  symbolName: SymbolName;
  symbolRendering: SymbolRendering;
};

export const defaultPreviewSettings: PreviewSettings = {
  appearance: "dark",
  accent: "lime",
  playing: true,
  speed: 1,
  response: 0.45,
  damping: 0.65,
  reduceMotion: false,
  state: "active",
  symbolEffect: "bounce",
  symbolName: "heart.fill",
  symbolRendering: "hierarchical",
};
