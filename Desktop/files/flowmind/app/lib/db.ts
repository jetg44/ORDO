import Dexie, { type Table } from "dexie";
import type { Item, Project, Holding, Broker, BankAccount, SavedLink, PortfolioSnapshot } from "./types";

// ═══════════════════════════════════════════════════
// FlowMind Local Database (IndexedDB via Dexie)
// ═══════════════════════════════════════════════════
// Local-first: all data is stored locally and synced
// to Supabase when online. Offline changes are queued.

export class FlowMindDB extends Dexie {
  items!: Table<Item>;
  projects!: Table<Project>;
  holdings!: Table<Holding>;
  brokers!: Table<Broker>;
  bankAccounts!: Table<BankAccount>;
  savedLinks!: Table<SavedLink>;
  portfolioHistory!: Table<PortfolioSnapshot>;
  syncQueue!: Table<{ id?: number; table: string; record_id: string; action: "upsert" | "delete"; timestamp: number }>;

  constructor() {
    super("FlowMindDB");

    this.version(1).stores({
      items: "id, type, project_id, done, source, created_at, synced",
      projects: "id, user_id, synced",
      holdings: "id, ticker, broker_id, type, synced",
      brokers: "id, user_id",
      bankAccounts: "id, user_id",
      savedLinks: "id, tag, domain, saved_at, synced",
      portfolioHistory: "date",
      syncQueue: "++id, table, record_id, timestamp",
    });
  }
}

export const db = new FlowMindDB();

// ─── Sync Queue Helpers ───
// When offline, changes go to syncQueue. When back online, we flush them to Supabase.

export async function queueSync(table: string, recordId: string, action: "upsert" | "delete" = "upsert") {
  await db.syncQueue.add({ table, record_id: recordId, action, timestamp: Date.now() });
}

export async function flushSyncQueue(supabase: any) {
  const pending = await db.syncQueue.orderBy("timestamp").toArray();
  if (pending.length === 0) return;

  for (const entry of pending) {
    try {
      if (entry.action === "upsert") {
        const record = await (db as any)[entry.table].get(entry.record_id);
        if (record) {
          const { synced, ...data } = record;
          await supabase.from(entry.table).upsert(data);
          await (db as any)[entry.table].update(entry.record_id, { synced: true });
        }
      } else if (entry.action === "delete") {
        await supabase.from(entry.table).delete().eq("id", entry.record_id);
      }
      await db.syncQueue.delete(entry.id!);
    } catch (err) {
      console.error(`Sync failed for ${entry.table}/${entry.record_id}:`, err);
      // Leave in queue for retry
    }
  }
}

// ─── Item CRUD ───

export async function addItem(item: Omit<Item, "synced">) {
  await db.items.add({ ...item, synced: false });
  await queueSync("items", item.id);
}

export async function updateItem(id: string, changes: Partial<Item>) {
  await db.items.update(id, { ...changes, synced: false, updated_at: new Date().toISOString() });
  await queueSync("items", id);
}

export async function deleteItem(id: string) {
  await db.items.delete(id);
  await queueSync("items", id, "delete");
}

export async function toggleItemDone(id: string) {
  const item = await db.items.get(id);
  if (item) {
    await updateItem(id, { done: !item.done });
  }
}

// ─── Project CRUD ───

export async function addProject(project: Omit<Project, "synced">) {
  await db.projects.add({ ...project, synced: false });
  await queueSync("projects", project.id);
}

// ─── Link CRUD ───

export async function addLink(link: Omit<SavedLink, "synced">) {
  await db.savedLinks.add({ ...link, synced: false });
  await queueSync("savedLinks", link.id);
}

export async function deleteLink(id: string) {
  await db.savedLinks.delete(id);
  await queueSync("savedLinks", id, "delete");
}

// ─── Portfolio CRUD ───

export async function addHolding(holding: Omit<Holding, "synced">) {
  await db.holdings.add({ ...holding, synced: false });
  await queueSync("holdings", holding.id);
}

export async function updateHolding(id: string, changes: Partial<Holding>) {
  await db.holdings.update(id, { ...changes, synced: false, updated_at: new Date().toISOString() });
  await queueSync("holdings", id);
}

// ─── Initial Seed Data (for demo) ───

