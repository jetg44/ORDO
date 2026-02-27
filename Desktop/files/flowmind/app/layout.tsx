import type { Metadata, Viewport } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "FlowMind",
  description: "Personal command center — tasks, voice notes, portfolio, and links.",
  manifest: "/manifest.json",
  appleWebApp: {
    capable: true,
    statusBarStyle: "black-translucent",
    title: "FlowMind",
  },
  formatDetection: {
    telephone: false,
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  maximumScale: 1,
  userScalable: false,
  viewportFit: "cover",
  themeColor: "#000000",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <head>
        {/* PWA iOS Tags */}
        <meta name="apple-mobile-web-app-capable" content="yes" />
        <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent" />
        <meta name="apple-mobile-web-app-title" content="FlowMind" />
        <link rel="apple-touch-icon" href="/icon-192.png" />

        {/* Splash screens for iOS (optional, generated with pwa-asset-generator) */}
        <link rel="apple-touch-startup-image" href="/splash.png" />
      </head>
      <body className="safe-top">
        <main className="mx-auto max-w-[430px] min-h-screen relative">
          {children}
        </main>
      </body>
    </html>
  );
}
