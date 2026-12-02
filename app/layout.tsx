import type { Metadata, Viewport } from "next";
import Script from "next/script";
import { Geist, Geist_Mono } from "next/font/google";
import { Toaster } from "sonner";
import { TooltipProvider } from "@/components/ui/tooltip";
import "./globals.css";
import "./showcase.css";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: "Whimsy — SwiftUI motion library",
  description:
    "A living gallery of tactile SwiftUI components, motion recipes, SF Symbol effects, HUD primitives, and Lottie assets.",
  applicationName: "Whimsy Motion Library",
  manifest: "/manifest.webmanifest",
  icons: {
    icon: "/icons/whimsy-icon.png",
    apple: "/icons/whimsy-icon.png",
  },
  keywords: ["SwiftUI", "Swift", "animation", "SF Symbols", "Lottie", "component gallery"],
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  maximumScale: 1,
  themeColor: "#151812",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en" className="dark" suppressHydrationWarning>
      <body className={`${geistSans.variable} ${geistMono.variable} antialiased`}>
        <Script src="/vendor/lottie-player.js" strategy="beforeInteractive" />
        <TooltipProvider>{children}</TooltipProvider>
        <Toaster position="bottom-center" richColors closeButton />
      </body>
    </html>
  );
}
