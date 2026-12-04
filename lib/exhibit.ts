import { accentOptions, catalog, type AccentId, type ComponentEntry, type SourceId } from "./catalog";

export type SourceFilter = "all" | SourceId;

export const sourceAccent: Record<SourceId, AccentId> = {
  whimsy: "lime",
  vibekit: "cyan",
  motionkit: "amber",
  orion: "violet",
  lottie: "coral",
  studio: "lime",
};

export function accentValue(source: SourceId) {
  return accentOptions.find((accent) => accent.id === sourceAccent[source])?.value ?? "#d8f878";
}

export function plateNumber(index: number) {
  return String(index + 1).padStart(3, "0");
}

export function previewKindLabel(entry: ComponentEntry) {
  if (entry.preview === "image") return "Native still";
  if (entry.preview === "gif") return "Parity GIF";
  if (entry.preview === "lottie") return "Lottie";
  return "Live study";
}

export function filterExhibits(source: SourceFilter, query: string) {
  const normalized = query.trim().toLowerCase();
  return catalog.filter((entry) => {
    if (source !== "all" && entry.source !== source) return false;
    if (!normalized) return true;
    return [entry.name, entry.subtitle, entry.sourceLabel, entry.category, ...entry.tags].join(" ").toLowerCase().includes(normalized);
  });
}

export const collectionHeads: { source: SourceId; label: string; count: number; entry: ComponentEntry }[] = (
  ["whimsy", "vibekit", "motionkit", "orion", "lottie", "studio"] as SourceId[]
).flatMap((source) => {
  const members = catalog.filter((entry) => entry.source === source);
  if (members.length === 0) return [];
  const entry = members.find((member) => member.featured) ?? members[0];
  return [{ source, label: entry.sourceLabel, count: members.length, entry }];
});
