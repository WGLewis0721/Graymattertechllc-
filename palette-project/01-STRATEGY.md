# PALETTE — Strategy, Product, Money

> "The palette is the bridge between the artist and the magnum opus."
> Palette is the bridge between your agents and the work you came here to make.

Working name: **Palette**. Run a trademark search before spending on branding. "Palette" is a crowded word in software.

---

## 1. The thesis (your three beliefs, sharpened)

| Your belief | What it means as a product decision |
|---|---|
| **Sell shovels** | Don't build an agent. Build the layer every agent needs and nobody wants to maintain: connections, skills, credentials, billing visibility, token budgets. |
| **Rust is the way** | One static binary, no runtime to install, ~10 MB, starts in milliseconds, runs as a background service on Mac/Win/Linux. Memory-safe, so you can credibly say it handles the user's credentials. Tauri gives the desktop UI from the same codebase. |
| **Files and folders over agents** | Every agent already reads a filesystem. Palette's primary interface is a folder (`~/Palette/`) that all agents can read, not a protocol they must be configured for. MCP is a secondary doorway, not the foundation. |
| **SaaS isn't dead, it needs outlets** | SaaS vendors are your *customers*, not only your users' vendors. They pay to be a "Certified Outlet", meaning Palette ships a first-class, tested connector for their product. |

## 2. The problem in one picture

Today a power user with five agents and 24 SaaS tools has:

- 24 separate logins, 24 renewal dates, 24 notification streams
- Each agent (Claude, Codex, Gemini, Grok, DeepSeek, local open models) re-learns each tool: its own copy of the skills, its own MCP config, its own secrets
- Every session burns tokens re-reading tool schemas and re-deriving how to do things the agent did last week
- MCP exposes maybe a slice of the product (the "tools" the vendor chose to publish). The rest of the SaaS (exports, settings, bulk actions, UI-only features) is unreachable.

Palette collapses that into **one folder, one daemon, one dashboard**.

## 3. How it works (architecture)

```
~/Palette/                       <- the bridge. Plain files. Git-able. Agent-agnostic.
├── PALETTE.md                   <- 1-page index every agent reads first (<= 400 tokens)
├── outlets/                     <- one folder per SaaS
│   ├── stripe/
│   │   ├── OUTLET.md            <- 150-token summary: what it can do, how to call it
│   │   ├── skills/              <- compiled, versioned, shared by ALL agents
│   │   ├── capabilities.json    <- machine-readable full surface (API + UI actions)
│   │   └── .receipts/           <- what any agent did, when, with which budget
├── vault/                       <- credentials, encrypted, never written into prompts
├── budget/                      <- token & dollar ledgers per agent per outlet
└── adapters/                    <- thin per-agent shims (symlinks / generated files)
    ├── CLAUDE.md -> ../PALETTE.md
    ├── AGENTS.md -> ../PALETTE.md      (Codex and many others)
    ├── GEMINI.md -> ../PALETTE.md
    └── ...
```

**Daemon (`palettd`, Rust):**
- File watcher (`notify` crate): keeps adapters and indexes fresh
- Credential broker: agents ask for an *action*, the daemon performs it with the secret. The model never sees the key.
- Capability compiler: ingests OpenAPI / GraphQL / SDK docs / recorded UI sessions and compiles a compact skill once, for all agents
- Gateway: a single stdio/HTTP MCP server (`palette-mcp`) exposing ~4 meta-tools (`search_outlets`, `describe`, `call`, `budget`). Tool schemas load lazily (progressive disclosure), so 24 SaaS apps cost the same context as 1
- Local ledger (SQLite): subscriptions, renewal dates, spend, token usage

**Suggested crates:** `tokio`, `axum`, `notify`, `rusqlite`, `keyring`, `age` or `ring`, `serde`, `reqwest`, `tauri` for UI, `clap` for CLI.

**"Beyond MCP" (the 100% claim):** three layers, tried in order:
1. **API layer**: full OpenAPI/GraphQL surface, not a curated subset
2. **Session layer**: authenticated browser/desktop automation for features that have no API (recorded once, replayed as a skill)
3. **File layer**: exports, imports and watched folders (e.g. drop a CSV in `outlets/quickbooks/inbox/`)

