const withPWA = require("next-pwa")({
  dest: "public",
  register: true,
  skipWaiting: true,
  disable: process.env.NODE_ENV === "development",
  runtimeCaching: [
    {
      // Cache API responses for finance data (5 min)
      urlPattern: /^https:\/\/query[12]\.finance\.yahoo\.com\/.*/i,
      handler: "StaleWhileRevalidate",
      options: {
        cacheName: "finance-api",
        expiration: { maxEntries: 50, maxAgeSeconds: 300 },
      },
    },
    {
      // Cache app pages
      urlPattern: /^\/.*/i,
      handler: "NetworkFirst",
      options: {
        cacheName: "app-pages",
        expiration: { maxEntries: 50, maxAgeSeconds: 86400 },
      },
    },
  ],
});

/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
};

module.exports = withPWA(nextConfig);
