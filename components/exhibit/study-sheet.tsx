"use client";

import type { ComponentEntry } from "@/lib/catalog";
import { Sheet, SheetContent, SheetDescription, SheetTitle } from "@/components/ui/sheet";
import { Workbench } from "@/components/workbench";

export function StudySheet({ entry, onClose }: { entry: ComponentEntry | null; onClose: () => void }) {
  return (
    <Sheet open={entry !== null} onOpenChange={(open) => !open && onClose()}>
      <SheetContent side="bottom" className="code-scroll h-[94svh] gap-0 overflow-y-auto rounded-t-2xl px-4 pb-10 pt-6 sm:px-8">
        <SheetTitle className="sr-only">{entry ? `Study ${entry.name}` : "Study"}</SheetTitle>
        <SheetDescription className="sr-only">Preview controls, Xcode preview scaffolding and Swift source for this piece.</SheetDescription>
        {entry && (
          <div className="mx-auto w-full max-w-6xl">
            <Workbench key={entry.id} entry={entry} />
          </div>
        )}
      </SheetContent>
    </Sheet>
  );
}
