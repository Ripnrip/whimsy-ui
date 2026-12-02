import type { MetadataRoute } from "next";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "Whimsy — SwiftUI motion library",
    short_name: "Whimsy",
    description: "A living gallery of tactile SwiftUI components, motion recipes, SF Symbol effects, HUD primitives, and Lottie assets.",
    start_url: "/",
    display: "standalone",
    background_color: "#151812",
    theme_color: "#151812",
    icons: [
      {
        src: "/icons/whimsy-icon.png",
        sizes: "1024x1024",
        type: "image/png",
        purpose: "any",
      },
    ],
  };
}
