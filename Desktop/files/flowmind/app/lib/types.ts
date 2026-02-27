// ═══════════════════════════════════════════════════
// FlowMind Types
// ═══════════════════════════════════════════════════

// ─── Items (Tasks, Notes, Ideas) ───
export type ItemType = "task" | "note" | "idea";
export type EnergyLevel = "deep" | "quick" | "low";
export type ItemSource = "text" | "audio";

export interface Item {
  id: string;
  type: ItemType;
  content: string;
  project_id: string | null;
  energy: EnergyLevel | null;
  done: boolean;
  source: ItemSource;
  audio_url: string | null;
  created_at: string;
  updated_at: string;
  user_id: string;
  synced: boolean; // local-first flag
}

// ─── Projects ───
export interface Project {
  id: string;
  name: string;
  color: string;
  icon: string;
  created_at: string;
  user_id: string;
  synced: boolean;
}

// ─── Portfolio ───
export interface Holding {
  id: string;
  ticker: string;
  name: string;
  type: "ETF" | "Stock" | "Crypto" | "Bond";
  broker_id: string;
  shares: number;
  avg_price: number;
  currency: string;
  user_id: string;
  created_at: string;
  updated_at: string;
  synced: boolean;
}

export interface Broker {
  id: string;
  name: string;
  color: string;
  icon: string;
  user_id: string;
}

export interface BankAccount {
  id: string;
  name: string;
  type: string;
  balance: number;
  currency: string;
  icon: string;
  user_id: string;
  updated_at: string;
}

export interface PriceData {
  ticker: string;
  price: number;
  change: number;
  change_pct: number;
  currency: string;
  updated_at: string;
}

export interface PortfolioSnapshot {
  date: string;
  total_value: number;
  invested: number;
  liquidity: number;
}

// ─── Saved Links ───
export type LinkTag = "dev" | "finance" | "read" | "research" | "inspo";

export interface SavedLink {
  id: string;
  url: string;
  title: string;
  domain: string;
  tag: LinkTag;
  note: string;
  og_image: string | null;
  saved_at: string;
  user_id: string;
  synced: boolean;
}

// ─── Audio / Transcription ───
export interface TranscriptionResult {
  text: string;
  language: string;
  duration: number;
  confidence: number;
}

// ─── App State ───
export type ViewId = "home" | "inbox" | "portfolio" | "links" | "projects";

export interface AppState {
  currentView: ViewId;
  selectedItem: string | null;
  selectedProject: string | null;
  showCapture: boolean;
  showLinkSave: boolean;
}
