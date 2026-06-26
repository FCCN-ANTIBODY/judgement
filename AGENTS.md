# Orientation

This repository is one **judge**: a summonable judgement step meant to be copied and called from
anywhere two constitutions are compared. `README.md` and `CONTRACT.md` cover *what* this is and
*how* the wire works; `CONSTITUTION.md` is the binding law; `OPEN-QUESTIONS.md` holds what's
deferred. This file is the why-shaped map.

## The thrust

- **The judge is a junction, not a gate.** It has an *available* state and a *not-available* state.
  `needs-judgment` IS the not-available state — no agent, no credentials, rate-limited, out of
  budget, switched off, or the judge's own uncertainty — and it routes to a human, which is always
  technically possible. The whole point is *judge-when-it-can, human-when-it-can't*, unified rather
  than competing. Never let doubt resolve toward `accept`.
- **One seam, honest default.** `bin/judge` is the contract; the agent behind it is pluggable
  (`JUDGE_AGENT_CMD`) with a credential-gated bundled adapter (`bin/judge-agent`). Absent a real
  judge, the default returns `needs-judgment` — it never fakes a pass. This mirrors `atlas/bin/match`
  and `tell/bin/judge` exactly, on purpose: those seams can later delegate here unchanged.
- **Code ships with the action; data comes from the caller.** The two constitutions, the subject,
  the guidance, the credentials are the caller's — read from inputs/secrets, never baked in. This is
  the same code-vs-data split `tell/.github/actions/register` and `.../ingress` make.
- **Fixed buckets, never an unbounded queue.** A judgement backlog that grinds a parent to a halt is,
  to its users, indistinguishable from being down. So `board` mode caps each run and *logs* the
  deferred remainder — silent truncation would read as "covered everything" when it isn't.
- **The slush lives on Issues.** Issues on the using repo are the durable state a stateless action
  needs: `judge:pending` is the worklist; an issue that isn't `judge:pending` is the state block the
  judge skips; `judge:needs-human` (left open) is the crystallized awaiting-a-human record.

## The constellation (pile ↔ Tell ↔ Atlas ↔ judge)

The judge is the **reusable idiom anywhere constitutions are compared**. It already exists, ejected,
in three places — the matchmaker's `ATLAS_MATCH_CMD`, the delegated acceptor's `TELL_JUDGE_CMD`, and
the contemplated registration gate. This action is their shared home; its contract is a strict
superset so each can delegate here without changing its own behavior (tracked in `OPEN-QUESTIONS.md`).

## Working here

- **Mirror the constellation's idioms.** A pluggable `*_CMD` seam with an honest default; thin
  workflows whose cron/issues triggers are commented suggestions an adopter edits (cron is a knob,
  not a default); near-zero dependencies (`bash`, `jq`, `curl`, `git`, `gh`).
- **Live text binds.** When a constitution is given by URL, fetch and judge the URL's current text —
  not a remembered copy. Every CONSTITUTION in the constellation says this of itself; the judge
  honors it of the constitutions it weighs.
- **Don't entrench what's deferred.** The authorization model (#1) and the who-pays question (#2) are
  named open edges, not assumptions. A change should keep them open until a real caller forces them,
  not quietly pick one.
- **Read the law, then the spec.** `CONSTITUTION.md` binds what the judge does; `CONTRACT.md` pins
  the wire; `OPEN-QUESTIONS.md` holds what's deferred.
