# DeFi Protocol Deep Dive

**Live:** [dune.com/za_chain/defi-protocol-deep-dive](https://dune.com/za_chain/defi-protocol-deep-dive) · Dashboard ID `217278`

Pick one protocol and watch how its health moves over time. The page shows which axes shifted, how far they moved, and where today’s reading sits on a 0–100 Health Index.

**Question:** How has this protocol’s health evolved, and what drove the moves?

## How to read

| Zone | What you look at |
|------|------------------|
| **Crown** | Protocol health over time (full 8-axis geometry) |
| **Scoreboard** | Now · 7d Δ · 30d Δ · band |
| **Story** | Ghost trail axes vs the pack |
| **Context** | Z-score matrix |
| **Vault** | Daily raw + composite |

**Bands:** Weak 0–24 · Soft 25–49 · Strong 50–74 · Hot 75–100

## Formula

The Crown builds eight axis scores for the selected protocol, draws the shape, measures its area, and ranks that area over the window:

```text
8-axis scores (0–1) → polygon area → PERCENT_RANK → Health Index (0–100)
```

Some Scoreboard, Story, and Vault widgets use a lighter 5-axis composite when Dune stage limits force a cheaper path. The Crown keeps the full eight-axis geometry.

## Caveats

- Maker uses `lending.supply` via `project = 'spark'` (documented proxy).
- Lido stake is priced as ETH amount × **3500** (fixed proxy, not a live ETH/USD feed).
- Scores are relative inside the Uniswap / Aave / Lido / Maker / Curve set.

Queries refresh on a **13:00 UTC** schedule.

## Repo map

| Path | Role |
|------|------|
| [`sql/`](sql/) | Live-synced DuneSQL |
| [`docs/`](docs/) | Architecture and widget notes |

## Queries

| Query | ID |
|-------|-----|
| Protocol Health Timeline | [8168880](https://dune.com/queries/8168880) |
| Scoreboard KPIs | [8168923](https://dune.com/queries/8168923) |
| Ghost Decomp Story | [8168931](https://dune.com/queries/8168931) |
| Z-Score Matrix | [8168924](https://dune.com/queries/8168924) |
| Vault Audit | [8168932](https://dune.com/queries/8168932) |

## Related

Cross-protocol view: [DeFi Protocol Radar](https://dune.com/za_chain/defi-protocol-radar-1)

## Live platform status

The live Deep Dive dashboard still runs. After shipping, this account lost Dune write access (plan / terms change), so later scoring and caveat cleanups in this repo could not be written back to the live queries or text widgets. For polygon-area geometry, see the Radar repo’s closed Timeline SQL (`7997419`) — that fix is in GitHub and not yet pasted into the live Dune editor.
