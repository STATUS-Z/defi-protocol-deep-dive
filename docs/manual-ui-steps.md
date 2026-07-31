# Manual UI steps

1. Open each query. Confirm params exist with matching names across panels.
2. On the dashboard, attach filter controls to the Crown query (Deep Dive: 8168880; Breakdown: 8168881).
3. Paint series colors from web3.career palette (`docs/color-palette.md`). Never put hex in SQL.
4. After any `updateDashboard` API save, widget IDs regenerate — re-link params in the UI.
5. Schedule query refreshes: **08:00 UTC** and **13:00–13:30 UTC**.
6. Confirm iframe embeds render on sibling originals (Radar / Pulse). If Dune strips HTML iframes, keep the markdown link.
