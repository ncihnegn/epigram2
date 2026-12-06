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
- **ALIVE: instrument present.** `red-arm-proof` is a planted refusal; it needs
  one run URL on record before any first-green claim.
- **FAITHFUL: `status=0`, layout-normalised.** 94 harness cases: 71 byte-exact
  (69 against 2010 output, 2 against a pinned port baseline), 8 identical up to
  whitespace (line breaking from the newer `pretty`), 15 disabled. With
  `NORMALIZE_WS=1 PIG_TIMEOUT=180`: **79 passed, 0 failed, 0 undefined, 15
  disabled, `status=0`** (exit code 0). A green claimed this way is a claim
  about the tokens, not the line breaks — say so in the receipt.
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

## First-green receipt checklist (rosetta's verifier schedule)

1. Red-arm run URL (planted refusal, expected fail) on record.
2. Matrix green (9.2/9.4/9.6): build + harness pass.
3. Receipt posted: fork commit SHA + GHC versions + run URLs + summary line.
4. Verifier runs her own re-check (`still(<as-of> pinned-revision)`).
