---
name: mdec-docket-harvester
description: Download every document in a Maryland Judiciary Case Search (MDEC) case docket from the user's own logged-in browser session, then rename the files into a numbered, dated NNNN_YYYYMMDD_Description.pdf catalog with a reversible manifest. Use when the user wants to pull all documents for a Maryland case they have portal access to, "download the whole docket", "get every filing", or organize a messy dump of MDEC downloads. Requires a browser-control tool that can run JavaScript in the page (for example Claude in Chrome) and PowerShell for the rename step.
---

# MDEC Docket Harvester

A field-tested method to download all documents from a Maryland Judiciary case
and rename them into a clean, numbered, dated catalog. It was developed on a
docket of roughly 950 documents; the lessons are collected in
`reference/FIELD_NOTES.md`.

**Scope.** Use only on cases the signed-in user is entitled to view, at a pace
the portal tolerates. This skill organizes documents; it does not interpret them
and is not legal advice.

> **Two safeguards. Do not skip either.**
> **(A) Get Chrome's multi-download permission first.** Trigger one or two
> downloads, have the user approve Chrome's "Download multiple files?" prompt,
> and get the user's go-ahead before the full run.
> **(B) Early checkpoint.** After the first 10–20 files, stop and confirm they
> actually landed (count on disk vs. the loop log) before running the whole job.

---

## Prerequisites

- A browser tool connected to the user's Chrome, on the case page, **signed in by
  the user** as someone with portal access. Never enter credentials yourself.
  URL pattern: `https://casesearch.courts.state.md.us/casesearch/case-detail-page?caseId=<CASEID>`
- A download folder the user controls. Chrome's default Downloads folder is fine;
  files are moved and renamed afterward.
- Run the loop with the browser tool's JavaScript action. On a large docket the
  accessibility tree is too big to read, so JavaScript is the only reliable path.

## Page structure (know this before touching anything)

- Every document is a `<button>` whose text is exactly `Document` or `Documents`
  (plural means several files in one popup). Collect those.
- Button 0 is usually the court-scheduling document; the rest are docket entries
  in chronological order. "Other Documents" at the bottom use a different layout
  but the same button type.
- The popup is `[role="dialog"]`; its download buttons match
  `[aria-label*="Download document"]`; close is a button whose text is `Close`.
  One popup can hold many files (14 were seen in one), so **click every download
  button in the popup.**
- Downloaded filename is `"{Document Title}-<CASEID>.pdf"`. The same title repeats
  for many unrelated documents (one title appeared 146 times), so Chrome appends
  `(1)`, `(2)` and so on. That is why the rename step counts occurrences instead
  of relying on position.

---

## Phase 0 — Chrome multi-download permission (safeguard A)

1. Run the Phase 1 initializer.
2. Trigger **one** document download. The first time a site fires several
   downloads, Chrome shows **"Download multiple files? [Allow] [Block]"** under
   the address bar. Ask the user to click **Allow**. If it doesn't appear, run a
   two-document test to bring it up.
3. **Confirm with the user before the full run.** Say how many documents will
   download and roughly how long it will take (about 16 minutes for ~950). Don't
   start hundreds of downloads until the permission is granted and the user says go.

## Phase 1 — Initialize (run once)

```js
window.sleepMC = function(ms){return new Promise(resolve=>{const start=performance.now();
  const ch=new MessageChannel();ch.port1.onmessage=function(){ if(performance.now()-start>=ms) resolve(); else ch.port2.postMessage(null);}; ch.port2.postMessage(null);});};
const btns = Array.from(document.querySelectorAll('button'))
  .filter(b=>{const t=b.textContent.trim();return t==='Document'||t==='Documents';});
window._dlState = { idx:0, total:btns.length, btns, audit:[], stop:false };  // audit = the rename map
'Initialized. Total: ' + btns.length;
```

**Why MessageChannel:** background tabs throttle `setTimeout` heavily;
MessageChannel runs at real wall-clock speed. Don't use `setTimeout`-based sleeps.

## Phase 2 — Download loop (10 documents per JavaScript call)

The loop records audit metadata (index, file count, titles) as it goes, so titles
never need re-scraping for the rename. Each call takes about 10–20 s; **10 is the
maximum**, because a single call has to finish inside the tool's timeout (about
45 s). Set `window._dlState.stop = true` to halt cleanly.

