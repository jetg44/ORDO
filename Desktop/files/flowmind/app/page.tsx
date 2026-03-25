"use client";

import { useState, useEffect, useRef, useMemo } from "react";
import { useLiveQuery } from "dexie-react-hooks";
import {
  PieChart, Pie, Cell, AreaChart, Area, BarChart, Bar, XAxis, Tooltip, ResponsiveContainer, YAxis,
} from "recharts";
import { db, addItem, updateItem, deleteItem, toggleItemDone, addProject, addLink, deleteLink, seedDemoData } from "./lib/db";
import { useAudioRecorder } from "./hooks/useAudioRecorder";
import { usePortfolioPrices, toEUR } from "./hooks/usePortfolioPrices";
import type { Item, Project, Holding, Broker, BankAccount, SavedLink, ViewId, ItemType, EnergyLevel, LinkTag } from "./lib/types";

// ═══════════════════════════════════════════════════
// CONSTANTS
// ═══════════════════════════════════════════════════

// Universal ID generator fallback for mobile HTTP access
const generateId = () => {
  return typeof crypto !== "undefined" && crypto.randomUUID
    ? crypto.randomUUID()
    : Date.now().toString(36) + Math.random().toString(36).substring(2, 9);
};

const ENERGY_TAGS: Record<string, { label: string; color: string; icon: string }> = {
  deep: { label: "Deep Work", color: "#8b5cf6", icon: "🧠" },
  quick: { label: "Quick Win", color: "#10b981", icon: "⚡" },
  low: { label: "Low Energy", color: "#64748b", icon: "🌊" },
};

