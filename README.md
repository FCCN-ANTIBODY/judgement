# judgement

A GitHub Action for a **summonable intelligent judgement step**: bring two constitutions together
with a **subject** (a question one party wants to post on the other's message board) and a
**guidance** (a mini-constitution — a parenthetical that clarifies or substantially narrows what
the subject literally says, e.g. a goofy question carrying *"joke answers only"*), and render a
verdict — `accept`, `reject`, or `needs-judgment`.

The judge is a **junction, not a hard gate**. Given agent credentials it spawns in and decides;
when it is unavailable — no credentials, rate-limited, out of budget, switched off, or simply
unsure — it returns `needs-judgment`, the safe failover to **human intervention, which is always
technically possible**.

It is the consolidation of an idiom already present in three ejected seams across the constellation
(`ATLAS_MATCH_CMD`, `TELL_JUDGE_CMD`, and the contemplated registration gate). See
[`CONTRACT.md`](CONTRACT.md) for the wire contract, [`CONSTITUTION.md`](CONSTITUTION.md) for the
binding law, and [`OPEN-QUESTIONS.md`](OPEN-QUESTIONS.md) for what is deferred.

## Use it — judge one comparison

```yaml
- uses: FCCN-ANTIBODY/judgement@main
  id: judge
  with:
    mode: ondemand
    constitution-a: https://atlas.anecdote.channel/CONSTITUTION.md   # URL (fetched live) or inline text
    constitution-b: https://tell.anecdote.channel/CONSTITUTION.md
    subject: "Can a pile behind this Tell answer a Colorado bike-lane poll?"
    guidance: "coarse, consented answers only — no private data"
    agent-key: ${{ secrets.ANTHROPIC_API_KEY }}   # blank => needs-judgment (a human decides)
- run: echo "${{ steps.judge.outputs.verdict }} — ${{ steps.judge.outputs.reason }}"
```

Outputs: `verdict` (`accept|reject|needs-judgment`), `reason`, `confidence`.

## Use it — drain standing items (Issues as the ledger)

Open an issue labelled `judge:pending` whose body carries the request as a fenced ` ```json ` block
(`constitution_a`, `constitution_b`, `subject`, `guidance`), then run the batch workflow. The judge
takes a fixed bucket per run, crystallizes each verdict back onto its issue (accept/reject → comment
+ label + close; needs-judgment → `judge:needs-human` + left open), and publishes a
`reports/judge-*.json`. Copy [`examples/workflows/judge-batch.yml`](examples/workflows/judge-batch.yml)
and [`examples/workflows/judge-pr.yml`](examples/workflows/judge-pr.yml) into your own repo's
`.github/workflows/` — they are editable templates (the PR consent-gate and the batch drainer).

## Run the core directly

```sh
printf '%s' '{
  "constitution_a": {"text": "A allows all questions."},
  "constitution_b": {"text": "B allows joke answers."},
  "subject": "What is your favorite color?",
  "guidance": "joke answers only"
}' | bin/judge          # => {"verdict":"needs-judgment",...}  (honest default, no agent wired)

ANTHROPIC_API_KEY=… bin/judge   # summons the bundled agent when credentials are present
```

`bin/judge` is the code; the constitutions, subject, guidance, and credentials are the caller's
data — never baked in. Dependencies are near zero: `bash`, `jq`, `curl`, `git`, and `gh` (board
mode only).
