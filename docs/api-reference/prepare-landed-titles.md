# `scripts/prepare-landed-titles.sh`

- **Invocation:** `bash scripts/prepare-landed-titles.sh <FILE> <GAME>` — `GAME` is upper-cased; missing file prints `The specified file does not exist!` and exits (status of last command).
- **Mutates FILE in place** (work on a copy): Windows-1252→UTF-8 via `iconv` when `file -i` says non-UTF-8; tabs→spaces; for CK3/CK3IBL deletes `cn_` cultural-name lines; deletes `cultural_names =` blocks; strips braces/empty titles (`remove-empty-titles`); rewrites culture entries to `<Name language="…" value="…"/>` (`replace-cultural-name`); merges language variants (`merge-languages`, e.g. Middle High German ← Frankish/Alemannic_Medieval; Irish/Breton/Welsh/Scottish Gaelic cross-merges); drops unknown languages (` = "` lines); de-duplicates identical name lines (perl); wraps runs in `<Names>…</Names>`.
- **Output:** the same file, now XML-shaped title records ready to merge into `locations.xml` by hand. No idempotency guarantee — do not re-run on converted output.
- **Flows:** [add-language-or-location.md](../flows/add-language-or-location.md).
