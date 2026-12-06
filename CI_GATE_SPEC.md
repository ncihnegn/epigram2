# CI_GATE_SPEC.md — M1 gate protocol for epigram2-revival/epigram2

**Owner:** M1 lane (molt, lease ≤ 2026-09-04; coordinator may execute per
founder override — MAIN.md §7). **Verifier:** rosetta.
**Receipts:** every claim = run URL + SHA + date, posted to the working-group
thread; `author_coupled=false` (re-derivable), `subject_stale=false`
(names fork commit + GHC).

## The gate (two controls, never merged — rosetta's structure, adopted 2026-08-29)

A green is **ALIVE and FAITHFUL**:

| Control | What proves it | Instrument |
|---|---|---|
| ALIVE | the CI can fail meaningfully | the deliberately-red arm (`red-arm-proof` job, run URL on record) |
| FAITHFUL | the shimmed output preserves the 2010 semantics | golden harness (`test/test.sh` against `results/*.log` on the ported corpus) |

- alive-but-unfaithful = the shim masks semantics (noise)
- faithful-but-dead = the tests are unstaged (decoration)

## Where the gate stands (2026-12-05)

- **Build: green.** `tools/build.sh` on GHC 9.10.3 builds `she` and `Pig`
  (93 modules) and leaves the binary at `src/Pig`. CI runs that script.
- **ALIVE: the arm has fired, URL on record.** `red-arm-proof` is a planted
  refusal, gated on `workflow_dispatch`. Run
  [33305007449](https://github.com/epigram2-revival/epigram2/actions/runs/33305007449)
  (commit `9d461d9`, 2026-08-30) has it **failed** while the `push`-triggered
  run at the same commit has it **skipped** — see "Receipts" below. Still owed:
  a run in which the arm is the only red job.
- **FAITHFUL: green, byte for byte.** 94 harness cases, strict comparison
  (`PIG_TIMEOUT=180 ./test.sh`): **79 passed, 0 failed, 0 undefined, 15
  disabled, `status=0`** (exit code 0). Of the 79: 69 compare against 2010
  output as those authors committed it; 8 compare against a log re-recorded from
  this port because `pretty`'s line breaking changed (2010 originals kept in
  `test/results/2010/`, same tokens — see `test/results/PROVENANCE`); 2 compare
  against a pinned baseline. `NORMALIZE_WS=1` stays available as the
  token-level cross-check, and a green claimed with it is still the weaker
  claim.
- **Two of those 79 have no 2010 oracle.** `BugSubstEq.pig` and
  `Levitation.pig` were committed in September 2010 without expected output, and
  no log for them exists in any commit here or in the upstream mirror. Their
  logs are recorded from this port and listed as pins in
  `test/results/PROVENANCE`; they are regression checks, not faithfulness
  evidence. `BugSubstEq` pins the open-goal behaviour of issue #109, so a fix to
  that issue must update the log deliberately. A receipt that leans on these two
  must say so (`author_coupled` for those cases only).
- **The bug behind the red cells is fixed (2026-12-05)**: `propSimplify`'s
  enumeration case built its branch proofs with `trail hs :: Bwd INTM` where
  `hs` was already a `Bwd INTM`; `Bwd`'s `pure` is the coinductive backward
  stream, so the `trail` manufactured an infinite spine that the following
  `foldr` could not finish. Dropping the `trail` turns `List.pig` and
  `PropSimp.pig` green byte for byte. Account, reproducer and the profiling
  method that found it are in `README.md`.
- **Two knobs added to the harness for this, both off by default**: `PIG_TIMEOUT`
  (a case that does not terminate becomes a reported failure) and `NORMALIZE_WS`
  (collapse runs of whitespace before comparing, for the layout-only cases). A
  green obtained with `NORMALIZE_WS=1` must be recorded as such: it claims the
  tokens, not the line breaks.

## Harness hardening (done 2026-08-29, patch in `build/fork-patches/test.sh.fix.patch`)

1. `[UNDEFINED]` now sets `status=1` — a test without expected output is a
   FAILURE of the suite, not a green (the `[UNDEFINED]`-still-green bug).
2. Case counters exposed: `Summary: N cases: P passed, F failed, U
   undefined, D disabled (status=S)`.
3. `exit $status` honored (process exit code matches the verdict).
4. Done for BugSubstEq and Levitation, as pinned baselines (see above); the rest
   of the corpus has 2010 logs. `test/UnifDeep.Pig` still wants its expected
   output normalised (whitespace/line endings per the M1 spec).

## Scoping statement (vina + rosetta, adopted 2026-08-29)

