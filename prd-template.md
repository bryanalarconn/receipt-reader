# PRD: [App name]

*Product requirements document. The top page is the bet: what and why. Everything below the line is the plan. /prd fills this in with Bryan; /design and /work-spec build from it. It is a living doc: when a question comes up during the build, the answer goes here.*

## 1. Header

| Field | Value |
| --- | --- |
| Stage | Problem / Solution / Building / Live / Archived |
| Last updated | YYYY-MM-DD |
| Target window | A date range and the reason for it, e.g. "before tax season, because that is when freelancers send the most invoices". |
| Links | Design doc, spec, repo, board card |

## 2. Summary and bet

*Write this last. Three lines max: what it is, who it is for, and why it wins. The elevator pitch.*

Bet: If we build [X], then [main user] will [do Y], and [metric Z] moves to [target].

## 3. Problem

*The problem, not the solution. One line for the main user:*

"I am a [who], trying to [goal], but [obstacle], because [root cause], which makes me feel [feeling]."

*How do we know this is real? (Something seen, heard or measured.)*

## 4. Objectives

*Ranked, most important first. Each must be measurable. IDs `O1`, `O2`... Requirements point back to these.*

| ID | Objective | Target | Fail below | How it is measured | Latest |
| --- | --- | --- | --- | --- | --- |
| O1 | | | | Which event, logged where | - |
| O2 | | | | | - |

## 5. Non-goals and MVP cut line

*Non-goals: what this will not do, even if asked. This is what keeps the builders on track. A non-goal can become a goal later: move it to Requirements and log why in the decision journal. Unsure? Put it in Later instead, so the design leaves room for it.*

*MVP cut line (minimum viable product): the smallest version that still tests the bet, and that Bryan would use himself. Everything else is Should or Later.*

## 6. Constraints

*Fixed facts the plan must live with: budget, platform, accounts and services, legal (tax, privacy), payment needs, time. Name a tool only if it is already fixed (an account you must use); otherwise state the need and let /design pick the tool.*

*Quality bars: works on phones, page speed, accessibility. Builders skip what is not stated.*

---
**BELOW THE LINE**

## 7. Users

*The main user first (one short paragraph: who, context, habits, what annoys them). Then any secondary user who touches the product, e.g. the client who receives the invoice. You are not the user: write what they do, not what you would do.*

*Owner: always list Bryan (or the business owner) too, with the back-office jobs: edit or cancel, refund or void, fix bad data, export.*

## 8. Core flows

*The few paths that must be great (usually 2-4). IDs `F1`, `F2`... Each one has:*
- *Target: measurable, e.g. "new user to first invoice sent: under 90 s, under 15 taps".*
- *Diagram: screen by screen, with the target on it (a picture in the Word copy; Mermaid `flowchart` text in the repo copy).*
- *Error states: what happens when it goes wrong (no network, bad email, failed payment).*

### F1. [Flow name]

Target: ...

```mermaid
flowchart LR
  A[Screen 1] --> B[Screen 2] --> C["Done: [target]"]
```

Error states:
- ...

### Messages the app sends

*Every email or text (confirmation, invoice, reminder): what triggers it, who gets it, which flow it belongs to.*

## 9. Requirements

*State the need, not the solution. Rank-order inside each tier (1 is most important). Each one names the objective it serves (`O<n>`) and how we know it is done. IDs: `M<n>` Must, `S<n>` Should, `L<n>` Later. Each Must row has a non-empty "Done when".*

### Must

*Do not ship without it. Very high bar: each Must ties to the core bet.*

| ID | Need | Serves | Done when |
| --- | --- | --- | --- |
| M1 | | O1 | |

### Rules

*Business rules and calculations the builders must not guess: numbering, tax and rounding, currency, time zones, availability, cancellation. One line each, with an example.*

### Should

*Want before shipping, but will not delay for it. IDs `S1`, `S2`...*

| ID | Need |
| --- | --- |
| S1 | |

### Later

*Not now. Listed so the design leaves room for them. IDs `L1`, `L2`...*

| ID | Need |
| --- | --- |
| L1 | |

## 10. Risks and assumptions

*Riskiest first. For each, which kind and how we test it cheaply before or during the build.*

| Assumption | Kind (can we build it / can they use it / do they want it) | How we test it |
| --- | --- | --- |
| | | |

## 11. Competitors

*2-3 apps, with links, from a web research pass. One line each: what they do well, and what we do differently.*

## 12. Open questions

*Questions not settled yet, one shared list for the PRD and the design. Tag technical ones `[tech]`. Move each to the decision journal once answered.*

## 13. Decision journal

*One line per key call. Bryan's why is required: a few words in his own words.*

`YYYY-MM-DD | decision | options: a / b / c | Bryan's why: ...`