// ═══════════════════════════════════════════════════
// COMPONENTS
// ═══════════════════════════════════════════════════
// Unified Charts Widget Component to respect Rules of Hooks
const UnifiedChartsWidget = ({ oneMonthChartData, holdingsByType }: { oneMonthChartData: any[], holdingsByType: any[] }) => {
  const scrollRef = useRef<HTMLDivElement>(null);
  const [chartIndex, setChartIndex] = useState(0);

  const handleScroll = (dir: "left" | "right") => {
    if (scrollRef.current) {
      const newIndex = dir === "left" ? 0 : 1;
      setChartIndex(newIndex);
      scrollRef.current.scrollTo({
        left: newIndex * scrollRef.current.clientWidth,
        behavior: "smooth"
      });
    }
  };

  return (
    <div className="card" style={{ marginBottom: 16, padding: "20px 16px 16px", position: "relative", minHeight: 220, overflow: "hidden" }}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 16 }}>
        <p style={{ fontSize: 13, color: "var(--text-primary)", fontWeight: 700, margin: 0 }}>
          {chartIndex === 0 ? "1-Month Performance" : "Asset Allocation"}
        </p>
        <div style={{ display: "flex", gap: 8 }}>
          <button
            onClick={() => handleScroll("left")}
            style={{ background: chartIndex === 0 ? "rgba(255,255,255,0.1)" : "transparent", border: "1px solid rgba(255,255,255,0.1)", borderRadius: "50%", width: 24, height: 24, display: "flex", alignItems: "center", justifyContent: "center", cursor: "pointer", color: chartIndex === 0 ? "#fff" : "#666" }}
          >←</button>
          <button
            onClick={() => handleScroll("right")}
            style={{ background: chartIndex === 1 ? "rgba(255,255,255,0.1)" : "transparent", border: "1px solid rgba(255,255,255,0.1)", borderRadius: "50%", width: 24, height: 24, display: "flex", alignItems: "center", justifyContent: "center", cursor: "pointer", color: chartIndex === 1 ? "#fff" : "#666" }}
          >→</button>
        </div>
      </div>

      <div
        ref={scrollRef}
        style={{ display: "flex", overflowX: "hidden", scrollSnapType: "x mandatory", scrollBehavior: "smooth", margin: "0 -16px", padding: "0 16px" }}
      >
        {/* 12-Month Performance Graph */}
        <div style={{ height: 180, minWidth: "100%", flexShrink: 0, paddingRight: 32, marginLeft: -20, scrollSnapAlign: "start" }}>
          <ResponsiveContainer width="100%" height="100%">
            <BarChart data={oneMonthChartData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
              <XAxis dataKey="date" stroke="var(--text-muted)" fontSize={11} tickLine={false} axisLine={false} dy={10} />
              <YAxis
                stroke="var(--text-muted)"
                fontSize={11}
                tickLine={false}
                axisLine={false}
                tickFormatter={(value) => `€${Math.round(value / 1000)}k`}
                dx={-10}
              />
              <Tooltip
                contentStyle={{ background: "rgba(17, 17, 17, 0.9)", border: "1px solid rgba(255,255,255,0.1)", borderRadius: 12, fontSize: 13 }}
                itemStyle={{ color: "var(--text-primary)", fontWeight: 700 }}
                cursor={{ fill: "rgba(255,255,255,0.05)" }}
                formatter={(value: number) => [`€${value.toLocaleString("de-DE", { minimumFractionDigits: 0 })}`, "Value"]}
              />
              <Bar dataKey="value" radius={[4, 4, 4, 4]}>
                {oneMonthChartData.map((entry, index) => (
                  <Cell key={`cell-${index}`} fill={entry.color} />
                ))}
              </Bar>
            </BarChart>
          </ResponsiveContainer>
        </div>

        {/* Asset Allocation */}
        <div className="asset-allocation-flex">
          <div style={{ width: 110, height: 110 }}>
            <ResponsiveContainer>
              <PieChart>
                <Pie data={holdingsByType} dataKey="value" cx="50%" cy="50%" innerRadius={30} outerRadius={50} paddingAngle={3} strokeWidth={0}>
                  {holdingsByType.map((_, i) => <Cell key={i} fill={PIE_COLORS[i % PIE_COLORS.length]} />)}
                </Pie>
              </PieChart>
            </ResponsiveContainer>
          </div>
          <div style={{ flex: 1, width: "100%" }}>
            {holdingsByType.map((h, i) => (
              <div key={h.name} style={{ display: "flex", justifyContent: "space-between", padding: "6px 0" }}>
                <div style={{ display: "flex", alignItems: "center", gap: 8 }}><div style={{ width: 10, height: 10, borderRadius: 3, background: PIE_COLORS[i % PIE_COLORS.length] }} /><span style={{ fontSize: 13, color: "var(--text-secondary)" }}>{h.name}</span></div>
                <span style={{ fontSize: 13, fontWeight: 600, color: "var(--text-primary)" }}>{h.pct}%</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
};

const TYPE_CONFIG: Record<string, { icon: string; color: string }> = {
  task: { icon: "☐", color: "#3b82f6" },
  note: { icon: "📝", color: "#f59e0b" },
  idea: { icon: "💡", color: "#a855f7" },
};

const PIE_COLORS = ["#6366f1", "#06b6d4", "#f59e0b", "#ec4899"];

// ═══════════════════════════════════════════════════
// MAIN APP COMPONENT
// ═══════════════════════════════════════════════════

export default function FlowMindApp() {
  // ─── Navigation State ───
  const [currentView, setCurrentView] = useState<ViewId>("home");
  const [selectedItem, setSelectedItem] = useState<string | null>(null);
  const [portfolioTab, setPortfolioTab] = useState<"overview" | "holdings" | "brokers">("overview");

  // ─── Capture Modal State ───
  const [showCapture, setShowCapture] = useState(false);
  const [captureMode, setCaptureMode] = useState<"text" | "audio">("text");
  const [captureText, setCaptureText] = useState("");
  const [captureType, setCaptureType] = useState<ItemType>("task");
  const [captureProject, setCaptureProject] = useState<string | null>(null);
  const [captureEnergy, setCaptureEnergy] = useState<EnergyLevel | null>(null);

  // ─── Chat Bot State ───
  const [showChat, setShowChat] = useState(false);
  const [chatInput, setChatInput] = useState("");
  const [chatMessages, setChatMessages] = useState<{ role: "ai" | "user", text: string }[]>([
    { role: "ai", text: "Hi there! I'm your FlowMind Assistant. How can I help you find focus today?" }
  ]);
  // ─── Voice Capture State ───
  const [editableTranscript, setEditableTranscript] = useState("");
  const [detectedDeadline, setDetectedDeadline] = useState<string | null>(null);
  const [aiConfidence, setAiConfidence] = useState<number>(0);
  const [splitConfirmation, setSplitConfirmation] = useState<string | null>(null);
  const [audioLang, setAudioLang] = useState<"en" | "it">("en");

  const inputRef = useRef<HTMLTextAreaElement>(null);

  // ─── Dexie Live Queries (auto-update on DB changes) ───
  const items = useLiveQuery(() => db.items.orderBy("created_at").reverse().toArray()) || [];
  const projects = useLiveQuery(() => db.projects.toArray()) || [];
  const holdings = useLiveQuery(() => db.holdings.toArray()) || [];
  const brokers = useLiveQuery(() => db.brokers.toArray()) || [];
  const bankAccounts = useLiveQuery(() => db.bankAccounts.toArray()) || [];
  const portfolioHistory = useLiveQuery(() => db.portfolioHistory.orderBy("date").toArray()) || [];

  // ─── Audio Recorder ───
  const recorder = useAudioRecorder();

  // ─── Real-time Prices ───
  const tickers = holdings.map((h) => h.ticker);
  const { prices, eurUsdRate, isLoading: pricesLoading, lastUpdated: pricesUpdated, refresh: refreshPrices } = usePortfolioPrices(tickers);

  // ─── Seed demo data on first load ───
  useEffect(() => {
    seedDemoData("demo-user");
  }, []);

  // ─── Voice Capture Processing ───
  useEffect(() => {
    if (recorder.transcript) {
      setEditableTranscript(recorder.transcript);

      const words = recorder.transcript.trim().split(/\s+/).length;
      if (words > 20) setAiConfidence(85);
      else if (words >= 10) setAiConfidence(65);
      else setAiConfidence(40);

      if (projects.length > 0) {
        const lowerTranscript = recorder.transcript.toLowerCase();
        const match = projects.find(p => lowerTranscript.includes(p.name.toLowerCase()));
        if (match) setCaptureProject(match.id);
      }

      const deadlineRegex = /(today|tomorrow|friday|by\s+[a-z]+|entro\s+[a-z]+)/i;
      const match = recorder.transcript.match(deadlineRegex);
      setDetectedDeadline(match ? match[0].toLowerCase() : null);
    } else {
      setEditableTranscript("");
      setDetectedDeadline(null);
      setAiConfidence(0);
    }
  }, [recorder.transcript, projects]);

  // ─── Focus input when capture opens ───
  useEffect(() => {
    if (showCapture && captureMode === "text" && inputRef.current) {
      setTimeout(() => inputRef.current?.focus(), 150);
    }
  }, [showCapture, captureMode]);

  useEffect(() => {
    if (selectedItem && !items.find((i) => i.id === selectedItem)) {
      setSelectedItem(null);
    }
  }, [selectedItem, items]);

  // ═══════════════════════════════════════════════════
  // COMPUTED VALUES
  // ═══════════════════════════════════════════════════

  const today = new Date();
  const greeting = today.getHours() < 12 ? "Good morning" : today.getHours() < 18 ? "Good afternoon" : "Good evening";
  const dateStr = today.toLocaleDateString("en-US", { weekday: "long", month: "short", day: "numeric" });

  const pendingTasks = items.filter((i) => i.type === "task" && !i.done);
  const doneTasks = items.filter((i) => i.type === "task" && i.done);
  const ideas = items.filter((i) => i.type === "idea");
  const inboxItems = items.filter((i) => !i.project_id && !i.done);

  const getProject = (id: string) => projects.find((p) => p.id === id);
  const getBroker = (id: string) => brokers.find((b) => b.id === id);

  // Portfolio calculations using real-time prices when available
  const getHoldingValue = (h: Holding) => {
    const priceData = prices.get(h.ticker);
    const currentPrice = priceData?.price || h.avg_price; // Fallback to avg
    return h.shares * currentPrice;
  };

  const getHoldingValueEUR = (h: Holding) => toEUR(getHoldingValue(h), h.currency, eurUsdRate);

  const totalInvested = holdings.reduce((s, h) => s + toEUR(h.shares * h.avg_price, h.currency, eurUsdRate), 0);
  const totalCurrent = holdings.reduce((s, h) => s + getHoldingValueEUR(h), 0);
  const totalPnL = totalCurrent - totalInvested;
  const totalPnLPct = totalInvested > 0 ? (totalPnL / totalInvested) * 100 : 0;
  const totalLiquidity = bankAccounts.reduce((s, a) => s + a.balance, 0);
  const netWorth = totalCurrent + totalLiquidity;

  // New Asset Allocation logic
  const getAssetValue = (category: string) => {
    switch (category) {
      case "Stocks/Crypto":
        return holdings.filter(h => h.type === "Stock" || h.type === "Crypto").reduce((s, h) => s + getHoldingValueEUR(h), 0);
      case "ETFs":
        return holdings.filter(h => h.type === "ETF").reduce((s, h) => s + getHoldingValueEUR(h), 0);
      case "Liquid":
        return totalLiquidity;
      case "Saves":
        // Mocking 'Saves' as 15% of total liquidity + small fixed amount for demo purposes
        return (totalLiquidity * 0.15) + 2500;
      default:
        return 0;
    }
  };

  const totalAssets = totalCurrent + totalLiquidity + getAssetValue("Saves");

  const holdingsByType = ["Stocks/Crypto", "ETFs", "Liquid", "Saves"]
    .map((type) => {
      const val = getAssetValue(type);
      return { name: type, value: Math.round(val), pct: totalAssets > 0 ? ((val / totalAssets) * 100).toFixed(1) : "0" };
    })
    .filter((h) => h.value > 0);

  // Mock Monthly Data for the Chart (Simulating 12-month historical data based on total net worth)
  const monthlyChartData = useMemo(() => {
    // We only recalculate the random mock data when the user explicitly clicks the refresh button (pricesUpdated timestamp changes)
    const baseValue = netWorth || 10000;

    // Calculate raw values first
    const rawMonthlyValues = Array.from({ length: 12 }).map((_, i) => {
      const monthOffset = 11 - i;
      const date = new Date();
      date.setMonth(date.getMonth() - monthOffset);

      // Introduce some random volatility escalating backwards
      const volatility = (Math.random() - 0.4) * 0.05 * monthOffset;
      // Base trend (assumes growth over time, so past is lower)
      const simulatedValue = baseValue * (1 - (monthOffset * 0.015)) * (1 + volatility);
      return { dateObj: date, val: simulatedValue > 0 ? simulatedValue : 10000 };
    });

    // Now apply green/red colors based on MoM change
    return rawMonthlyValues.map((item, i) => {
      let color = "var(--accent)"; // Default or un-comparable (first item)
      if (i > 0) {
        const prevVal = rawMonthlyValues[i - 1].val;
        color = item.val >= prevVal ? "var(--gain)" : "var(--loss)";
      }
      return {
        date: item.dateObj.toLocaleDateString("en-US", { month: "short" }),
        value: item.val,
        color: color
      };
    });
  }, [pricesUpdated]); // Only update when the refresh button is clicked

  const brokerBreakdown = brokers.map((b) => {
    const bHoldings = holdings.filter((h) => h.broker_id === b.id);
    const val = bHoldings.reduce((s, h) => s + getHoldingValueEUR(h), 0);
    return { ...b, value: val, holdings: bHoldings };
  });

  // ─── Urgent Items Logic ───
  const urgentTask = pendingTasks.find(t => t.energy === "deep") || pendingTasks[0];

  // ═══════════════════════════════════════════════════
  // ACTIONS
  // ═══════════════════════════════════════════════════

  const handleAddItem = async () => {
    if (!captureText.trim()) return;
    const now = new Date().toISOString();
    await addItem({
      id: generateId(),
      type: captureType,
      content: captureText.trim(),
      project_id: captureProject,
      energy: captureType === "task" ? captureEnergy : null,
      done: false,
      source: "text",
      audio_url: null,
      created_at: now,
      updated_at: now,
      user_id: "demo-user",
    });
    resetCapture();
  };

  const handleSaveAudio = async () => {
    let content = editableTranscript.trim();
    if (!content) return;
    if (detectedDeadline) content += ` (${detectedDeadline})`;

    const type = recorder.aiSuggestion?.type || captureType;
    const energy = recorder.aiSuggestion?.energy || captureEnergy;
    const now = new Date().toISOString();
    await addItem({
      id: generateId(),
      type,
      content,
      project_id: captureProject,
      energy: type === "task" ? energy : null,
      done: false,
      source: "audio",
      audio_url: null,
      created_at: now,
      updated_at: now,
      user_id: "demo-user",
    });
    recorder.resetRecording();
    resetCapture();
  };

  const handleSplitTasks = async () => {
    let content = editableTranscript.trim();
    if (!content) return;

    const splitRegex = /(?:\.|\,|;|\band\b|\be\b|\bfirst\b|\bthen\b|\balso\b|\binoltre\b|\bpoi\b|\be anche\b)+/i;
    const fragments = content.split(splitRegex).map(s => s.trim()).filter(s => s.split(/\s+/).length > 5);

    if (fragments.length === 0) return;

    const now = new Date().toISOString();
    for (const frag of fragments) {
      let finalFrag = frag;
      if (detectedDeadline) finalFrag += ` (${detectedDeadline})`;
      const type = recorder.aiSuggestion?.type || captureType;
      const energy = recorder.aiSuggestion?.energy || captureEnergy;

      await addItem({
        id: generateId(),
        type,
        content: finalFrag,
        project_id: captureProject,
        energy: type === "task" ? energy : null,
        done: false,
        source: "audio",
        audio_url: null,
        created_at: now,
        updated_at: now,
        user_id: "demo-user",
      });
    }

    setSplitConfirmation(`${fragments.length} tasks created`);
    setTimeout(() => {
      setSplitConfirmation(null);
      recorder.resetRecording();
      resetCapture();
    }, 1500);
  };


  const resetCapture = () => {
    setCaptureText(""); setCaptureType("task"); setCaptureProject(null);
    setCaptureEnergy(null); setCaptureMode("text"); setShowCapture(false);
    recorder.resetRecording();
  };

  const formatTime = (s: number) => `${Math.floor(s / 60).toString().padStart(2, "0")}:${(s % 60).toString().padStart(2, "0")}`;
  const pill = (active: boolean, color: string) => ({
    padding: "7px 14px", borderRadius: 20, border: "none", cursor: "pointer" as const, fontSize: 13, fontWeight: 500 as const, whiteSpace: "nowrap" as const,
    background: active ? color + "20" : "#2c2c2e", color: active ? color : "#666",
  });

  // ═══════════════════════════════════════════════════
  // ITEM ROW COMPONENT
  // ═══════════════════════════════════════════════════

  const ItemRow = ({ item }: { item: Item }) => {
    return (
      <div
        onClick={() => setSelectedItem(item.id)}
        className={`task-row ${item.done ? "done" : ""}`}
      >
        {item.type === "task" ? (
          <div
            onClick={(e) => { e.stopPropagation(); toggleItemDone(item.id); }}
            className={`task-checkbox ${item.done ? "checked" : ""}`}
            style={{ cursor: "pointer" }}
          >
            {item.done && <span style={{ color: "#fff", fontSize: 12 }}>✓</span>}
          </div>
        ) : (
          <span style={{ fontSize: 16, flexShrink: 0, marginTop: 1 }}>{TYPE_CONFIG[item.type]?.icon}</span>
        )}
        <p style={{
          flex: 1,
          fontSize: 15,
          margin: 0,
          lineHeight: 1.4,
          color: item.done ? "var(--text-muted)" : "var(--text-primary)",
          textDecoration: item.done ? "line-through" : "none",
          overflow: "hidden",
          textOverflow: "ellipsis",
          whiteSpace: "nowrap"
        }}>{item.content}</p>
        {item.energy && ENERGY_TAGS[item.energy] && (
          <span style={{ fontSize: 10, padding: "2px 8px", borderRadius: 10, background: ENERGY_TAGS[item.energy].color + "12", color: ENERGY_TAGS[item.energy].color, fontWeight: 600 }}>
            {ENERGY_TAGS[item.energy].icon} {ENERGY_TAGS[item.energy].label.toUpperCase()}
          </span>
        )}
      </div>
    );
  };

  // ═══════════════════════════════════════════════════
  // ITEM DETAIL VIEW
  // ═══════════════════════════════════════════════════

  if (selectedItem) {
    const item = items.find((i) => i.id === selectedItem);
    if (item) {
      const proj = item.project_id ? getProject(item.project_id) : null;
      return (
        <div style={{ padding: 20 }}>
          <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 20 }}>
            <button onClick={() => setSelectedItem(null)} style={{ background: "none", border: "none", color: "#007AFF", fontSize: 17, cursor: "pointer" }}>← Back</button>
            <button onClick={() => { deleteItem(item.id); setSelectedItem(null); }} style={{ background: "none", border: "none", color: "#ff453a", fontSize: 15, cursor: "pointer" }}>Delete</button>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 8, marginBottom: 12 }}>
            <span style={{ fontSize: 28 }}>{TYPE_CONFIG[item.type]?.icon}</span>
            {item.source === "audio" && <span style={{ fontSize: 12, background: "#ff453a20", color: "#ff453a", padding: "3px 10px", borderRadius: 10 }}>🎙️ Voice</span>}
          </div>
          <p style={{ fontSize: 22, fontWeight: 600, lineHeight: 1.4, marginBottom: 20 }}>{item.content}</p>
          <div style={{ display: "flex", gap: 8, flexWrap: "wrap", marginBottom: 28 }}>
            {proj && <span style={{ padding: "6px 12px", borderRadius: 20, background: proj.color + "20", color: proj.color, fontSize: 13 }}>{proj.icon} {proj.name}</span>}
            {item.energy && ENERGY_TAGS[item.energy] && <span style={{ padding: "6px 12px", borderRadius: 20, background: ENERGY_TAGS[item.energy].color + "20", color: ENERGY_TAGS[item.energy].color, fontSize: 13 }}>{ENERGY_TAGS[item.energy].icon} {ENERGY_TAGS[item.energy].label}</span>}
          </div>
          {item.type === "task" && (
            <button onClick={() => toggleItemDone(item.id)} style={{ width: "100%", padding: 16, borderRadius: 14, border: "none", cursor: "pointer", background: item.done ? "#2c2c2e" : "#007AFF", color: "#fff", fontSize: 17, fontWeight: 600 }}>
              {item.done ? "Mark Pending" : "Mark Done ✓"}
            </button>
          )}
        </div>
      );
    }
  }

  // ═══════════════════════════════════════════════════
  // HANDLERS
  // ═══════════════════════════════════════════════════
  const handleInspirationClick = (title: string, template: string) => {
    setCaptureType("task");
    setCaptureText(template);
    setShowCapture(true);
  };

  // ═══════════════════════════════════════════════════
  // MAIN RENDER
  // ═══════════════════════════════════════════════════

  return (
    <>
      <div style={{ paddingBottom: "calc(100px + var(--safe-bottom))", minHeight: "100vh" }}>

        {/* ══════════ HOME ══════════ */}
        {currentView === "home" && (
          <div style={{ padding: "calc(40px + var(--safe-top)) 20px 140px" }}>
            <p style={{ color: "var(--text-muted)", fontSize: 13, marginBottom: 4, fontWeight: 500, letterSpacing: "1px", textTransform: "uppercase" }}>{dateStr}</p>
            <h1 style={{ fontSize: 32, fontWeight: 700, marginBottom: 24, letterSpacing: "-0.03em" }}>{greeting}</h1>

            {/* Liquid Glass Hero Card */}
            <div style={{
              background: "linear-gradient(135deg, rgba(255,255,255,0.08), rgba(255,255,255,0.02))",
              backdropFilter: "blur(40px)",
              WebkitBackdropFilter: "blur(40px)",
              border: "1px solid rgba(255,255,255,0.12)",
              boxShadow: "0 8px 32px rgba(0,0,0,0.4), inset 0 1px 0 rgba(255,255,255,0.15)",
              borderRadius: 28,
              padding: 24,
              marginBottom: 32,
              position: "relative",
              overflow: "hidden"
            }}>
              {/* Highlight Overlay */}
              <div style={{ position: "absolute", top: -50, right: -50, width: 100, height: 100, background: "var(--accent)", filter: "blur(50px)", opacity: 0.15, borderRadius: "50%" }} />

              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                <div>
                  <h2 style={{ fontSize: 32, fontWeight: 800, margin: 0, letterSpacing: "-0.02em", color: "var(--text-primary)" }}>{pendingTasks.length}</h2>
                  <span style={{ fontSize: 14, color: "var(--text-secondary)", fontWeight: 500 }}>tasks left</span>
                </div>
                <div style={{ width: 80, height: 4, background: "rgba(255,255,255,0.1)", borderRadius: 2, overflow: "hidden" }}>
                  <div style={{ width: "60%", height: "100%", background: "var(--accent)", borderRadius: 2 }} />
                </div>
              </div>

              <div style={{ borderBottom: "1px solid rgba(255,255,255,0.06)", margin: "16px 0" }} />

              <div style={{ display: "flex", alignItems: "center" }}>
                <input
                  type="text"
                  placeholder="What's next?"
                  value={captureText}
                  onChange={(e) => setCaptureText(e.target.value)}
                  onKeyDown={(e) => { if (e.key === "Enter") handleAddItem(); }}
                  style={{
                    flex: 1, background: "transparent", border: "none", color: "var(--text-primary)",
                    fontSize: 16, outline: "none", padding: "8px 0"
                  }}
                />
                <button
                  onClick={handleAddItem}
                  disabled={!captureText.trim()}
                  style={{
                    background: captureText.trim() ? "var(--accent)" : "rgba(255,255,255,0.1)",
                    color: captureText.trim() ? "#fff" : "rgba(255,255,255,0.3)",
                    border: "none", padding: "6px 14px", borderRadius: 16, fontSize: 13, fontWeight: 700,
                    cursor: captureText.trim() ? "pointer" : "default", transition: "all 0.2s"
                  }}
                >
                  ADD
                </button>
              </div>
            </div>

            {/* Priority Stream */}
            <div style={{ marginBottom: 32 }}>
              <p style={{ fontSize: 11, fontWeight: 700, color: "var(--text-muted)", textTransform: "uppercase", letterSpacing: "1px", marginBottom: 12, paddingLeft: 4 }}>PRIORITY STREAM</p>
              <div className="card-list">
                {pendingTasks.length === 0 ? (
                  <p style={{ color: "var(--text-muted)", textAlign: "center", padding: "40px 20", fontSize: 15 }}>🎉 All clear</p>
                ) : (
                  pendingTasks.slice(0, 8).map((task) => <ItemRow key={task.id} item={task} />)
                )}
              </div>
            </div>

            {/* Inspiration Boards (Templates) */}
            <div style={{ marginBottom: 40 }}>
              <div style={{ padding: "0 4px", display: "flex", justifyContent: "space-between", alignItems: "baseline", marginBottom: 16 }}>
                <h2 style={{ fontFamily: "Inter, system-ui, sans-serif", fontSize: 11, color: "var(--text-muted)", textTransform: "uppercase", letterSpacing: "0.08em", fontWeight: 700 }}>Inspiration Boards</h2>
                <span style={{ fontSize: 11, color: "var(--accent)", fontWeight: 700 }}>EXPLORE</span>
              </div>

              <div className="horizontal-scroll-container">
                {/* 1. Visual Note Card */}
                <div className="card visual-note-card press-feedback" onClick={() => handleInspirationClick("Books", "Read: ")} style={{ cursor: "pointer" }}>
                  <div className="visual-note-badge" style={{ position: "absolute", top: 20, left: 24 }}>Personal</div>
                  <img src="https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?auto=format&fit=crop&q=80&w=400&h=300" className="visual-note-img" alt="Books" />
                  <div style={{ padding: "4px 4px 0" }}>
                    <h3 style={{ fontSize: 15, fontWeight: 700, margin: "0 0 6px 0", lineHeight: 1.3 }}>Books to Read for Growth</h3>
                    <p style={{ fontSize: 12, color: "var(--text-muted)", margin: 0, display: "-webkit-box", WebkitLineClamp: 2, WebkitBoxOrient: "vertical", overflow: "hidden" }}>Achieving personal development is a continuous journey of learning.</p>
                  </div>
                </div>

                {/* 2. Frosted Folder */}
                <div className="frosted-folder-card press-feedback" onClick={() => handleInspirationClick("Lectures", "Review lecture: ")} style={{ cursor: "pointer" }}>
                  <img src="https://images.unsplash.com/photo-1518005020951-eccb494ad742?auto=format&fit=crop&q=80&w=400&h=300" alt="Backing 2" className="folder-backing-img-2" />
                  <img src="https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&q=80&w=400&h=300" alt="Backing 1" className="folder-backing-img" />
                  <div className="folder-glass-front">
                    <h3 style={{ fontSize: 20, fontWeight: 700, margin: 0, textShadow: "0 2px 10px rgba(0,0,0,0.5)" }}>My Lectures</h3>
                  </div>
                  <div className="folder-floating-icon">
                    <span style={{ fontSize: 20, color: "#fff", lineHeight: 1, marginTop: -2 }}>♡</span>
                  </div>
                </div>

                {/* 3. Action Task Card */}
                <div className="card action-task-card press-feedback" onClick={() => handleInspirationClick("To-Do", "Complete: ")} style={{ cursor: "pointer" }}>
                  <div style={{ display: "flex", justifyContent: "space-between", alignItems: "flex-start" }}>
                    <div>
                      <h3 style={{ fontSize: 18, fontWeight: 700, margin: "0 0 4px 0" }}>To-Do List</h3>
                      <p style={{ fontSize: 12, color: "var(--text-secondary)", margin: 0 }}>Sat, 25 Mar 23</p>
                    </div>
                    <span style={{ color: "var(--text-muted)", fontSize: 20, marginTop: -8 }}>⋯</span>
                  </div>
                  <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                    <div className="action-check-well">
                      <div className="action-radio checked"><span style={{ color: "#fff", fontSize: 10 }}>✓</span></div>
                      <span style={{ fontSize: 13, fontWeight: 600, color: "var(--text-primary)" }}>Research</span>
                    </div>
                    <div className="action-check-well">
                      <div className="action-radio" />
                      <span style={{ fontSize: 13, fontWeight: 500, color: "var(--text-secondary)" }}>Moodboard</span>
                    </div>
                    <div className="action-check-well">
                      <div className="action-radio" />
                      <span style={{ fontSize: 13, fontWeight: 500, color: "var(--text-secondary)" }}>Text Style</span>
                    </div>
                  </div>
                </div>
              </div>
            </div>

            {/* Deep Thought / Ideas */}
            {ideas.length > 0 && (
              <div style={{ marginBottom: 40 }}>
                <p style={{ fontFamily: "Inter, system-ui, sans-serif", fontSize: 11, color: "var(--text-muted)", textTransform: "uppercase", letterSpacing: "0.08em", fontWeight: 700, marginBottom: 16, padding: "0 4px" }}>Deep Thought / Ideas</p>
                <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 12, paddingBottom: 12, paddingLeft: 4 }}>
                  {ideas.slice(0, 4).map((idea) => {
                    const proj = idea.project_id ? getProject(idea.project_id) : null;
                    return (
                      <div
                        key={idea.id}
                        onClick={() => setSelectedItem(idea.id)}
                        className="card press-feedback"
                        style={{ minWidth: 0, borderLeft: `4px solid ${proj?.color || "#a855f7"}`, position: "relative", paddingBottom: 24 }}
                      >
                        <p style={{ fontSize: 13, color: "var(--text-primary)", margin: 0, lineHeight: 1.5, display: "-webkit-box", WebkitLineClamp: 2, WebkitBoxOrient: "vertical", overflow: "hidden" }}>{idea.content}</p>
                        <span style={{ position: "absolute", bottom: 6, left: 16, fontSize: 9, fontWeight: 700, color: "var(--text-muted)", letterSpacing: "0.05em" }}>AI SUMMARIZED ✨</span>
                      </div>
                    );
                  })}
                </div>
              </div>
            )}
          </div>

        )}

        {/* ══════════ INBOX ══════════ */}
        {currentView === "inbox" && (
          <div style={{ padding: "calc(20px + var(--safe-top)) 20px 20px" }}>
            <h1 style={{ fontSize: 28, fontWeight: 700, marginBottom: 4 }}>Inbox</h1>
            <p style={{ color: "#666", fontSize: 13, marginBottom: 20 }}>{inboxItems.length} unassigned</p>
            <div className="card-list">
              {inboxItems.length === 0 ? <p style={{ color: "#444", textAlign: "center", padding: 24 }}>Inbox empty ✨</p> : inboxItems.map((i) => <ItemRow key={i.id} item={i} />)}
            </div>
          </div>
        )}

        {/* ══════════ PORTFOLIO ══════════ */}
        {currentView === "portfolio" && (
          <div style={{ padding: "calc(20px + var(--safe-top)) 20px 20px" }}>
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 16 }}>
              <div>
                <h1 style={{ fontSize: 28, fontWeight: 700, margin: 0 }}>Portfolio</h1>
                <p style={{ color: "#555", fontSize: 12, margin: 0 }}>
                  {pricesLoading ? "Updating..." : pricesUpdated ? `Updated ${pricesUpdated.toLocaleTimeString()}` : "Offline prices"}
                </p>
              </div>
              <button onClick={refreshPrices} style={{ background: "#1c1c1e", border: "none", color: "#007AFF", padding: "8px 14px", borderRadius: 10, fontSize: 13, cursor: "pointer" }}>↻ Refresh</button>
            </div>

            {/* Metric Pills (Profit & Sessions) */}
            <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 16, marginBottom: 16 }}>
              {/* Profit Pill */}
              <div className="card" style={{ padding: "16px", display: "flex", flexDirection: "column", gap: 16 }}>
                <div>
                  <h3 style={{ fontSize: 13, fontWeight: 600, color: "var(--text-primary)", margin: 0 }}>Profit</h3>
                  <span style={{ fontSize: 11, color: "var(--text-secondary)" }}>Last Month</span>
                </div>
                {/* SVG Sparkline */}
                <svg viewBox="0 0 100 40" style={{ width: "100%", height: "40px", overflow: "visible" }}>
                  <path d="M0,30 L20,15 L40,25 L60,5 L80,20 L100,0" fill="none" stroke="#007AFF" strokeWidth="2.5" />
                  <circle cx="100" cy="0" r="4" fill="#000" stroke="#007AFF" strokeWidth="2.5" />
                  <circle cx="0" cy="30" r="2" fill="#007AFF" />
                  <circle cx="20" cy="15" r="2" fill="#007AFF" />
                  <circle cx="40" cy="25" r="2" fill="#007AFF" />
                  <circle cx="60" cy="5" r="2" fill="#007AFF" />
                  <circle cx="80" cy="20" r="2" fill="#007AFF" />
                </svg>
                <div style={{ display: "flex", justifyContent: "space-between", alignItems: "flex-end" }}>
                  <span style={{ fontSize: 22, fontWeight: 700, color: "var(--text-primary)" }}>624k</span>
                  <span style={{ fontSize: 11, fontWeight: 600, color: "var(--gain)", marginBottom: 3 }}>+8.24%</span>
                </div>
              </div>

              {/* Sessions Pill */}
              <div className="card" style={{ padding: "16px", display: "flex", flexDirection: "column", gap: 16 }}>
                <div>
                  <h3 style={{ fontSize: 13, fontWeight: 600, color: "var(--text-primary)", margin: 0 }}>Sessions</h3>
                  <span style={{ fontSize: 11, color: "var(--text-secondary)" }}>This Month</span>
                </div>
                {/* Custom CSS Bar Chart */}
                <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", height: "40px" }}>
                  {[
                    { t: "45%", b: "35%" }, { t: "35%", b: "45%" }, { t: "80%", b: "35%" }, { t: "55%", b: "25%" }, { t: "35%", b: "45%" }
                  ].map((bar, i) => (
                    <div key={i} style={{ display: "flex", flexDirection: "column", justifyContent: "space-between", height: "100%", alignItems: "center", width: "12px" }}>
                      <div className="chart-pill-bar chart-pill-bar-top" style={{ height: bar.t }} />
                      <div className="chart-pill-bar chart-pill-bar-bottom" style={{ height: bar.b }} />
                    </div>
                  ))}
                </div>
                <div style={{ display: "flex", justifyContent: "space-between", alignItems: "flex-end" }}>
                  <span style={{ fontSize: 22, fontWeight: 700, color: "var(--text-primary)" }}>45.1k</span>
                  <span style={{ fontSize: 11, fontWeight: 600, color: "var(--gain)", marginBottom: 3 }}>+12.6%</span>
                </div>
              </div>
            </div>

            {/* Net Worth */}
            <div className="card" style={{ marginBottom: 16, padding: 20 }}>
              <span style={{ fontSize: 12, color: "#666" }}>Net Worth</span>
              <div style={{ fontSize: 34, fontWeight: 700, marginTop: 4 }} className="tabular-nums">€{netWorth.toLocaleString("de-DE", { minimumFractionDigits: 2 })}</div>
              <span style={{ fontSize: 13, color: totalPnL >= 0 ? "#30d158" : "#ff453a" }}>
                {totalPnL >= 0 ? "+" : ""}€{totalPnL.toLocaleString("de-DE", { minimumFractionDigits: 2 })} ({totalPnLPct.toFixed(2)}%)
              </span>
            </div>

            {/* Tabs */}
            <div style={{ display: "flex", gap: 4, marginBottom: 16, background: "#1c1c1e", borderRadius: 12, padding: 3 }}>
              {(["overview", "holdings", "brokers"] as const).map((k) => (
                <button key={k} onClick={() => setPortfolioTab(k)} style={{
                  flex: 1, padding: "10px 0", borderRadius: 10, border: "none", cursor: "pointer", fontSize: 13, fontWeight: 600,
                  background: portfolioTab === k ? "#007AFF" : "transparent", color: portfolioTab === k ? "#fff" : "#666",
                }}>{k.charAt(0).toUpperCase() + k.slice(1)}</button>
              ))}
            </div>

            {/* Overview */}
            {portfolioTab === "overview" && (
              <>
                {/* Unified Charts Scrollable Widget */}
                <UnifiedChartsWidget oneMonthChartData={monthlyChartData} holdingsByType={holdingsByType} />
                {/* Interactive Liquidity Card */}
                <div className="card" style={{ padding: "20px 16px 16px" }}>
                  <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 16 }}>
                    <p style={{ fontSize: 13, color: "var(--text-primary)", fontWeight: 700, margin: 0 }}>💧 Liquidity</p>
                    <span style={{ fontSize: 11, color: "#555", background: "rgba(255,255,255,0.05)", padding: "3px 8px", borderRadius: 20 }}>
                      {bankAccounts.length} accounts
                    </span>
                  </div>
                  <div style={{ display: "flex", flexDirection: "column", gap: 14 }}>
                    {bankAccounts.map((a) => {
                      const pct = totalLiquidity > 0 ? (a.balance / totalLiquidity) * 100 : 0;
                      return (
                        <div key={a.id}
                          style={{ padding: "10px 12px", borderRadius: 12, background: "rgba(255,255,255,0.03)", border: "1px solid rgba(255,255,255,0.06)", transition: "background 0.2s, border-color 0.2s", cursor: "pointer" }}
                          onMouseEnter={e => { (e.currentTarget as HTMLDivElement).style.background = "rgba(255,255,255,0.07)"; (e.currentTarget as HTMLDivElement).style.borderColor = "rgba(0,122,255,0.3)"; }}
                          onMouseLeave={e => { (e.currentTarget as HTMLDivElement).style.background = "rgba(255,255,255,0.03)"; (e.currentTarget as HTMLDivElement).style.borderColor = "rgba(255,255,255,0.06)"; }}
                        >
                          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 8 }}>
                            <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                              <span style={{ fontSize: 22 }}>{a.icon}</span>
                              <div>
                                <p style={{ fontSize: 13, margin: 0, fontWeight: 600, color: "var(--text-primary)" }}>{a.name}</p>
                                <p style={{ fontSize: 11, color: "#555", margin: 0, textTransform: "uppercase", letterSpacing: "0.5px" }}>{a.type}</p>
                              </div>
                            </div>
                            <div style={{ textAlign: "right" }}>
                              <p style={{ fontSize: 15, fontWeight: 700, margin: 0, color: "var(--text-primary)" }} className="tabular-nums">€{a.balance.toLocaleString("de-DE", { minimumFractionDigits: 2 })}</p>
                              <p style={{ fontSize: 11, color: "#007AFF", margin: 0, fontWeight: 600 }}>{pct.toFixed(1)}%</p>
                            </div>
                          </div>
                          <div style={{ height: 4, borderRadius: 4, background: "rgba(255,255,255,0.07)", overflow: "hidden" }}>
                            <div style={{ height: "100%", width: `${pct}%`, borderRadius: 4, background: "linear-gradient(90deg, #007AFF, #5ac8fa)", transition: "width 0.8s ease" }} />
                          </div>
                        </div>
                      );
                    })}
                  </div>
                  <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginTop: 16, padding: "12px 14px", borderRadius: 12, background: "rgba(0,122,255,0.08)", border: "1px solid rgba(0,122,255,0.2)" }}>
                    <span style={{ fontSize: 13, color: "#888", fontWeight: 600 }}>Total Cash</span>
                    <span style={{ fontSize: 18, fontWeight: 700, color: "#007AFF" }} className="tabular-nums">€{totalLiquidity.toLocaleString("de-DE", { minimumFractionDigits: 2 })}</span>
                  </div>
                </div>
              </>
            )}

            {/* Holdings */}
            {portfolioTab === "holdings" && (() => {
              const GROUPS: { label: string; types: string[]; color: string; icon: string }[] = [
                { label: "Stocks", types: ["Stock", "Crypto"], color: "#06b6d4", icon: "📈" },
                { label: "ETFs", types: ["ETF"], color: "#6366f1", icon: "🗂️" },
                { label: "Bonds", types: ["Bond"], color: "#f59e0b", icon: "🏦" },
              ];

              return (
                <div style={{ display: "flex", flexDirection: "column", gap: 16 }}>
                  {GROUPS.map(({ label, types, color, icon }) => {
                    const group = holdings.filter(h => types.includes(h.type));
                    if (group.length === 0) return null;
                    const groupTotal = group.reduce((s, h) => s + getHoldingValueEUR(h), 0);
                    return (
                      <div key={label}>
                        {/* Section header */}
                        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", padding: "8px 14px", borderRadius: 10, background: `${color}18`, border: `1px solid ${color}30`, marginBottom: 10 }}>
                          <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                            <span style={{ fontSize: 15 }}>{icon}</span>
                            <span style={{ fontSize: 13, fontWeight: 700, color }}>{label}</span>
                            <span style={{ fontSize: 11, color: "#555" }}>{group.length} positions</span>
                          </div>
                          <span style={{ fontSize: 14, fontWeight: 700, color }} className="tabular-nums">
                            €{groupTotal.toLocaleString("de-DE", { minimumFractionDigits: 0 })}
                          </span>
                        </div>
                        {/* Rows */}
                        <div className="card" style={{ padding: 0, overflow: "hidden" }}>
                          {group.map((h, idx) => {
                            const priceData = prices.get(h.ticker);
                            const currentPrice = priceData?.price || h.avg_price;
                            const valEUR = getHoldingValueEUR(h);
                            const costEUR = toEUR(h.shares * h.avg_price, h.currency, eurUsdRate);
                            const pnl = valEUR - costEUR;
                            const pnlPct = costEUR > 0 ? (pnl / costEUR) * 100 : 0;
                            return (
                              <div key={h.id} style={{ padding: "14px 16px", borderBottom: idx < group.length - 1 ? "1px solid rgba(255,255,255,0.05)" : "none", transition: "background 0.15s" }}
                                onMouseEnter={e => (e.currentTarget as HTMLDivElement).style.background = "rgba(255,255,255,0.04)"}
                                onMouseLeave={e => (e.currentTarget as HTMLDivElement).style.background = "transparent"}
                              >
                                <div style={{ display: "flex", justifyContent: "space-between" }}>
                                  <div>
                                    <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                                      <span style={{ fontSize: 16, fontWeight: 700 }}>{h.ticker.split(".")[0].split("-")[0]}</span>
                                      {priceData && <span style={{ fontSize: 10, color: "#30d158" }}>● live</span>}
                                    </div>
                                    <p style={{ fontSize: 12, color: "#555", marginTop: 3, marginBottom: 0 }}>{h.name}</p>
                                  </div>
                                  <div style={{ textAlign: "right" }}>
                                    <p style={{ fontSize: 16, fontWeight: 600, margin: 0 }} className="tabular-nums">€{valEUR.toLocaleString("de-DE", { minimumFractionDigits: 2 })}</p>
                                    <p style={{ fontSize: 12, margin: "2px 0 0", color: pnl >= 0 ? "var(--gain)" : "var(--loss)" }} className="tabular-nums">
                                      {pnl >= 0 ? "+" : ""}€{pnl.toLocaleString("de-DE", { minimumFractionDigits: 2 })} ({pnlPct.toFixed(1)}%)
                                    </p>
                                  </div>
                                </div>
                                <div style={{ display: "flex", gap: 16, marginTop: 8 }}>
                                  <span style={{ fontSize: 11, color: "#555" }}>{h.shares} shares</span>
                                  <span style={{ fontSize: 11, color: "#555" }}>Avg {h.currency === "EUR" ? "€" : "$"}{h.avg_price.toLocaleString()}</span>
                                  <span style={{ fontSize: 11, color: "#555" }}>Now {h.currency === "EUR" ? "€" : "$"}{currentPrice.toLocaleString()}</span>
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    );
                  })}
                </div>
              );
            })()}

            {/* Brokers */}
            {portfolioTab === "brokers" && brokerBreakdown.map((b) => (
              <div key={b.id} className="broker-glass-card" style={{ marginBottom: 16 }}>
                <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 20 }}>
                  <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
                    <span style={{ fontSize: 28, filter: "drop-shadow(0 2px 8px rgba(255,255,255,0.2))" }}>{b.icon}</span>
                    <span style={{ fontSize: 18, fontWeight: 700, letterSpacing: "-0.02em" }}>{b.name}</span>
                  </div>
                  <span style={{ fontSize: 20, fontWeight: 800, color: "var(--text-primary)" }} className="tabular-nums">
                    €{b.value.toLocaleString("de-DE", { minimumFractionDigits: 0 })}
                  </span>
                </div>

                <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                  {b.holdings.map((h) => (
                    <div key={h.id} style={{ display: "flex", justifyContent: "space-between", alignItems: "center", padding: "10px 12px", background: "rgba(0,0,0,0.2)", borderRadius: 12, border: "1px solid rgba(255,255,255,0.03)" }}>
                      <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                        <span style={{ fontSize: 14, fontWeight: 600, color: "var(--text-primary)" }}>{h.ticker.split(".")[0].split("-")[0]}</span>
                        <span style={{ fontSize: 10, color: "var(--text-muted)", background: "rgba(255,255,255,0.05)", padding: "2px 6px", borderRadius: 4 }}>{h.shares} units</span>
                      </div>
                      <span style={{ fontSize: 14, fontWeight: 600, color: "var(--accent)" }} className="tabular-nums">
                        €{getHoldingValueEUR(h).toLocaleString("de-DE", { minimumFractionDigits: 2 })}
                      </span>
                    </div>
                  ))}
                  {b.holdings.length === 0 && (
                    <p style={{ fontSize: 13, color: "var(--text-muted)", textAlign: "center", margin: "10px 0" }}>No active positions.</p>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}

      </div >

      {/* ═══════════════════════════════════════════════════ */}
      {/* QUICK CAPTURE MODAL                                */}
      {/* ═══════════════════════════════════════════════════ */}
      {
        showCapture && (
          <div className="modal-overlay animate-fade-in">
            <div className="modal-sheet">
              {splitConfirmation ? (
                <div style={{ padding: "60px 20px", textAlign: "center" }} className="animate-fade-in">
                  <span style={{ fontSize: 40, display: "block", marginBottom: 16 }}>✨</span>
                  <p style={{ fontSize: 24, fontWeight: 700, margin: 0, color: "var(--text-primary)" }}>{splitConfirmation}</p>
                </div>
              ) : (
                <>
                  <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 24, padding: "0 4px" }}>
                    <h2 style={{ fontSize: 22, fontWeight: 700, margin: 0, letterSpacing: "-0.02em" }}>Quick Capture</h2>
                    <button onClick={resetCapture} style={{
                      background: "rgba(255,255,255,0.1)", border: "1px solid rgba(255,255,255,0.05)", color: "#aaa",
                      width: 32, height: 32, borderRadius: 16, fontSize: 14, cursor: "pointer", backdropFilter: "blur(10px)",
                      display: "flex", alignItems: "center", justifyContent: "center", transition: "all 0.2s"
                    }}
                      onMouseEnter={e => { (e.currentTarget as HTMLButtonElement).style.background = "rgba(255,255,255,0.2)"; (e.currentTarget as HTMLButtonElement).style.color = "#fff"; }}
                      onMouseLeave={e => { (e.currentTarget as HTMLButtonElement).style.background = "rgba(255,255,255,0.1)"; (e.currentTarget as HTMLButtonElement).style.color = "#aaa"; }}
                    >✕</button>
                  </div>

                  {/* Mode Toggle */}
                  <div style={{
                    display: "flex", gap: 4, marginBottom: 24, background: "rgba(0,0,0,0.4)",
                    borderRadius: 16, padding: 4, border: "1px solid rgba(255,255,255,0.05)",
                    boxShadow: "inset 0 2px 4px rgba(0,0,0,0.5)"
                  }}>
                    {(["text", "audio"] as const).map((m) => (
                      <button key={m} onClick={() => setCaptureMode(m)} style={{
                        flex: 1, padding: "12px 0", borderRadius: 12, border: "none", cursor: "pointer", fontSize: 14, fontWeight: 600,
                        background: captureMode === m ? "rgba(255,255,255,0.15)" : "transparent",
                        color: captureMode === m ? "#fff" : "#666",
                        boxShadow: captureMode === m ? "0 4px 12px rgba(0,0,0,0.3), inset 0 1px 1px rgba(255,255,255,0.1)" : "none",
                        transition: "all 0.3s cubic-bezier(0.16, 1, 0.3, 1)"
                      }}>{m === "text" ? "⌨️ Text" : "🎙️ Voice"}</button>
                    ))}
                  </div>

                  {/* Text Mode */}
                  {captureMode === "text" && (
                    <div className="animate-fade-in">
                      <div style={{ display: "flex", gap: 8, marginBottom: 16 }}>
                        {Object.entries(TYPE_CONFIG).map(([type, cfg]) => (
                          <button key={type} onClick={() => setCaptureType(type as ItemType)} style={{
                            flex: 1, padding: "10px 0", borderRadius: 14, border: "1px solid rgba(255,255,255,0.05)", cursor: "pointer",
                            background: captureType === type ? `${cfg.color}15` : "rgba(255,255,255,0.03)",
                            color: captureType === type ? cfg.color : "#666", fontSize: 13, fontWeight: 600,
                            boxShadow: captureType === type ? `inset 0 0 0 1px ${cfg.color}50, 0 4px 12px ${cfg.color}10` : "none",
                            transition: "all 0.2s"
                          }}>{cfg.icon} {type.charAt(0).toUpperCase() + type.slice(1)}</button>
                        ))}
                      </div>
                      <div style={{
                        background: "rgba(0,0,0,0.2)", borderRadius: 16, border: "1px solid rgba(255,255,255,0.05)",
                        padding: "2px", boxShadow: "inset 0 2px 8px rgba(0,0,0,0.3)"
                      }}>
                        <textarea ref={inputRef} value={captureText} onChange={(e) => setCaptureText(e.target.value)}
                          placeholder={captureType === "task" ? "What needs to be done? (e.g., 'Call John about project X tomorrow')" : captureType === "idea" ? "Drop an idea here..." : "Jot down a note..."}
                          style={{
                            width: "100%", minHeight: 90, background: "transparent", border: "none", color: "#fff",
                            padding: "16px 18px", fontSize: 18, resize: "none", boxSizing: "border-box", fontFamily: "inherit",
                            lineHeight: 1.5, fontWeight: 400
                          }} />
                      </div>
                    </div>
                  )}

                  {/* Audio Mode */}
                  {captureMode === "audio" && (
                    <div style={{ textAlign: "center", padding: "20px 0" }} className="animate-fade-in">
                      {!recorder.isRecording && !recorder.isTranscribing && !recorder.transcript && (
                        <div className="animate-scale-in">
                          {/* Audio Language Toggle */}
                          <div style={{
                            display: "flex", justifyContent: "center", marginBottom: 20,
                            background: "rgba(255,255,255,0.05)", width: "fit-content", margin: "0 auto 20px",
                            padding: 4, borderRadius: 20, border: "1px solid rgba(255,255,255,0.1)"
                          }}>
                            <button onClick={() => setAudioLang("en")} style={{
                              padding: "6px 14px", borderRadius: 16, border: "none", fontSize: 12, fontWeight: 600, cursor: "pointer",
                              background: audioLang === "en" ? "var(--accent)" : "transparent",
                              color: audioLang === "en" ? "#fff" : "#888", transition: "all 0.2s"
                            }}>🇬🇧 EN</button>
                            <button onClick={() => setAudioLang("it")} style={{
                              padding: "6px 14px", borderRadius: 16, border: "none", fontSize: 12, fontWeight: 600, cursor: "pointer",
                              background: audioLang === "it" ? "var(--accent)" : "transparent",
                              color: audioLang === "it" ? "#fff" : "#888", transition: "all 0.2s"
                            }}>🇮🇹 IT</button>
                          </div>

                          <p style={{ color: "var(--text-muted)", fontSize: 15, marginBottom: 32, fontWeight: 500 }}>Tap the orb to start capturing</p>
                          <button onClick={recorder.startRecording} style={{
                            width: 96, height: 96, borderRadius: 48, background: "linear-gradient(135deg, #ff453a, #ff2a6d)",
                            border: "none", cursor: "pointer", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto",
                            boxShadow: "0 0 40px rgba(255,69,58,0.4), inset 0 2px 4px rgba(255,255,255,0.4)",
                            transition: "transform 0.2s"
                          }}
                            onMouseDown={e => (e.currentTarget as HTMLButtonElement).style.transform = "scale(0.95)"}
                            onMouseUp={e => (e.currentTarget as HTMLButtonElement).style.transform = "scale(1)"}
                            onMouseLeave={e => (e.currentTarget as HTMLButtonElement).style.transform = "scale(1)"}
                          ><span style={{ fontSize: 38, filter: "drop-shadow(0 2px 4px rgba(0,0,0,0.3))" }}>🎙️</span></button>
                          {recorder.error && <p style={{ color: "#ff453a", fontSize: 13, marginTop: 16, background: "rgba(255,69,58,0.1)", padding: "8px", borderRadius: 8 }}>{recorder.error}</p>}
                        </div>
                      )}
                      {recorder.isRecording && (
                        <div className="animate-fade-in">
                          <div style={{
                            display: "flex", alignItems: "center", justifyContent: "center", gap: 10, marginBottom: 24,
                            background: "rgba(255,69,58,0.1)", padding: "6px 16px", borderRadius: 20, width: "fit-content", margin: "0 auto 24px",
                            border: "1px solid rgba(255,69,58,0.2)"
                          }}>
                            <div style={{ width: 8, height: 8, borderRadius: 4, background: "#ff453a", boxShadow: "0 0 8px #ff453a" }} className="animate-pulse" />
                            <span style={{ color: "#ff453a", fontSize: 13, fontWeight: 700, letterSpacing: "0.05em", textTransform: "uppercase" }}>Recording</span>
                          </div>
                          <p style={{ fontSize: 48, fontWeight: 200, marginBottom: 32, letterSpacing: "-1px" }} className="tabular-nums">{formatTime(recorder.duration)}</p>

                          <div style={{
                            background: "rgba(0,0,0,0.2)", borderRadius: 20, padding: "20px", marginBottom: 32,
                            border: "1px solid rgba(255,255,255,0.05)", boxShadow: "inset 0 2px 10px rgba(0,0,0,0.3)"
                          }}>
                            <div style={{ display: "flex", alignItems: "center", justifyContent: "center", gap: 4, height: 50 }}>
                              {recorder.waveform.map((v, i) => <div key={i} className="wave-bar" style={{ height: `${Math.max(4, v * 46)}px`, opacity: 0.4 + v * 0.6, width: 4, borderRadius: 2, background: "var(--voice)", transition: "height 0.1s ease" }} />)}
                            </div>
                          </div>

                          <button onClick={() => recorder.stopRecording(audioLang)} style={{
                            width: 72, height: 72, borderRadius: 36, background: "rgba(255,255,255,0.05)",
                            border: "2px solid rgba(255,69,58,0.5)", cursor: "pointer", display: "flex", alignItems: "center", justifyContent: "center",
                            margin: "0 auto", backdropFilter: "blur(10px)", transition: "all 0.2s"
                          }}
                            onMouseEnter={e => { (e.currentTarget as HTMLButtonElement).style.background = "rgba(255,69,58,0.1)"; (e.currentTarget as HTMLButtonElement).style.borderColor = "#ff453a"; }}
                            onMouseLeave={e => { (e.currentTarget as HTMLButtonElement).style.background = "rgba(255,255,255,0.05)"; (e.currentTarget as HTMLButtonElement).style.borderColor = "rgba(255,69,58,0.5)"; }}
                          ><div style={{ width: 24, height: 24, borderRadius: 6, background: "#ff453a", boxShadow: "0 0 10px rgba(255,69,58,0.5)" }} /></button>
                        </div>
                      )}
                      {recorder.isTranscribing && (
                        <div className="animate-fade-in" style={{ padding: "40px 0" }}>
                          <div style={{ margin: "0 auto 20px", width: 56, height: 56, borderRadius: 28, border: "3px solid rgba(255,255,255,0.05)", borderTopColor: "var(--accent)", filter: "drop-shadow(0 0 10px rgba(0,122,255,0.3))" }} className="animate-spin" />
                          <p style={{ color: "var(--text-secondary)", fontSize: 15, fontWeight: 500 }}>AI is digesting your voice...</p>
                        </div>
                      )}
                      {recorder.transcript && (
                        <div className="animate-slide-up">
                          <div className="glass" style={{ borderRadius: 16, padding: 20, textAlign: "left", marginBottom: 20 }}>
                            <div style={{ display: "flex", alignItems: "center", gap: 8, marginBottom: 12 }}>
                              <span style={{ fontSize: 14, color: "#ff453a", background: "rgba(255,69,58,0.1)", padding: "4px 8px", borderRadius: 8 }}>🎙️ Voice</span>
                              <span style={{ fontSize: 12, color: "var(--text-muted)", fontWeight: 600, textTransform: "uppercase", letterSpacing: "0.05em" }}>Transcript</span>
                            </div>
                            <textarea
                              value={editableTranscript}
                              onChange={(e) => setEditableTranscript(e.target.value)}
                              style={{
                                width: "100%", minHeight: 90, background: "rgba(0,0,0,0.2)", border: "1px solid rgba(255,255,255,0.05)",
                                color: "#fff", padding: "16px 18px", fontSize: 17, resize: "none", boxSizing: "border-box",
                                fontFamily: "inherit", lineHeight: 1.6, fontWeight: 400, borderRadius: 12,
                                boxShadow: "inset 0 2px 8px rgba(0,0,0,0.3)"
                              }}
                            />

                            {recorder.aiSuggestion && (
                              <>
                                <div style={{ marginTop: 16, padding: "12px 14px", background: "linear-gradient(90deg, rgba(0,122,255,0.1), transparent)", borderRadius: 10, borderLeft: "3px solid var(--accent)" }}>
                                  <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                                    <p style={{ fontSize: 13, color: "var(--text-primary)", margin: 0, fontWeight: 500 }}>
                                      <span style={{ color: "var(--accent)", fontWeight: 700, marginRight: 6 }}>✨ AI Category:</span>
                                      {recorder.aiSuggestion.type}
                                      {recorder.aiSuggestion.energy && ` · ${ENERGY_TAGS[recorder.aiSuggestion.energy]?.icon} ${ENERGY_TAGS[recorder.aiSuggestion.energy]?.label}`}
                                    </p>
                                    {detectedDeadline && (
                                      <span style={{ fontSize: 11, background: "#eab30820", color: "#facc15", padding: "3px 8px", borderRadius: 10, fontWeight: 600 }}>
                                        📅 Detected: "{detectedDeadline}"
                                      </span>
                                    )}
                                  </div>
                                </div>
                                <div style={{ marginTop: 8, padding: "0 4px" }}>
                                  <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 4 }}>
                                    <span style={{ fontSize: 11, color: "var(--text-muted)", fontWeight: 600, textTransform: "uppercase" }}>AI Confidence</span>
                                    <span style={{ fontSize: 11, color: "var(--text-muted)", fontWeight: 600 }}>{aiConfidence}%</span>
                                  </div>
                                  <div style={{ height: 3, borderRadius: 2, background: "rgba(255,255,255,0.05)", overflow: "hidden" }}>
                                    <div style={{ height: "100%", width: `${aiConfidence}%`, background: "var(--accent)", transition: "width 0.8s ease" }} />
                                  </div>
                                </div>
                              </>
                            )}
                          </div>
                          <div style={{ display: "flex", gap: 8, marginBottom: 16 }}>
                            {Object.entries(TYPE_CONFIG).map(([type, cfg]) => (
                              <button key={type} onClick={() => setCaptureType(type as ItemType)} style={{
                                flex: 1, padding: "10px 0", borderRadius: 14, border: "1px solid rgba(255,255,255,0.05)", cursor: "pointer",
                                background: captureType === type ? `${cfg.color}15` : "rgba(255,255,255,0.03)",
                                color: captureType === type ? cfg.color : "#666", fontSize: 13, fontWeight: 600,
                                boxShadow: captureType === type ? `inset 0 0 0 1px ${cfg.color}50, 0 4px 12px ${cfg.color}10` : "none",
                                transition: "all 0.2s"
                              }}>{cfg.icon} {type.charAt(0).toUpperCase() + type.slice(1)}</button>
                            ))}
                          </div>
                        </div>
                      )}
                    </div>
                  )}

                  {/* Energy Tags */}
                  {captureType === "task" && (captureMode === "text" || recorder.transcript) && (
                    <div style={{ display: "flex", gap: 8, marginTop: 20 }} className="animate-fade-in">
                      {Object.entries(ENERGY_TAGS).map(([k, tag]) => (
                        <button key={k} onClick={() => setCaptureEnergy(captureEnergy === k as EnergyLevel ? null : k as EnergyLevel)} style={{
                          flex: 1, padding: "10px 0", borderRadius: 12, border: captureEnergy === k ? `1px solid ${tag.color}60` : "1px solid rgba(255,255,255,0.05)",
                          background: captureEnergy === k ? tag.color + "25" : "rgba(255,255,255,0.03)",
                          color: captureEnergy === k ? tag.color : "var(--text-muted)", fontSize: 13, fontWeight: 600, cursor: "pointer",
                          boxShadow: captureEnergy === k ? `inset 0 0 0 1px ${tag.color}30, 0 2px 8px ${tag.color}20` : "none",
                          transition: "all 0.2s"
                        }}>{tag.icon} {tag.label}</button>
                      ))}
                    </div>
                  )}

                  {/* Project Selector */}
                  {(captureMode === "text" || recorder.transcript) && (
                    <div style={{
                      display: "flex", gap: 8, marginTop: 16, paddingBottom: 4, overflowX: "auto",
                      scrollSnapType: "x mandatory", WebkitOverflowScrolling: "touch", margin: "16px -20px 0", padding: "0 20px"
                    }} className="animate-fade-in">
                      <button onClick={() => setCaptureProject(null)} style={{
                        ...pill(captureProject === null, "#007AFF"),
                        background: captureProject === null ? "rgba(0,122,255,0.15)" : "rgba(255,255,255,0.05)",
                        border: captureProject === null ? "1px solid rgba(0,122,255,0.4)" : "1px solid rgba(255,255,255,0.05)",
                        boxShadow: captureProject === null ? "0 2px 8px rgba(0,122,255,0.2)" : "none",
                        scrollSnapAlign: "start", flexShrink: 0
                      }}>📥 Inbox</button>
                      {projects.map((p) => <button key={p.id} onClick={() => setCaptureProject(p.id)} style={{
                        ...pill(captureProject === p.id, p.color),
                        background: captureProject === p.id ? `${p.color}25` : "rgba(255,255,255,0.05)",
                        border: captureProject === p.id ? `1px solid ${p.color}50` : "1px solid rgba(255,255,255,0.05)",
                        boxShadow: captureProject === p.id ? `0 2px 8px ${p.color}20` : "none",
                        scrollSnapAlign: "start", flexShrink: 0
                      }}>{p.icon} {p.name}</button>)}
                    </div>
                  )}

                  {/* Save Buttons */}
                  <div style={{ marginTop: 24 }} className="animate-slide-up">
                    {captureMode === "text" && (
                      <button onClick={handleAddItem} disabled={!captureText.trim()} style={{
                        width: "100%", padding: 18, borderRadius: 16, border: "none",
                        background: captureText.trim() ? "linear-gradient(90deg, #007AFF, #5ac8fa)" : "rgba(255,255,255,0.05)",
                        color: captureText.trim() ? "#fff" : "rgba(255,255,255,0.3)", fontSize: 17, fontWeight: 700,
                        cursor: captureText.trim() ? "pointer" : "default",
                        boxShadow: captureText.trim() ? "0 8px 16px rgba(0, 122, 255, 0.3), inset 0 2px 4px rgba(255,255,255,0.2)" : "none",
                        transition: "all 0.3s cubic-bezier(0.16, 1, 0.3, 1)", letterSpacing: "0.02em"
                      }}
                        onMouseDown={e => { if (captureText.trim()) (e.currentTarget as HTMLButtonElement).style.transform = "scale(0.98)" }}
                        onMouseUp={e => { if (captureText.trim()) (e.currentTarget as HTMLButtonElement).style.transform = "scale(1)" }}
                      >Save Item</button>
                    )}
                    {recorder.transcript && (
                      <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                        <button onClick={handleSaveAudio} style={{
                          width: "100%", padding: 18, borderRadius: 16, border: "none",
                          background: "linear-gradient(90deg, #007AFF, #5ac8fa)", color: "#fff", fontSize: 17, fontWeight: 700, cursor: "pointer",
                          boxShadow: "0 8px 16px rgba(0, 122, 255, 0.3), inset 0 2px 4px rgba(255,255,255,0.2)",
                          transition: "transform 0.2s", letterSpacing: "0.02em"
                        }}
                          onMouseDown={e => (e.currentTarget as HTMLButtonElement).style.transform = "scale(0.98)"}
                          onMouseUp={e => (e.currentTarget as HTMLButtonElement).style.transform = "scale(1)"}
                        >Save from Voice 🎙️</button>
                        <button onClick={handleSplitTasks} style={{
                          width: "100%", padding: 14, borderRadius: 14, border: "1px solid rgba(255,255,255,0.1)",
                          background: "rgba(255,255,255,0.05)", color: "var(--text-secondary)", fontSize: 15, fontWeight: 600, cursor: "pointer",
                          transition: "all 0.2s"
                        }}
                          onMouseEnter={e => { (e.currentTarget as HTMLButtonElement).style.background = "rgba(255,255,255,0.08)"; }}
                          onMouseLeave={e => { (e.currentTarget as HTMLButtonElement).style.background = "rgba(255,255,255,0.05)"; }}
                        >Split into tasks ✦</button>
                      </div>
                    )}
                  </div>
                </>
              )}
            </div>
          </div>
        )
      }

      {/* ═══════════════════════════════════════════════════ */}
      {/* BOTTOM TAB BAR                                     */}
      {/* ═══════════════════════════════════════════════════ */}
      <div className="tab-bar" style={{
        display: "flex", justifyContent: "space-around", alignItems: "center",
        bottom: "calc(24px + var(--safe-bottom))"
      }}>
        {[
          { id: "home" as ViewId, icon: "🏠", label: "Home" },
          { id: "capture" as const, icon: "+", label: "" },
          { id: "portfolio" as ViewId, icon: "📈", label: "Portfolio" },
        ].map((tab) =>
          tab.id === "capture" ? (
            <button key="capture" onClick={() => setShowCapture(true)} style={{
              width: 56, height: 56, borderRadius: 28,
              background: "linear-gradient(135deg, rgba(255,255,255,0.1), rgba(255,255,255,0.02))",
              border: "1px solid rgba(255,255,255,0.2)",
              backdropFilter: "blur(20px)", WebkitBackdropFilter: "blur(20px)",
              color: "var(--text-primary)", fontSize: 30, lineHeight: 1, paddingBottom: 4,
              cursor: "pointer", display: "flex", alignItems: "center", justifyContent: "center", marginTop: -20,
              boxShadow: "0 8px 32px rgba(0,0,0,0.4), inset 0 1px 2px rgba(255,255,255,0.3), 0 0 15px rgba(0,122,255,0.3)",
              transition: "transform 0.2s, box-shadow 0.2s",
            }}>+</button>
          ) : (
            <button key={tab.id} onClick={() => setCurrentView(tab.id as ViewId)} style={{
              background: "none", border: "none", cursor: "pointer", display: "flex", flexDirection: "column", alignItems: "center", gap: 2, padding: "4px 10px",
            }}>
              <span style={{ fontSize: 20 }}>{tab.icon}</span>
              <span style={{ fontSize: 10, color: currentView === tab.id ? "#007AFF" : "#444", fontWeight: currentView === tab.id ? 600 : 400 }}>{tab.label}</span>
            </button>
          )
        )}
      </div>
    </>
  );
}
