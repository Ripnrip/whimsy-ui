"use client";

import { ArrowUp, LayoutGrid } from "lucide-react";
import { Button } from "@/components/ui/button";

export function ExhibitOutro({ count, onRestart, onCatalogue }: { count: number; onRestart: () => void; onCatalogue: () => void }) {
  return (
    <section aria-labelledby="hall-end" className="flex h-[100svh] snap-start flex-col justify-end gap-6 bg-background px-5 pb-[max(2rem,env(safe-area-inset-bottom))] pt-24 md:items-center md:justify-center md:text-center">
      <div className="flex max-w-xl flex-col gap-3">
        <p className="font-mono text-[11px] uppercase tracking-[0.18em] text-muted-foreground">End of the hall · {count} seen</p>
        <h2 id="hall-end" className="text-balance text-4xl font-semibold leading-[0.95] tracking-[-0.05em] md:text-6xl">That was every piece on view.</h2>
        <p className="text-pretty text-sm leading-relaxed text-muted-foreground">
          Whimsy UI previews are HTML5 Canvas parity GIFs. Live studies are browser approximations paired with real SwiftUI source. Orion entries are native ImageRenderer golden stills. Lottie animations remain © their respective authors.
        </p>
      </div>
      <div className="flex flex-col gap-2 sm:flex-row">
        <Button className="min-h-12" onClick={onRestart}><ArrowUp aria-hidden="true" data-icon="inline-start" />Back to the entrance</Button>
        <Button variant="outline" className="min-h-12" onClick={onCatalogue}><LayoutGrid aria-hidden="true" data-icon="inline-start" />Open the index</Button>
      </div>
      <div className="flex gap-5 text-sm text-muted-foreground">
        <a className="min-h-11 content-center hover:text-foreground" href="https://github.com/Ripnrip/whimsy-ui" target="_blank" rel="noreferrer">GitHub</a>
        <a className="min-h-11 content-center hover:text-foreground" href="https://github.com/Ripnrip/lottie-harvest" target="_blank" rel="noreferrer">Lottie Harvest</a>
      </div>
    </section>
  );
}