export async function seedDemoData(userId: string) {
  const itemCount = await db.items.count();
  if (itemCount > 0) return; // Already seeded

  const now = new Date().toISOString();

  // Projects
  const projects: Project[] = [
    { id: "p1", name: "Data Kernel", color: "#6366f1", icon: "🧹", created_at: now, user_id: userId, synced: false },
    { id: "p2", name: "Identity Dental", color: "#06b6d4", icon: "🦷", created_at: now, user_id: userId, synced: false },
    { id: "p3", name: "3D Print Lab", color: "#f59e0b", icon: "🖨️", created_at: now, user_id: userId, synced: false },
  ];
  await db.projects.bulkAdd(projects);

  // Brokers
  const brokers: Broker[] = [
    { id: "b1", name: "Trade Republic", color: "#1a1a2e", icon: "🏛️", user_id: userId },
    { id: "b2", name: "Scalable Capital", color: "#00d09c", icon: "📊", user_id: userId },
    { id: "b3", name: "Revolut", color: "#0075eb", icon: "💳", user_id: userId },
  ];
  await db.brokers.bulkAdd(brokers);

  // Holdings
  const holdings: Holding[] = [
    { id: "h1", ticker: "VWCE.DE", name: "Vanguard FTSE All-World", type: "ETF", broker_id: "b1", shares: 12.5, avg_price: 108.20, currency: "EUR", user_id: userId, created_at: now, updated_at: now, synced: false },
    { id: "h2", ticker: "AAPL", name: "Apple Inc.", type: "Stock", broker_id: "b2", shares: 5, avg_price: 178.50, currency: "USD", user_id: userId, created_at: now, updated_at: now, synced: false },
    { id: "h3", ticker: "MSFT", name: "Microsoft Corp.", type: "Stock", broker_id: "b2", shares: 3, avg_price: 380.00, currency: "USD", user_id: userId, created_at: now, updated_at: now, synced: false },
    { id: "h4", ticker: "BTC-USD", name: "Bitcoin", type: "Crypto", broker_id: "b3", shares: 0.015, avg_price: 42000, currency: "USD", user_id: userId, created_at: now, updated_at: now, synced: false },
    { id: "h5", ticker: "ETH-USD", name: "Ethereum", type: "Crypto", broker_id: "b3", shares: 0.8, avg_price: 2200, currency: "USD", user_id: userId, created_at: now, updated_at: now, synced: false },
    { id: "h6", ticker: "IWDA.AS", name: "iShares Core MSCI World", type: "ETF", broker_id: "b1", shares: 8, avg_price: 82.10, currency: "EUR", user_id: userId, created_at: now, updated_at: now, synced: false },
  ];
  await db.holdings.bulkAdd(holdings);

  // Bank Accounts
  const accounts: BankAccount[] = [
    { id: "a1", name: "Sparkasse", type: "Checking", balance: 2840.50, currency: "EUR", icon: "🏦", user_id: userId, updated_at: now },
    { id: "a2", name: "Revolut", type: "Multi-currency", balance: 1250.00, currency: "EUR", icon: "💳", user_id: userId, updated_at: now },
    { id: "a3", name: "Trade Republic Cash", type: "Cash", balance: 580.30, currency: "EUR", icon: "💰", user_id: userId, updated_at: now },
  ];
  await db.bankAccounts.bulkAdd(accounts);

  // Sample items
  const items: Item[] = [
    { id: "i1", type: "task", content: "Fix Streamlit deployment bug", project_id: "p1", energy: "deep", done: false, source: "text", audio_url: null, created_at: new Date(Date.now() - 86400000).toISOString(), updated_at: now, user_id: userId, synced: false },
    { id: "i2", type: "task", content: "Design landing page for clinic", project_id: "p2", energy: "deep", done: false, source: "text", audio_url: null, created_at: new Date(Date.now() - 172800000).toISOString(), updated_at: now, user_id: userId, synced: false },
    { id: "i3", type: "idea", content: "Add AI-powered data type detection to the cleaning pipeline", project_id: "p1", energy: null, done: false, source: "text", audio_url: null, created_at: new Date(Date.now() - 3600000).toISOString(), updated_at: now, user_id: userId, synced: false },
    { id: "i4", type: "task", content: "Export STL files for phone stand v2", project_id: "p3", energy: "quick", done: false, source: "audio", audio_url: null, created_at: new Date(Date.now() - 5400000).toISOString(), updated_at: now, user_id: userId, synced: false },
    { id: "i5", type: "note", content: "PWA service workers enable offline caching. IndexedDB for local persistence.", project_id: null, energy: null, done: false, source: "text", audio_url: null, created_at: new Date(Date.now() - 1800000).toISOString(), updated_at: now, user_id: userId, synced: false },
  ];
  await db.items.bulkAdd(items);

  // Sample links
  const links: SavedLink[] = [
    { id: "l1", url: "https://supabase.com/docs/guides/auth", title: "Supabase Auth Guide", domain: "supabase.com", tag: "dev", note: "For FlowMind auth", og_image: null, saved_at: new Date(Date.now() - 86400000).toISOString(), user_id: userId, synced: false },
    { id: "l2", url: "https://developer.mozilla.org/en-US/docs/Web/API/Service_Worker_API", title: "Service Worker API - MDN", domain: "developer.mozilla.org", tag: "dev", note: "PWA offline support", og_image: null, saved_at: new Date(Date.now() - 172800000).toISOString(), user_id: userId, synced: false },
    { id: "l3", url: "https://www.investopedia.com/terms/e/etf.asp", title: "What Is an ETF?", domain: "investopedia.com", tag: "finance", note: "", og_image: null, saved_at: new Date(Date.now() - 259200000).toISOString(), user_id: userId, synced: false },
  ];
  await db.savedLinks.bulkAdd(links);
}
