import type { Config } from "tailwindcss";

const config: Config = {
  content: ["./app/**/*.{js,ts,jsx,tsx,mdx}", "./components/**/*.{js,ts,jsx,tsx,mdx}"],
  theme: {
    extend: {
      colors: {
        surface: { DEFAULT: "#1c1c1e", hover: "#2c2c2e", deep: "#0a0a0a" },
        accent: { DEFAULT: "#007AFF", glow: "rgba(0,122,255,0.35)" },
        gain: "#30d158",
        loss: "#ff453a",
        voice: "#ff453a",
      },
      fontFamily: {
        sans: ["-apple-system", "BlinkMacSystemFont", "SF Pro Display", "SF Pro Text", "sans-serif"],
        mono: ["SF Mono", "Menlo", "monospace"],
      },
      borderRadius: { card: "16px", pill: "20px" },
    },
  },
  plugins: [],
};
export default config;
