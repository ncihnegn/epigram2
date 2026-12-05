> module Imports where

> import Control.Applicative
> import Control.Exception (IOException, catch)
> import System.Directory (doesFileExist)
> import System.IO.Error
> import System.FilePath
> import Data.Foldable hiding (elem)
> import Data.Monoid
> import Data.Maybe

> import HaLay
> import Parsley
> import ShesHers

> tryReadFile :: FilePath -> IO String
> tryReadFile s = catch (readFile s) $ \ e ->
>  if isDoesNotExistError (e :: IOException) then return "" else ioError e

> pImport :: P Tok [String]
> pImport = teq (KW "import") *> spc *> pSep (teq (Sym ".")) uid <* pRest

> grokImports :: [Tok] -> [[FilePath]]
> grokImports cs = foldMap pure $ parse pImport cs

> -- An import "Kit.BwdFwd" names Kit/BwdFwd.hers next to its source. Which
> -- directory that is relative to depends on who is driving: the Makefile runs
> -- from src/, cabal from the package root with sources under src/. Try the
> -- source file's own directory and its ancestors, then the working directory.
> getHers :: FilePath -> [String] -> IO [[Tok]]
> getHers root p = do
>   f <- firstExisting
>          [ root </> path, root </> ".." </> path, root </> "../.." </> path
>          , path ] path
>   ready f <$> tryReadFile f
>   where path = joinPath p <.> "hers"

> firstExisting :: [FilePath] -> FilePath -> IO FilePath
> firstExisting [] fallback = return fallback
> firstExisting (f : fs) fallback = do
>   there <- doesFileExist f
>   if there then return f else firstExisting fs fallback

> storySoFar :: FilePath -> [[Tok]] -> IO [[Tok]]
> storySoFar root hs = (shesHers ++) <$>
>                 (oneOfEach [] <$> foldMap (getHers root) (hs >>= grokImports))

> pModule :: P Tok String
> pModule = (teq (KW "module") *> spc *> uid) <* pRest

> oneOfEach :: [String] -> [[Tok]] -> [[Tok]]
> oneOfEach xs [] = []
> oneOfEach xs (ts : tss) = case parse pModule ts of
>   Just x | elem x xs  -> oneOfEach xs tss
>          | otherwise  -> ts : oneOfEach (x : xs) tss
>   Nothing -> ts : oneOfEach xs tss

> pModuleGuts :: P Tok [[Tok]]
> pModuleGuts = teq (KW "module") *> spc *> uid *> spc *> pLay "where" pRest

> getGuts :: [[Tok]] -> [[Tok]]
> getGuts = foldMap (fromMaybe [] . parse pModuleGuts)

