import { promises as fs } from "node:fs";
import path from "node:path";
import { NextResponse } from "next/server";

export const runtime = "nodejs";

export async function GET(
  _request: Request,
  { params }: { params: Promise<{ asset: string }> },
) {
  const { asset } = await params;
  if (!/^[a-z0-9-]+\.gif$/.test(asset)) {
    return NextResponse.json({ error: "Invalid preview asset." }, { status: 400 });
  }

  const root = process.cwd();
  const docsRoot = path.join(root, "docs");
  const filePath = path.resolve(docsRoot, asset);
  if (!filePath.startsWith(`${docsRoot}${path.sep}`)) {
    return NextResponse.json({ error: "Invalid preview path." }, { status: 400 });
  }

  try {
    const file = await fs.readFile(filePath);
    return new Response(new Uint8Array(file), {
      headers: {
        "Content-Type": "image/gif",
        "Cache-Control": "public, max-age=31536000, immutable",
        "X-Content-Type-Options": "nosniff",
      },
    });
  } catch {
    return NextResponse.json({ error: "Preview asset is unavailable." }, { status: 404 });
  }
}
