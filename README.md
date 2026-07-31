# DeFi Protocol Deep Dive 

Mirror of [DeFi Protocol Radar](https://dune.com/za_chain/defi-protocol-radar-1).

**Question:** How has this protocol's health evolved, and what drove changes?

**Live:** https://dune.com/za_chain/defi-protocol-deep-dive · ID **217278**

## Zones

| Zone | Role |
|------|------|
| Crown | Single-protocol composite health time series (≥40% viewport) |
| Scoreboard | Current score · 7d Δ · 30d Δ · band |
| Story | Ghost trail axis scores vs sector avg |
| Context | 5×8 z-score matrix |
| Vault | Daily raw + composite + sector |

## Query map

| Query | ID | Viz |
|-------|-----|-----|
| Protocol Health Timeline (Crown) | 8168880 | 12161723 |
| Scoreboard KPIs | 8168923 | 12161766 / 12161772 / 12161773 / 12161775 |
| Ghost Decomp Story | 8168931 | 12161778 |
| Z-Score Matrix | 8168924 | 12161767 |
| Vault Audit | 8168932 | 12161780 |

## Params

| Key | Notes |
|-----|--------|
| `selected_protocol` | Uniswap / Aave / Lido / Maker / Curve / All |
| `date_snapshot` | Shared with Radar |
| `protocols` | CSV list |
| `time_offset` | Ghost trail depth (Story) |

## Schedules

Refresh queries at **08:00 UTC** and **13:00–13:30 UTC**.

## Palette

No hex in SQL. Apply web3.career palette in Dune UI. See `docs/color-palette.md`.

## Link

↔ Radar: https://dune.com/za_chain/defi-protocol-radar-1
