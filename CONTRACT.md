# The judgement contract

`judgement` is a **summonable constitutional judge**, packaged as a composite GitHub Action. It is
the consolidation of an idiom that already lives in three ejected seams across the constellation,
all sharing one contract — read a request on stdin, print a verdict:

| Seam | Where | Role |
| --- | --- | --- |
| `ATLAS_MATCH_CMD` | [`atlas.anecdote.channel/bin/match`](https://github.com/FCCN-ANTIBODY/atlas.anecdote.channel/blob/main/bin/match) | constitutional fit in the matchmaker |
| `TELL_JUDGE_CMD` | [`tell.anecdote.channel/bin/judge`](https://github.com/FCCN-ANTIBODY/tell.anecdote.channel/blob/main/bin/judge) (via `bin/govern`) | delegated acceptance, pre-seal |
| the registration gate | contemplated in [atlas `OPEN-QUESTIONS.md` #5](https://github.com/FCCN-ANTIBODY/atlas.anecdote.channel/blob/main/OPEN-QUESTIONS.md) / [tell #8](https://github.com/FCCN-ANTIBODY/tell.anecdote.channel/blob/main/OPEN-QUESTIONS.md) | the consent junction that gates registration |

This contract is a strict superset of those, so each seam can later delegate here unchanged.

## The judgement (the wire contract)

`bin/judge` reads **one JSON object** on stdin and prints **one JSON object** on stdout. `exit 0`
always — failure is expressed as a verdict, never as a non-zero exit.

```jsonc
// stdin
{
  "constitution_a": { "url": "https://…", "text": "…" },  // the asking side
  "constitution_b": { "url": "https://…", "text": "…" },  // the board being asked on
  "subject":  "the question/request to post on B's board",
  "guidance": "a mini-constitution: a parenthetical that clarifies/narrows the subject's literal reading",
  "context":  { "caller": "owner/repo", "item_id": "…", "intake": "ondemand|pr|issue" }
}
// stdout
{ "verdict": "accept | reject | needs-judgment", "reason": "…", "confidence": 0.0 }
```

- For each side, give `text` (inline) **or** `url`. When `text` is empty and a `url` is present,
  the judge fetches the live URL and judges that — *the live constitution binds, a remembered copy
  does not* (every CONSTITUTION in the constellation says so).
- `verdict`:
  - **`accept`** — the subject, as clarified by the guidance, is permitted by **both** constitutions.
  - **`reject`** — disallowed by at least one.
  - **`needs-judgment`** — the junction's **not-available** state: no agent/credentials, rate
    limit, quota spent, switched off, an unreadable constitution, a malformed request, or the
    judge's own uncertainty (confidence below `JUDGE_MIN_CONFIDENCE`). It routes to a human; it
    never auto-passes.

## The agent seam

`bin/judge` is the pluggable seam with an **honest default**, exactly like its namesakes:

- `JUDGE_AGENT_CMD` — a command reading the same stdin and printing `{verdict, reason, confidence}`.
  Plug in any agent, any provider, or a human's resolved verdicts.
- Unset → the bundled `bin/judge-agent` is used **iff** it can run. It self-probes with
  `bin/judge-agent --available` (exit 0 iff agent credentials are present). `bin/judge-agent` is a
  reference adapter over the Anthropic Messages API (`ANTHROPIC_API_KEY`, model `JUDGE_MODEL`,
  default `claude-opus-4-8`); any failure it hits becomes `needs-judgment`.
- No agent and no credentials → `needs-judgment`. The mechanics of the compare are deliberately
  **not** fixed by this contract — they are a prompt, easily swapped. What the contract pins is the
  request shape, the verdict set, and the failover.

## Two intakes

### `ondemand` — judge one request

The action's `ondemand` mode builds the stdin object from its inputs (`constitution-a`,
`constitution-b`, `subject`, `guidance` — a constitution that looks like a URL goes in as `url`,
else as `text`) and exposes `verdict` / `reason` / `confidence` as step outputs. This is the
substrate the other intakes wrap.

### `board` — drain standing items from Issues (where the slush lives)

Issues on the **using** repo are the durable state a stateless action needs — the worklist before
a verdict and the parked record after:

- **Worklist:** open issues labelled `judge:pending`. Each carries its request as a fenced
  ` ```json ` block in the body (the stdin shape above, minus `context`, which the board stamps).
- **The block:** an issue **not** labelled `judge:pending` is invisible to the worklist query, so
  the judge never re-handles what is already there. `judge:needs-human` issues stay open as the
  awaiting-a-human record and are skipped until a human relabels them `judge:pending`.
- **Crystallization:** `accept`/`reject` → a comment with the reason + a `judge:accept` /
  `judge:reject` label, then the issue is **closed**. `needs-judgment` → a `judge:needs-human`
  label, `judge:pending` removed, and the issue **left open**.
- **Fixed bucket:** at most `JUDGE_MAX_BATCH` issues per run; the deferred remainder is **logged,
  not dropped** (atlas #5's load-bearing constraint — a backlog must not masquerade as an outage).
- **Report:** a publishable `reports/judge-<stamp>.json` (mirroring tell's `reports/govern-…`) ties
  each verdict to the issue that carried it; the issue labels are its matching public ledger.

### PR consent-gate (a thin wrapper over `ondemand`)

`examples/workflows/judge-pr.yml` runs the judge on a PR and gates the merge: `accept` → a passing
check, `reject` → a failing check, `needs-judgment` → a `judge:needs-human` label that holds the
merge until a human resolves it. This is the *judge-when-it-can / human-when-it-can't* junction from
atlas #5 / tell #8, expressed as a PR hook that can stop async awaiting a human.

## What is fixed buckets, not an unbounded queue

No intake hands the judge an unbounded workload. `board` caps each run and logs the remainder; the
PR gate judges one comparison per PR; `ondemand` judges exactly what it was given. This is the
*fixed-bucket workload assurance* the constellation requires of any action that binds a parent to a
scaling judgement burden.

## Out of scope (see `OPEN-QUESTIONS.md`)

- **Authorization** — how a caller identifies itself and proves a judgement request is legitimate.
- **Who pays** for elective judgement — the requester's own credentials vs. a timeshare on a
  parent's quota.
- The **canonical constitutional-compare algorithm** — the action provides the *step* and the
  *seam*, not a fixed comparison.
