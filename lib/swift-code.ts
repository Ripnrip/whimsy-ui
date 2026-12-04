import type { PreviewSettings } from "./showcase-types";

const swiftColors = {
  lime: ".mint",
  cyan: ".cyan",
  coral: ".orange",
  violet: ".purple",
  amber: ".yellow",
} as const;

export function symbolSwiftCode(settings: PreviewSettings, includePreview = false) {
  const color = swiftColors[settings.accent];
  const rendering = settings.symbolRendering === "monochrome"
    ? ""
    : `\n            .symbolRenderingMode(.${settings.symbolRendering})`;
  const effect = settings.symbolEffect === "replace"
    ? `\n            .contentTransition(.symbolEffect(.replace))`
    : `\n            .symbolEffect(.${settings.symbolEffect === "variable" ? "variableColor" : settings.symbolEffect}, value: isActive)`;
  const imageName = settings.symbolEffect === "replace"
    ? `isActive ? "${settings.symbolName}" : "${settings.symbolName.replace(".fill", "")}"`
    : `"${settings.symbolName}"`;
  const foreground = settings.symbolRendering === "palette"
    ? `.foregroundStyle(${color}, .secondary)`
    : `.foregroundStyle(${color})`;
  const body = `Button {\n        isActive.toggle()\n    } label: {\n        Image(systemName: ${imageName})\n            .font(.system(size: 64, weight: .semibold))\n            .frame(width: 88, height: 88)${rendering}\n            ${foreground}${effect}\n    }\n    .buttonStyle(.plain)\n    .accessibilityLabel("Toggle symbol animation")`;

  if (!includePreview) {
    return `@State private var isActive = false\n\n${body.replaceAll("\n        ", "\n    ")}`;
  }

  return `import SwiftUI\n\n#Preview("SF Symbol Lab") {\n    @Previewable @State var isActive = false\n\n    ${body}\n}`;
}
