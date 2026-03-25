import { NextRequest, NextResponse } from "next/server";

// ═══════════════════════════════════════════════════
// Finance API Route
// ═══════════════════════════════════════════════════
// Fetches real-time prices for stocks, ETFs, and crypto.
// Uses Twelve Data as primary (800 req/day free) with
// Yahoo Finance as fallback (no key needed but less reliable).

interface QuoteResult {
  ticker: string;
  price: number;
  change: number;
  change_pct: number;
  currency: string;
  name: string;
  updated_at: string;
}

// ─── Twelve Data API ───
async function fetchTwelveData(tickers: string[]): Promise<QuoteResult[]> {
  const apiKey = process.env.TWELVE_DATA_API_KEY;
  if (!apiKey) throw new Error("TWELVE_DATA_API_KEY not set");

  const symbols = tickers.join(",");
  const res = await fetch(
    `https://api.twelvedata.com/quote?symbol=${symbols}&apikey=${apiKey}`,
    { next: { revalidate: 300 } } // Cache 5 min
  );

  if (!res.ok) throw new Error(`Twelve Data error: ${res.status}`);
  const data = await res.json();

  // Single ticker returns object, multiple returns array
  const quotes = Array.isArray(data) ? data : [data];

  return quotes
    .filter((q: any) => q.symbol && !q.code) // Filter errors
    .map((q: any) => ({
      ticker: q.symbol,
      price: parseFloat(q.close) || parseFloat(q.previous_close) || 0,
      change: parseFloat(q.change) || 0,
      change_pct: parseFloat(q.percent_change) || 0,
      currency: q.currency || "USD",
      name: q.name || q.symbol,
      updated_at: q.datetime || new Date().toISOString(),
    }));
}

// ─── Yahoo Finance Fallback (no API key needed) ───
async function fetchYahooFinance(tickers: string[]): Promise<QuoteResult[]> {
  const symbols = tickers.join(",");
  const res = await fetch(
    `https://query1.finance.yahoo.com/v7/finance/quote?symbols=${symbols}`,
    {
      headers: { "User-Agent": "Mozilla/5.0" },
      next: { revalidate: 300 },
    }
  );

  if (!res.ok) throw new Error(`Yahoo Finance error: ${res.status}`);
  const data = await res.json();
  const quotes = data?.quoteResponse?.result || [];

  return quotes.map((q: any) => ({
    ticker: q.symbol,
    price: q.regularMarketPrice || 0,
    change: q.regularMarketChange || 0,
    change_pct: q.regularMarketChangePercent || 0,
    currency: q.currency || "USD",
    name: q.shortName || q.symbol,
    updated_at: new Date(q.regularMarketTime * 1000).toISOString(),
  }));
}

// ─── Exchange Rate Helper ───
async function getEURUSD(): Promise<number> {
  try {
    const apiKey = process.env.TWELVE_DATA_API_KEY;
    if (apiKey) {
      const res = await fetch(
        `https://api.twelvedata.com/exchange_rate?symbol=EUR/USD&apikey=${apiKey}`,
        { next: { revalidate: 3600 } }
      );
      const data = await res.json();
      return parseFloat(data.rate) || 1.08;
    }
  } catch {}
  return 1.08; // Fallback rate
}

// ─── API Handler ───
export async function GET(request: NextRequest) {
  const { searchParams } = new URL(request.url);
  const tickers = searchParams.get("tickers")?.split(",").filter(Boolean);

  if (!tickers || tickers.length === 0) {
    return NextResponse.json({ error: "No tickers provided" }, { status: 400 });
  }

  if (tickers.length > 20) {
    return NextResponse.json({ error: "Max 20 tickers per request" }, { status: 400 });
  }

  try {
    // Try Twelve Data first, fallback to Yahoo
    let quotes: QuoteResult[];
    try {
      quotes = await fetchTwelveData(tickers);
    } catch (err) {
      console.warn("Twelve Data failed, trying Yahoo Finance:", err);
      quotes = await fetchYahooFinance(tickers);
    }

    // Get EUR/USD rate for currency conversion
    const eurUsdRate = await getEURUSD();

    return NextResponse.json({
      quotes,
      eurUsdRate,
      source: process.env.TWELVE_DATA_API_KEY ? "twelve_data" : "yahoo",
      cached_until: new Date(Date.now() + 300000).toISOString(),
    });
  } catch (err) {
    console.error("Finance API error:", err);
    return NextResponse.json(
      { error: "Failed to fetch prices", details: String(err) },
      { status: 500 }
    );
  }
}

// ─── Historical Data ───
export async function POST(request: NextRequest) {
  const body = await request.json();
  const { ticker, interval = "1month", outputsize = 12 } = body;

  if (!ticker) {
    return NextResponse.json({ error: "No ticker provided" }, { status: 400 });
  }

  try {
    const apiKey = process.env.TWELVE_DATA_API_KEY;
    if (!apiKey) throw new Error("No API key");

    const res = await fetch(
      `https://api.twelvedata.com/time_series?symbol=${ticker}&interval=${interval}&outputsize=${outputsize}&apikey=${apiKey}`,
      { next: { revalidate: 3600 } }
    );
    const data = await res.json();

    return NextResponse.json({
      ticker,
      history: (data.values || []).map((v: any) => ({
        date: v.datetime,
        close: parseFloat(v.close),
        volume: parseInt(v.volume) || 0,
      })).reverse(),
    });
  } catch (err) {
    return NextResponse.json({ error: "Failed to fetch history" }, { status: 500 });
  }
}
