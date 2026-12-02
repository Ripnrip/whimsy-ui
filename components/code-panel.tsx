"use client";

import { useState } from "react";
import useSWR from "swr";
import { Check, Copy, ExternalLink, FileCode2, LoaderCircle } from "lucide-react";
import { toast } from "sonner";
import type { ComponentEntry } from "@/lib/catalog";
import type { PreviewSettings } from "@/lib/showcase-types";
import { symbolSwiftCode } from "@/lib/swift-code";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardAction, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";

type SourceResponse = { source: string; path: string; name: string };

async function sourceFetcher(url: string): Promise<SourceResponse> {
  const response = await fetch(url);
  if (!response.ok) throw new Error("Source unavailable");
  return response.json() as Promise<SourceResponse>;
}

export function CodePanel({ entry, settings }: { entry: ComponentEntry; settings: PreviewSettings }) {
  const [tab, setTab] = useState("usage");
  const [copied, setCopied] = useState(false);
  const { data, error, isLoading } = useSWR(
    tab === "source" && entry.sourcePath ? `/api/source?id=${encodeURIComponent(entry.id)}` : null,
    sourceFetcher,
  );

  const code = tab === "source"
    ? data?.source ?? ""
    : tab === "preview"
      ? entry.id === "sf-symbol-lab" ? symbolSwiftCode(settings, true) : entry.previewCode
      : entry.id === "sf-symbol-lab" ? symbolSwiftCode(settings) : entry.code;

  async function copyCode() {
    if (!code) return;
    try {
      await navigator.clipboard.writeText(code);
      setCopied(true);
      toast.success(`${tab === "preview" ? "Xcode preview" : tab === "source" ? "Source" : "SwiftUI"} code copied`);
      window.setTimeout(() => setCopied(false), 1800);
    } catch {
      toast.error("Clipboard access is unavailable in this browser");
    }
  }

  return (
    <Card className="gap-0 overflow-hidden py-0" id="code">
      <CardHeader className="gap-3 border-b px-4 py-4 sm:px-5">
        <div className="flex items-start justify-between gap-3">
          <div className="flex flex-col gap-1">
            <CardTitle className="flex items-center gap-2 text-sm"><FileCode2 aria-hidden="true" className="size-4 text-primary" />Implementation</CardTitle>
            <CardDescription className="text-xs">Usage, Xcode preview scaffolding, and the original source.</CardDescription>
          </div>
          <CardAction>
            <Button asChild variant="ghost" size="sm" className="min-h-11 px-2 text-xs">
              <a href={entry.sourceUrl} target="_blank" rel="noreferrer">
                Open source<ExternalLink aria-hidden="true" data-icon="inline-end" />
              </a>
            </Button>
          </CardAction>
        </div>
      </CardHeader>
      <CardContent className="p-0">
        <Tabs value={tab} onValueChange={setTab}>
          <div className="flex flex-col gap-3 border-b px-3 py-3 sm:flex-row sm:items-center sm:justify-between sm:px-4">
            <TabsList className="w-full sm:w-auto" aria-label="Code views">
              <TabsTrigger value="usage" className="min-h-10 flex-1 sm:flex-none">SwiftUI</TabsTrigger>
              <TabsTrigger value="preview" className="min-h-10 flex-1 sm:flex-none">Xcode Preview</TabsTrigger>
              <TabsTrigger value="source" className="min-h-10 flex-1 sm:flex-none">Source</TabsTrigger>
            </TabsList>
            <Button variant="outline" size="sm" onClick={copyCode} disabled={!code || (tab === "source" && isLoading)} className="min-h-11 w-full sm:w-auto">
              {copied ? <Check aria-hidden="true" data-icon="inline-start" /> : <Copy aria-hidden="true" data-icon="inline-start" />}
              {copied ? "Copied" : "Copy code"}
            </Button>
          </div>
          <TabsContent value="usage" className="mt-0"><CodeBlock code={code} label="SwiftUI usage" /></TabsContent>
          <TabsContent value="preview" className="mt-0"><CodeBlock code={code} label="Xcode preview code" /></TabsContent>
          <TabsContent value="source" className="mt-0">
            {!entry.sourcePath ? (
              <div className="flex min-h-56 flex-col items-center justify-center gap-3 p-6 text-center">
                <Badge variant="secondary">External reference</Badge>
                <p className="max-w-md text-sm text-muted-foreground">This is a gallery recipe rather than a local source file. Use Open source to read Apple&apos;s native <code className="rounded bg-secondary px-1 font-mono text-[11px]">symbolEffect</code> documentation.</p>
              </div>
            ) : isLoading ? (
              <div className="flex min-h-56 items-center justify-center gap-2 font-mono text-xs text-muted-foreground"><LoaderCircle aria-hidden="true" className="size-4 animate-spin" />Reading {entry.sourcePath}</div>
            ) : error ? (
              <div className="flex min-h-56 flex-col items-center justify-center gap-3 p-6 text-center">
                <Badge variant="secondary">Source unavailable</Badge>
                <p className="max-w-md text-sm text-muted-foreground">This recipe does not have a local source file. Use the Open source link to read the upstream reference.</p>
              </div>
            ) : (
              <CodeBlock code={code} label={data?.path ?? "Original Swift source"} />
            )}
          </TabsContent>
        </Tabs>
      </CardContent>
    </Card>
  );
}

function CodeBlock({ code, label }: { code: string; label: string }) {
  return (
    <div className="bg-[#10130f] text-[#e5eadf]">
      <div className="flex items-center justify-between border-b border-white/10 px-4 py-2 font-mono text-[10px] tracking-[0.12em] text-[#8e9a86]">
        <span className="truncate">{label}</span>
        <Badge variant="outline" className="border-white/15 bg-white/5 text-[#b9c6ae]">SWIFT</Badge>
      </div>
      <pre aria-label={label} className="code-scroll max-h-[520px] overflow-auto p-4 font-mono text-[11px] leading-6 sm:text-xs">
        <code>
          {code.split("\n").map((line, index) => (
            <span key={`${index}-${line}`} className="flex min-w-max">
              <span aria-hidden="true" className="mr-5 inline-block w-6 select-none text-right text-[#53604d]">{index + 1}</span>
              <span className="whitespace-pre">{line || " "}</span>
            </span>
          ))}
        </code>
      </pre>
    </div>
  );
}
