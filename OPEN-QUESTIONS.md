# Open questions (Judgement)

Deliberately-deferred design problems. Set aside, not forgotten. Each notes what it **blocks** so
we don't mistake "not yet decided" for "covered." These are the questions atlas
[`OPEN-QUESTIONS.md` #5](https://github.com/FCCN-ANTIBODY/atlas.anecdote.channel/blob/main/OPEN-QUESTIONS.md)
and tell [#8](https://github.com/FCCN-ANTIBODY/tell.anecdote.channel/blob/main/OPEN-QUESTIONS.md)
flag as unsettled, carried here now that the judge action exists.

## 1. The authorization model — how a caller proves a judgement request is legitimate

The action renders a verdict for whoever invokes it, but it does not yet establish **who** may
summon it or **how a request proves it is authorized**. This is the load-bearing gap atlas #5 names:
the Atlas-side handle for "this is a legitimate judgement request" is its `needs/` board — but that
is Atlas-specific, not a Tell notion, so it does not generalize down a tier; and a Tell has no
`needs/` board at all (tell #8). A shared `FCCN-ANTIBODY/judge` therefore can't borrow either tier's
handle.

- **Blocks:** safely generalizing `register` to carry arbitrary buckets (the widening is only safe
  *when a judgement is rendered* — and only if the request to render it is itself authorized);
  letting a node timeshare a parent's judge without the parent vouching for the request.
- **Sketch (unbuilt):** a request envelope the caller signs (cf. the `tell/<scope>/<id>` signed-PR
  ownership proof), checked against a per-parent allowlist before the agent is summoned. Deferred
  until a real caller drives it, so the envelope and the checker move together.

## 2. Who pays for elective judgement — own credentials vs. a timeshare

Beyond *gating* registration, the same judge can be **summoned electively** by a node that wants its
own boundary governed — judgement as a service it opts into. Open: how the cost/authority is sourced.

- **Own credentials:** the requester brings their own `ANTHROPIC_API_KEY` (today's `agent-key`
  input already supports this — the spender pays directly).
- **Timeshare:** the parent (Tell or Atlas) lends judge cycles under its own quota, against the
  fixed-bucket constraint. This needs #1 (the parent must authorize the request it pays for) and a
  per-operator cost limit so an elective queue can't exhaust the parent's budget.
- **Blocks:** the pile-side elective governor the historical
  [data-pile #6](https://github.com/FCCN-ANTIBODY/data-pile/pull/6) wanted; any "judge as a service"
  offering a parent funds.

## 3. Wiring the existing seams to delegate here

`ATLAS_MATCH_CMD` (`atlas/bin/match`) and `TELL_JUDGE_CMD` (`tell/bin/judge` via `bin/govern`) still
carry their own honest defaults. This contract is a strict superset of theirs, so each could set its
`*_CMD` to invoke this action's `bin/judge` and stop re-implementing the idiom.

- **Blocks:** nothing functional — all three judges work independently today. The debt is the
  duplicated idiom.
- **Deferred because:** the seam replacement should be exercised against a live caller in each repo
  (a real match, a real govern run), so the adapter and the call site move together — a separate
  cross-repo pass, not part of standing up the shared action.

## 4. The canonical constitutional-compare algorithm

The action fixes the request shape, the verdict set, and the failover — but **not** how the compare
is actually performed ("the mechanics of that compare are not really at issue here"). The bundled
`bin/judge-agent` ships one prompt-based comparison; it is a reference, not a standard.

- **Blocks:** any claim that two judges will agree on the same `{A, B, subject, guidance}`;
  reproducible verdicts across operators.
- **Sketch (unbuilt):** a shared, versioned compare prompt (or a deterministic rubric) that
  operators can pin, so a verdict is attributable to a named comparison. Left open until there is a
  second independent judge to disagree with the first.