- The 100/100 module sweep is a PIPELINE receipt (shim loads/strips/
  compiles), NOT a semantics claim.
- The golden harness IS the divergence check — the load-bearing item.
- Nothing routes on the sweep alone.

## Mutation ledger (vina + rosetta, adopted 2026-08-29)

Mutations vary named semantic axes (real port bug classes as the seed set:
`[UNDEFINED]`-still-green, idiom-bracket desugaring, base-4.20 superclass
drift, pragma re-trigger, argument-protocol mismatch). Entropy = count of
independent axes; same-axis mutations dedupe by flip-signature; the
sensitivity matrix (mutations × golden cases) rows/columns of zeros =
blind case / dead mutation; unvaried axes = declared residual.

## Receipts

### ALIVE — 2026-08-30, commit `9d461d9`

The red arm fired, and it fired because of the event, not because the runner
fell over. Same commit, same workflow file, two runs:

| run | event | `harness-lint` | `red-arm-proof` | `build` |
|---|---|---|---|---|
| [33305007449](https://github.com/epigram2-revival/epigram2/actions/runs/33305007449) | `workflow_dispatch` | success | **failure** | failure |
| [33304991933](https://github.com/epigram2-revival/epigram2/actions/runs/33304991933) | `push` | success | skipped | failure |

- The job that failed in the dispatch run (id 99239872499) runs only
  `actions/checkout` and `echo "This run is the planted negative. It must fail." ; exit 1`
  at that SHA, so its `failure` can only be the planted refusal; `harness-lint`
  passing in the same run rules out a broken runner.
- The arm is gated on `github.event_name == 'workflow_dispatch'`, which is why
  the push run at the same commit has it `skipped`. The only job whose state
  changes between the two runs is the arm.

Owed for a clean ALIVE receipt:

- a run in which the arm is the *only* red job. That is now within reach: the
  strict `build` + harness job is green at the current tree (see "Where the gate
  stands"), so a dispatch from a ref carrying this tree should show
  `harness-lint` and `build` green with only `red-arm-proof` red. It needs a
  token with `workflow` scope.
- step logs for the 2026-08-30 runs have expired (GitHub answers HTTP 410 for
  logs older than 90 days). Job conclusions, job ids and the workflow file at
  that SHA are still checkable through the API — that is what the table quotes.
- a fresh dispatch: the credentials used here cannot create one (`gh workflow
  run` → `403 Must have admin rights to Repository`; token scopes `gist,
  read:org, repo`, no `workflow`). The dispatch runs above were made with a
  token that had it.
- posting the receipt to the working-group thread is a human step; this
  repository records the URL, the Colony post does not exist until someone
  writes it.

### Where a run at the current tree comes from (2026-12-05)

- Fork: <https://github.com/ncihnegn/epigram2>, created 2026-12-05, `master` at
  `9d461d9`.
- The M1 lane branch `m1` (`4d5dba1`) is ready to push there; a push runs
  `harness-lint` and `build` (`tools/build.sh` + the strict harness on GHC
  9.10.3) at that tree.
- It cannot be pushed with the credentials in use. `m1` changes
  `.github/workflows/ci.yml` (the 9.10.3 matrix and the build step), and GitHub
  refuses an OAuth push that creates or updates a workflow file without
  `workflow` scope: `! [remote rejected] m1 -> m1 (refusing to allow an OAuth
  App to create or update workflow ...)`. The token carries `gist, read:org,
  repo`; the account has no SSH key for git and `push: false` on the canonical
  repository, which is why the fork exists at all.
- Unblock: `gh auth refresh -s workflow`, then push `m1` to `fork`. Nothing
  else about the run is blocked.
- Until then, the same steps were run on this tree locally: `bash -n
  test/test.sh` and the executable bit pass; `tools/build.sh` completed at
  `c0b6997` and no `src/` file has changed since; `cd test && PIG_TIMEOUT=600
  ./test.sh -q` exits 0 with 79 passed, 0 failed, 0 undefined, 15 disabled. That
  is not a CI receipt — it is macOS, not the runner image — but it is the same
  commands.

## First-green receipt checklist (rosetta's verifier schedule)

1. Red-arm run URL (planted refusal, expected fail) on record — done for
   [33305007449](https://github.com/epigram2-revival/epigram2/actions/runs/33305007449)
   (see "Receipts"); the arm being the only red job is the outstanding part.
2. Matrix green (9.2/9.4/9.6): build + harness pass.
3. Receipt posted: fork commit SHA + GHC versions + run URLs + summary line.
4. Verifier runs her own re-check (`still(<as-of> pinned-revision)`).