> Be careful with "100% of the functionality" in public marketing. It's strong and provable *per outlet* ("Certified Outlets cover 100% of the documented API plus recorded UI actions"). A blanket claim invites a false-advertising complaint. Publish a coverage score per outlet instead.

## 4. The screens (what the user lives in)

1. **Palette (home)**: all outlets as paint dabs on a palette. Size = usage, ring = health.
2. **Token Budget**: tokens saved this week, per agent, with a "what you'd have spent" ghost line
3. **Subscription Ledger**: the 24 SaaS bills in one list: price, renewal, last used, "agents used this 30 days". Cancel candidates highlighted. This is the screen that pays for the product.
4. **Outlet detail**: coverage score, skills, receipts, permissions
5. **Agent Gateway**: which agents are connected, what each can touch, kill switch
6. **Permissions & Receipts**: every agent action is logged and reversible where possible

(See `storyboard.html` for mock-ups of all of these.)

## 5. Money

**Who pays**
- **Individuals / freelancers / indie founders**: subscription
- **Small teams and agencies**: per-seat with shared vault
- **SaaS vendors**: Certified Outlet program (the real shovel money)

**Suggested pricing (hypotheses to test, not truths):**

| Plan | Monthly | Yearly | Includes |
|---|---|---|---|
| Free | $0 | $0 | 3 outlets, 1 agent, community connectors |
| Solo | $15 | $149 | 15 outlets, unlimited agents, budget meter, ledger |
| Pro | $29 | $290 | unlimited outlets, session layer, receipts + rollback |
| Studio | $49/seat | $490/seat | shared vault, team policy, audit export |
| Certified Outlet (vendor) | n/a | $5k-$50k/yr | verified connector, coverage badge, listing, analytics |

**Why yearly wins:** the ledger screen shows users how much they waste. A yearly plan priced under one forgotten subscription closes itself.

**Your wedge sentence for the first 100 customers:** "Find out what your 24 subscriptions cost and what your agents actually used. Five minutes, local-only, nothing leaves your machine." Lead with the ledger and the token meter, because those pay back instantly.

**Rough unit math (illustrative):** 2,000 Solo/Pro customers at an average of $200/yr = $400k ARR. Add 15 vendors at $15k = $225k. That is a plausible year-two target for a two-person team, not a forecast.

## 6. Distribution

- **Build in public with the commercial**: the 90-second spot is the launch asset
- Open-source the file spec (`PALETTE.md`, `OUTLET.md`, `capabilities.json`) so agents and vendors adopt it. Keep the daemon, the session layer and the vault closed.
- Ship a `palette init` command that scans the machine for existing MCP configs and skills and **imports** them. First-run magic: "found 23 skills across 4 agents, deduplicated to 9".
- Partnerships: vendors who want agent distribution; agent makers who want fewer support tickets about setup
- Channels: Hacker News (Rust + local-first), r/LocalLLaMA, X, YouTube reaction to the commercial

## 7. Risks (read these)

| Risk | Mitigation |
|---|---|
| Agent makers ship their own connector hubs | Be neutral across all agents; vendors want one integration, not six |
| Session-layer automation may breach a SaaS's terms of service | Offer it per-outlet only where terms allow; prefer vendor-certified paths |
| Holding credentials makes you a high-value target | Local-only vault, OS keychain, no cloud copy, third-party audit before launch |
| "100%" claims | Per-outlet coverage score, published method |
| Using other companies' logos in the ad | Use fictional or generic marks, or get permission. The script below does this. |
| MCP/agent standards shift fast | The file spec is the stable surface; MCP is an adapter |

## 8. 90-day plan

- **Days 1-14**: `palette init` import tool + ledger screen (CLI + minimal UI). Ship to 20 friendly users.
- **Days 15-45**: daemon, vault, gateway with lazy tool loading; 10 first-party outlets
- **Days 46-60**: token budget meter with honest before/after numbers; publish methodology
- **Days 61-75**: launch commercial + landing page + waitlist
- **Days 76-90**: Certified Outlet pilot with 3 vendors; first paid yearly plans
