> module Main where

> import System.Environment
> import System.FilePath
> import System.IO (hPutStrLn, stderr)
> import Data.Char
> import Data.Traversable
> import Data.Foldable
> import Data.List (nubBy)
> import Debug.Trace

> import HaLay
> import Imports
> import Aspect
> import DeBruijn
> import Patsy
> import TypesToKinds
> import IdiomBrackets
> import Superclass

> -- Imported .hers files carry the aspect blocks their own imports contributed,
> -- so a module that reaches other modules through an aggregator (the Epigram
> -- sources import Features.Features () for exactly this) still sees their
> -- aspects. That sharing makes the same block visible through several imports,
> -- so a block is identified by what it exports and what it says: injecting it
> -- twice would be a duplicate definition.
> dedupeHigs :: [Higgle] -> [Higgle]
> dedupeHigs = nubBy sameHig where
>   sameHig (s, tss) (s', tss') = s == s' && tokssOut tss == tokssOut tss'

> sheGoes :: FilePath -> [[Tok]] -> [[Tok]] -> ([[Tok]], [[Tok]])
> sheGoes mo inh hs0 =
>   let nl = dental hs0
>       hersi0 = getGuts inh
>       (higs0, _) = foldMap higgle hersi0
>       (higs1, hs1) = foldMap higgle hs0
>       higs = dedupeHigs (higs0 ++ higs1)
>       herso0 = higs >>= higOut
>       hs2 = piggle higs hs1
>       hs2'5 = deBruijn hs2
>       hs2'75 = map idiomBrackets hs2'5
>       ((ps0, _), _) = traverse getPatsy hersi0
>       -- Patterns the module declares itself, including the ones inside its own
>       -- aspect blocks (which higgle has just lifted out of hs1), followed by
>       -- the patterns the pulled-in aspects brought.
>       ((ps1a, herso1a), _) = traverse getPatsy hs0
>       ((ps1b, herso1b), hs3) = traverse getPatsy hs2'75
>       ps1 = ps1a ++ ps1b
>       herso1 = herso1a ++ herso1b
>       (hs3'5, herso2) = superclass nl hersi0 hs3
>       hs4 = case prepare (ps0 ++ ps1) of
>               Nothing -> hs3'5
>               Just ps -> map (processes ps) hs3'5
>       hs5 = typesToKinds (noDerSing hs4) ++
>             redent nl ((hs4 >>= dataGrok) ++ (hs4 >>= singGrok))
>   in  (inh ++
>        [[NL (mo ++ ".hers", 0)],
>         [KW "module", Spc " ", Uid mo, Spc " ", L "where"
>           (redent [NL (mo ++ ".hers", 0), Spc "  "]
>            (herso0 ++ [[NL (mo ++ ".hers", 0)]] ++ herso1
>                    ++ [[NL (mo ++ ".hers", 0)]] ++ herso2))]]
>       , hs5)

> hsAndHers :: String -> FilePath -> String -> IO (String, String)
> hsAndHers f mo s = do
>   let ihs = ready f s
>   pcs <- storySoFar (takeDirectory f) ihs
>   let (hers, hs) = sheGoes mo pcs ihs
>   return (tokssOut hs, tokssOut hers)

> -- GHC calls the preprocessor as (source, unlit-input, output, ...): read the
> -- second argument, fill in every output we are handed. (Older GHCs passed the
> -- same three names, so this is the arrangement she was written for.)
> main :: IO ()
> main = do
>   args <- getArgs
>   case args of
>     (x : y : outs) | not (null outs) -> do
>       let x' = replaceExtension x ".hers"
>       f <- readFile y
>       (f', h) <- hsAndHers x (takeBaseName x) f
>       writeFile x' h
>       mapM_ (\ o -> writeFile o f') outs
>     _ -> hPutStrLn stderr "usage: she SOURCE INPUT [OUTPUT ...]"

