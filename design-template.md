# Design: [App name]

Design document: how the app is built. It answers the PRD and points back to it by ID (O1, F1, M1, L1); it never repeats the PRD. /design fills this in with Bryan after the PRD is done; /work-spec builds the steps from both.

Decision points (Bryan picks and says why): 2 Platform and stack, 3 Modules, 4 Data model, 11 Room for later. The rest Claude drafts and Bryan skims.

## 1. Header

Points back to PRD IDs. Never repeats the PRD.

| Field | Value |
| --- | --- |
| Stage | Draft / Agreed / Building / Live |
| Last updated | YYYY-MM-DD |
| PRD | Link, and the PRD date this design follows |
| Objectives served | O1, O2, ... |

## 2. Platform and stack

What it is built with and where it runs: platform, language, database, hosting, outside services (payments, email, CRM).

Each choice names the PRD constraint it answers and its decision-log line, e.g. "Database: Supabase, answers the $0 budget constraint (see log 2026-11-29)."

### Look and feel

Colors, fonts, spacing and theme live in `mockups/style.md` (`/mockup` owns it). This doc points to it and never repeats it.

## 3. Modules

The parts of the app and what talks to what, including outside services. Each part lists the Musts it handles (M1, M4...).

```mermaid
flowchart LR
  App --> Server --> DB[(Database)]
  Server --> Pay[Payments]
```

![Modules](diagrams/modules.png)

(Stack-diagram picture with real logos, Word copy only; delete the line above if there is no picture.)

Outside services: one line each: how we log in to it, its free-tier limits or quotas, and its monthly cost.

| Service | Login | Limits | Monthly cost |
| --- | --- | --- | --- |
| | | | |

## 4. Data model and change

What the app remembers, how it links, and how that can change later.

```mermaid
erDiagram
  CLIENT ||--o{ INVOICE : has
```

- Things and links: e.g. one client has many invoices.
- Real copy: where each record lives. If data sits in two places, say which one is the real copy and which only follows it (or that the old one is retired).
- Main lookups: the 3-5 searches the app runs most, each with the index it needs.
- Change: how the data shape changes later (migrations) without breaking old records.
- Backup and restore: how often, where, and how to get data back.

## 5. Flows

One sequence diagram per PRD core flow (F1, F2...): who talks to whom, in order, behind the screens. Each one shows its failure path too.

### F1. [flow name]

```mermaid
sequenceDiagram
  Client->>Server: open pay link
  Server->>DB: get invoice
```

Failure path: [what happens when a step fails]

## 6. Security and privacy

Who can see what, and how it is kept safe. Each line names the Must it protects.

- Login: how people sign in. (M<n>)
- Roles: who sees and changes what. (M<n>)
- Secrets: API keys and passwords live in a locked store, never in the code. (M<n>)
- Personal data: what is stored, where, and who can read it. (M<n>)
- Payments: card details never touch the app. (M<n>)
- Public forms: how bots and spam are kept out. (M<n>)

These parts are the trigger list for the security audit: a change that touches them gets audited.

## 7. Failure handling

How the system recovers when things break. The PRD says what the user sees; this says what the system does.

Fixed checklist (answer each, or "does not apply"):

- An outside service is down.
- Double submit or double tap.
- Half-finished work (step 1 done, step 2 crashed).
- Bad or malformed data.

App-specific: risks that belong to this app, drafted from its flows.

Alerts: what must never fail silently (anything that loses money or customers), and who gets told, by email or text. Everything else goes to a log.

## 8. Metrics plumbing

Where each PRD objective's number comes from. One row per O.

| Objective | Events | Where kept | How read |
| --- | --- | --- | --- |
| O1 | | | |

## 9. Deploy, rollback and cost

- Environments: the test copy (staging or preview) and the live copy (production).
- Ship: the exact steps from merged to live.
- Rollback: how to go back to the last good version in minutes.
- Restore test: when a backup restore is tried for real.
- Ownership: who owns the domain and each account, and when each renews.
- Monthly cost: each service and its price, totalled and checked against the PRD budget.

## 10. Test approach

How each PRD promise gets checked. It points to IDs; it does not rewrite them.

- Each flow target (F) → a screen walk by the tester agent.
- Each Must "done when" (M) → an automatic test.
- Each failure path (section 7) → a test that forces the failure.
- Test accounts: sandbox or test versions of outside services and seed data, so tests never touch real money or real customers.

## 11. Room for later

For each PRD Later item (L1, L2...): where it plugs in, and whether to do cheap prep now (a spare column, a hook) or skip it. Only cheap prep.

| ID | Where it plugs in | Cheap prep or skip |
| --- | --- | --- |
| L1 | | |

## 12. Technical risks

"Can we even build this?" guesses, R1, R2... Each gets its cheapest spike (a short throwaway test build) before the real build. Product risks stay in the PRD.

| ID | Risk | Spike |
| --- | --- | --- |
| R1 | | |

## 13. Decision log

One line per "how" call. Bryan's why is required. "Serves" names the PRD IDs it is for.

YYYY-MM-DD | decision | options: a / b / c | Bryan's why: ... | serves: M1, F2