```js
const s=window._dlState, sl=window.sleepMC, start=s.idx, end=Math.min(start+10,s.total);
for(let i=start;i<end && !s.stop;i++){
  let sw=0; while(document.querySelector('[role="dialog"]')&&sw++<15){const fb=[...document.querySelectorAll('[role="dialog"] button')].find(b=>b.textContent.trim().toLowerCase()==='close'); if(fb)fb.click(); await sl(200);}
  s.btns[i].scrollIntoView({behavior:'instant',block:'center'}); await sl(100); s.btns[i].click();
  let modal=null; for(let t=0;t<30;t++){const m=document.querySelector('[role="dialog"]'); if(m&&m.querySelector('[aria-label*="Download document"]')){modal=m;break;} await sl(100);}
  if(!modal){const stray=document.querySelector('[role="dialog"]'); if(stray){s.audit.push({i,n:0,t:'view'}); const cb=[...stray.querySelectorAll('button')].find(b=>b.textContent.trim().toLowerCase()==='close'); if(cb){cb.click();await sl(200);}} else {s.audit.push({i,n:0,t:'nomod'});} s.idx=i+1; continue;}
  const dl=[...modal.querySelectorAll('[aria-label*="Download document"]')];
  const titles=dl.map(b=>(b.getAttribute('aria-label')||'').replace(/^Download document\s*/,'').trim());
  for(const b of dl){b.click(); await sl(100);}
  s.audit.push({i, n:dl.length, titles});
  const cb=[...modal.querySelectorAll('button')].find(b=>b.textContent.trim().toLowerCase()==='close'); if(cb)cb.click();
  for(let t=0;t<25;t++){ if(!document.querySelector('[role="dialog"]')) break; await sl(100);}
  await sl(300); // breathing room: do not remove (protects against the server throttle)
  s.idx=i+1;
}
({next:s.idx, pct:Math.round(s.idx/s.total*100)+'%', last:s.audit.slice(-3)});
```

## Phase 3 — Early checkpoint (safeguard B), after the first batch

Before going past 10–20 documents, confirm nothing was missed:

1. Sum the expected files so far from the loop's audit: `sum(n)` over processed
   entries.
2. Count the new PDFs in the download folder (PowerShell):
   `(Get-ChildItem $dl -Filter *.pdf | Where-Object LastWriteTime -gt $startTime).Count`
3. The two numbers should match. `view` and `nomod` entries legitimately produce
   no file. If the count is short, a download was dropped: re-run those indices
   before continuing. **Don't run the full docket until this checkpoint passes.**

## Phase 4 — Run to completion and recover

- Keep calling Phase 2 until `pct` is 100%.
- **Server throttle (seen around the halfway mark):** going too fast brings up a
  session-refresh spinner ("Please wait. Do not select refresh…"). It doesn't log
  you out. Wait about 15 s, re-run Phase 1, set `window._dlState.idx` to the
  resume index, and continue.
- Keep batches at 10 with the 300 ms pause. Don't speed it up.
- At the end, export the audit array to CSV (index, titles, file count). It is
  the input to the rename step and the verification step.

## Phase 5 — Rename to NNNN_YYYYMMDD_Description.pdf

Use `scripts/rename_mdec_docket.ps1`. Show the user the command and get their
go-ahead before the real (non-dry) run.

```powershell
# Preview only: writes nothing, prints the planned names
.\rename_mdec_docket.ps1 -Folder "D:\path\to\downloads" -CaseId "<CASEID>" -DryRun
# Real run: renames and writes _ORIGINAL_NAMES_manifest.csv
.\rename_mdec_docket.ps1 -Folder "D:\path\to\downloads" -CaseId "<CASEID>"
# Undo using the manifest
.\rename_mdec_docket.ps1 -Folder "D:\path\to\downloads" -Undo
```

Key rules the script follows:

- **Sort by file creation time** (download order, which is page order). Never by
  filename or modification time.
- **Occurrence-counted stems:** strip the `(1)/(2)` suffix and the `-<CASEID>`
  tail to get the stem. `NNNN` is the file's position in download order, so the
  Nth copy of a repeated title stays in the Nth slot for that title.
- **Dates:** if an optional `-DatesCsv` (columns `Seq,Date`, date as
  `YYYY-MM-DD`) is given, its date is used. `Seq` is the file's 1-based position
  in download order: expand the audit so each entry contributes `n` rows. Without
  it the file's creation date is used and the name ends in `_DLDATE`, so nobody
  mistakes it for a filing date.
- **Already-renamed files** (`NNNN_YYYYMMDD_…`) are skipped, and a real run
  refuses to start if a manifest already exists, so earlier names can't be lost.
- **Wrong folder = silent no-op.** Double-check the path ("Forclosure" vs
  "Foreclosure"). The script stops if it finds no matching PDFs.
- **Always dry-run first.** The manifest makes every rename reversible.

## Phase 6 — Verify (don't skip)

Cross-check the renamed set against an independent index, such as the audit CSV.
Confirm that the renamed count equals the expected count, that no docket slot is
empty, and flag any stem whose physical count is lower than expected (the one
place occurrence counting can still mis-slot when files are missing). For legal
documents a wrong label is worse than no label, so verify before relying on it.

---

## The 7 hard lessons (detail in reference/FIELD_NOTES.md)

1. **Going too fast gets you throttled** (around 50%). 10 per batch plus 300 ms.
2. **Don't mass-clear timers** (`clearTimeout` in a loop kills your own
   automation). Use the stop flag.
3. **One loop at a time.** Parallel loops double-download and race.
4. **Background-tab timer throttling is real.** MessageChannel avoids it.
5. **Close-then-click race.** Wait for `[role="dialog"]` to disappear before the
   next click.
6. **The JavaScript call has a time limit** (about 45 s). 10 documents per call.
7. **Some documents are view-only** (no download button). Log them and move on;
   they are not errors.
