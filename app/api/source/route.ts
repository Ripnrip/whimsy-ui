import { promises as fs } from "node:fs";
import path from "node:path";
import { NextRequest, NextResponse } from "next/server";
import { catalog } from "@/lib/catalog";

export const runtime = "nodejs";

export async function GET(request: NextRequest) {
  const id = request.nextUrl.searchParams.get("id");
  const entry = id ? catalog.find((item) => item.id === id) : undefined;

  if (!entry) {
    return NextResponse.json({ error: "Unknown catalog entry." }, { status: 404 });
  }
  if (!entry.sourcePath) {
    return NextResponse.json({ error: "This recipe has no local source file." }, { status: 404 });
  }

  const root = process.cwd();
  const requestedPath = path.join(/*turbopackIgnore: true*/ root, entry.sourcePath);
  if (requestedPath !== root && !requestedPath.startsWith(`${root}${path.sep}`)) {
    return NextResponse.json({ error: "Invalid source path." }, { status: 400 });
  }

  try {
    const source = await fs.readFile(/*turbopackIgnore: true*/ requestedPath, "utf8");
    return NextResponse.json(
      { source, path: path.relative(root, requestedPath), name: entry.name },
      { headers: { "Cache-Control": "public, max-age=3600" } },
    );
  } catch {
    return NextResponse.json({ error: "Source file is unavailable." }, { status: 404 });
  }
}
