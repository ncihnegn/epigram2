# she — the Strathclyde Haskell Enhancement (vendored)

`she` is Conor McBride's Haskell preprocessor. The Epigram 2 sources are written
in it: the `{-# OPTIONS_GHC -F -pgmF she #-}` pragma at the top of every module
makes GHC run `she` on the (already unlit) source before typechecking.

The features the Epigram 2 sources actually use are:

- **idiom brackets** — `(| f x y |)` means `pure f <*> x <*> y`, with `~ e` for
  `pure e`, `% e %` for `e <*`, and `|` between alternatives for `<|>`;
- **aspects** — a module can push a block of code into another module with
  `import -> Target where ⋯`, and pull such blocks in with `import <- Target`.
  Blocks pushed out are stored in the module's `.hers` sidecar file, which is
  what a later module reads when it pulls an aspect in;
- De Bruijn indices, pattern synonyms, `%format` and the other knobs.

Without `she` the tree cannot be typechecked at all, so the suite vendors it.

## Provenance

- Upstream: `she-0.6`, published 2011-08-02 by Conor McBride on Hackage
  (<https://hackage.haskell.org/package/she-0.6>), public domain
  (see `LICENCE`).
- `src/` is the unmodified 0.6 source. The revival changes needed to build it
  with GHC 9.10 and to run it under a modern GHC live in the same files and are
  listed in the commit that follows the vendoring commit ("she: build with
  modern GHC and following GHC's preprocessor calling convention").

## Using it

The `she` executable is built by the package (`cabal build she`) and the `Pig`
executable declares it in `build-tool-depends`, so cabal puts it on `PATH` while
compiling Pig and the pragmas resolve. Building by hand with the `src/Makefile`
needs `she` on `PATH` (`cabal build she && export PATH=$PWD/dist-newstyle/…/she:$PATH`
or a symlink in `~/bin`).
