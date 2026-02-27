# FlowMind 🧠

**Personal command center** — Tasks, voice notes, portfolio tracker, and link saver. Built as a PWA for iPhone + MacBook, no App Store needed.

## Features

### 🎙️ Voice Capture + AI Transcription
- Record voice notes from the quick capture modal
- Whisper API transcribes in Italian, English, and German
- GPT-4o-mini suggests item type (task/note/idea) and energy level
- Waveform visualization during recording

### 📈 Portfolio Tracker
- Real-time prices via Twelve Data API (800 req/day free tier)
- Holdings by broker (Trade Republic, Scalable, Revolut, etc.)
- Asset allocation pie chart (ETF, Stock, Crypto)
- P&L per holding with percentage gains/losses
- EUR/USD conversion for mixed-currency portfolios
- Bank account balances for total net worth view

### 🔗 Link Saver
- Save URLs with title, notes, and tags
- Filter by category (Dev, Finance, Read Later, Research, Inspiration)
- Quick access from home screen

### ✅ Tasks, Notes & Ideas
- Quick capture with text or voice
- Energy tags: Deep Work 🧠, Quick Win ⚡, Low Energy 🌊
- Project-based organization with progress tracking
- Inbox for unassigned items
- Idea Parking Lot on home screen

### 📱 PWA (Progressive Web App)
- Install on iPhone: Safari → Share → Add to Home Screen
- Install on Mac: Chrome → Install App
- Offline support with service worker caching
- Local-first storage (IndexedDB) with Supabase sync

---

## Quick Start

### 1. Clone & Install

```bash
git clone <your-repo>
cd flowmind
npm install
```

### 2. Set up Environment Variables

```bash
cp .env.example .env.local
```

Fill in your keys:

| Variable | Where to get it | Required |
|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | [supabase.com](https://supabase.com) → New Project | Yes |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Supabase → Settings → API | Yes |
| `OPENAI_API_KEY` | [platform.openai.com](https://platform.openai.com/api-keys) | For voice |
| `TWELVE_DATA_API_KEY` | [twelvedata.com](https://twelvedata.com/apikey) | For prices |

### 3. Set up Supabase Database

1. Go to your Supabase project → SQL Editor
2. Paste the contents of `supabase/schema.sql`
3. Run the query
4. Enable Email auth in Authentication → Providers

### 4. Run Development Server

```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

### 5. Deploy to Vercel (free)

```bash
npx vercel
```

Add your environment variables in Vercel → Settings → Environment Variables.

---

## Install as PWA

### iPhone
1. Open your deployed URL in **Safari**
2. Tap **Share** (↑ icon) → **Add to Home Screen**
3. The app will appear as a native icon with full-screen mode

### Mac
1. Open in **Chrome**
2. Click the install icon in the address bar
3. Or: Menu → Install FlowMind

---

## Project Structure

```
flowmind/
├── app/
│   ├── api/
│   │   ├── finance/route.ts    # Real-time price API (Twelve Data + Yahoo)
│   │   └── transcribe/route.ts # Whisper transcription API
│   ├── components/             # UI components (extend as needed)
│   ├── hooks/
│   │   ├── useAudioRecorder.ts # Mic recording + waveform
│   │   └── usePortfolioPrices.ts # Auto-refreshing prices
│   ├── lib/
│   │   ├── db.ts               # Dexie (IndexedDB) local database
│   │   ├── supabase.ts         # Supabase client
│   │   └── types.ts            # TypeScript types
│   ├── globals.css             # Global styles
│   ├── layout.tsx              # Root layout with PWA meta tags
│   └── page.tsx                # Main app (all views)
├── public/
│   └── manifest.json           # PWA manifest
├── supabase/
│   └── schema.sql              # Database schema + RLS policies
├── .env.example                # Environment template
├── next.config.js              # Next.js + PWA config
├── tailwind.config.ts
└── package.json
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Next.js 14 (App Router) |
| UI | React 18 + Tailwind CSS |
| Charts | Recharts |
| Local Storage | Dexie (IndexedDB) |
| Backend | Supabase (Postgres + Auth + Realtime) |
| Voice | Web Audio API + OpenAI Whisper |
| AI | GPT-4o-mini (task extraction) |
| Finance | Twelve Data API / Yahoo Finance |
| PWA | next-pwa + Service Worker |
| Deployment | Vercel |

---

## API Free Tiers

| Service | Free Tier | Notes |
|---|---|---|
| Supabase | 500MB DB, 50K auth users | More than enough |
| OpenAI | Pay-per-use (~$0.006/min) | Whisper is very cheap |
| Twelve Data | 800 requests/day | ~160 refreshes for 5 tickers |
| Vercel | 100GB bandwidth | Plenty for personal use |

---

## Next Steps / Roadmap

- [ ] Auth flow (Supabase email/magic link)
- [ ] Full Supabase sync (currently local-first with sync queue)
- [ ] Share extension for iOS (save links from Safari)
- [ ] Widgets for iOS (show tasks on home screen)
- [ ] Weekly review summary (AI-generated)
- [ ] Drag & drop task reordering
- [ ] Recurring tasks
- [ ] Dark/light theme toggle
- [ ] Export data (CSV, JSON)
