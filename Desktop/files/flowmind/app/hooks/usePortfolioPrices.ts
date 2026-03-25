import { useState, useEffect, useCallback, useRef } from "react";
import type { PriceData } from "../lib/types";

// ═══════════════════════════════════════════════════
// usePortfolioPrices Hook
// ═══════════════════════════════════════════════════
// Fetches real-time prices for all portfolio holdings.
// Auto-refreshes every 5 minutes during market hours.
// Caches prices locally for offline access.

interface UsePricesReturn {
  prices: Map<string, PriceData>;
  eurUsdRate: number;
  isLoading: boolean;
  lastUpdated: Date | null;
  error: string | null;
  refresh: () => Promise<void>;
}

const CACHE_KEY = "flowmind_prices";
const REFRESH_INTERVAL = 5 * 60 * 1000; // 5 minutes

function isMarketOpen(): boolean {
  const now = new Date();
  const hour = now.getUTCHours();
  const day = now.getUTCDay();
  // Markets roughly open Mon-Fri, 8:00-21:00 UTC (covers US + EU)
  // Crypto is 24/7 so we always refresh
  return day >= 1 && day <= 5 && hour >= 7 && hour <= 21;
}

export function usePortfolioPrices(tickers: string[]): UsePricesReturn {
  const [prices, setPrices] = useState<Map<string, PriceData>>(new Map());
  const [eurUsdRate, setEurUsdRate] = useState(1.08);
  const [isLoading, setIsLoading] = useState(false);
  const [lastUpdated, setLastUpdated] = useState<Date | null>(null);
  const [error, setError] = useState<string | null>(null);
  const intervalRef = useRef<NodeJS.Timeout | null>(null);

  // ─── Load cached prices on mount ───
  useEffect(() => {
    try {
      const cached = localStorage.getItem(CACHE_KEY);
      if (cached) {
        const { prices: cachedPrices, eurUsdRate: cachedRate, timestamp } = JSON.parse(cached);
        const priceMap = new Map<string, PriceData>();
        Object.entries(cachedPrices).forEach(([k, v]) => priceMap.set(k, v as PriceData));
        setPrices(priceMap);
        setEurUsdRate(cachedRate || 1.08);
        setLastUpdated(new Date(timestamp));
      }
    } catch { }
  }, []);

  // ─── Fetch prices from API ───
  const tickersKey = tickers.join(",");
  const fetchPrices = useCallback(async () => {
    if (!tickersKey) return;

    setIsLoading(true);
    setError(null);

    try {
      const res = await fetch(`/api/finance?tickers=${tickersKey}`);
      if (!res.ok) throw new Error(`API error: ${res.status}`);

      const data = await res.json();
      const priceMap = new Map<string, PriceData>();

      (data.quotes || []).forEach((q: any) => {
        priceMap.set(q.ticker, {
          ticker: q.ticker,
          price: q.price,
          change: q.change,
          change_pct: q.change_pct,
          currency: q.currency,
          updated_at: q.updated_at,
        });
      });

      setPrices(priceMap);
      setEurUsdRate(data.eurUsdRate || 1.08);
      setLastUpdated(new Date());

      // Cache for offline
      const cacheObj: Record<string, PriceData> = {};
      priceMap.forEach((v, k) => { cacheObj[k] = v; });
      localStorage.setItem(CACHE_KEY, JSON.stringify({
        prices: cacheObj,
        eurUsdRate: data.eurUsdRate,
        timestamp: Date.now(),
      }));
    } catch (err: any) {
      console.error("Price fetch error:", err);
      setError(err.message);
    } finally {
      setIsLoading(false);
    }
  }, [tickersKey]);

  // ─── Auto-refresh ───
  useEffect(() => {
    fetchPrices(); // Initial fetch

    intervalRef.current = setInterval(() => {
      // Always refresh (crypto is 24/7, and we want fresh data)
      fetchPrices();
    }, REFRESH_INTERVAL);

    return () => {
      if (intervalRef.current) clearInterval(intervalRef.current);
    };
  }, [fetchPrices]);

  // ─── Online/Offline handling ───
  useEffect(() => {
    const handleOnline = () => fetchPrices();
    window.addEventListener("online", handleOnline);
    return () => window.removeEventListener("online", handleOnline);
  }, [fetchPrices]);

  return {
    prices,
    eurUsdRate,
    isLoading,
    lastUpdated,
    error,
    refresh: fetchPrices,
  };
}

// ─── Helper: Convert USD to EUR ───
export function toEUR(amount: number, currency: string, eurUsdRate: number): number {
  if (currency === "EUR") return amount;
  if (currency === "USD") return amount / eurUsdRate;
  return amount; // Fallback
}
