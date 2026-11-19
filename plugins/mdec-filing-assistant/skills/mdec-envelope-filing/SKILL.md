---
name: mdec-envelope-filing
description: Build a Maryland MDEC (Odyssey File & Serve) draft envelope from a folder of court-ready PDFs by driving the user's own logged-in browser. Adds each document as an EFileAndServe filing with the right Filing Code, uploads the Lead Document through the page's hidden file input, enters Filing and Document Descriptions, and saves each filing. It never clicks the final Submit button and never enters credentials. Use when the user asks to "build the envelope", "add the exhibits to MDEC", "load these filings into File & Serve", or similar, for any Maryland court on Odyssey File & Serve.
---

# MDEC Envelope Filing (Maryland Odyssey File & Serve)

A field-tested workflow for loading a draft envelope in Maryland's Odyssey File &
Serve portal. Every rule below comes from a real failure in a live filing session.

**Scope.** This skill prepares a *draft*. The person filing reviews it and clicks
Submit themselves. It does not give legal advice and does not decide what to file,
which Filing Code a document legally requires, or how to describe it. Those come
from the user and their own papers.

**Requires** a browser-control tool that can click, type, take screenshots, find
elements and upload a file to an `<input type="file">` (for example Claude in
Chrome), with the user already signed in to File & Serve.

## 0. Hard rules (non-negotiable)

1. **Never click the final "Submit" button on the Summary page.** Stop after the
   last filing is saved and fees and agreements are reviewed. The human files.
2. **Never enter credentials.** If any click lands on a sign-in page ("Please sign
   in to continue"), stop and ask the user to sign in themselves. Server-side
   draft state survives; resume afterward.
3. **Never re-open a saved filing row to "check" it.** Clicking a saved row
   re-enters its editor and risks a dirty state. Verify from the grid text.
4. **One Lead Document per "Supporting Exhibit" filing.** Supporting Exhibit
   filings have no attachments section, so each exhibit is its own filing entry.
5. **Filing Type must be EFileAndServe** for every filing unless the user says
   otherwise (the form defaults to EFile). Set it *first*, before Filing Code.
6. **Descriptions come verbatim from the user's papers** (normally the operative
   motion's Exhibit List). Never paraphrase. Careless wording can mischaracterize
   a document, for example calling a court letter a "denial" when the motion's
   position is that it is not an order.

## 1. Pre-flight (before touching the browser)

a. List the envelope folder. Record filename, size and modified time of every PDF.
b. Extract each PDF's text (for example `pdftotext file.pdf - | head`) and check
   the caption, exhibit number and dates. **Date trap:** if your tools run in UTC,
   date papers to the *filer's* local day (America/New_York), not UTC.
c. If your environment uploads from a staged or copied snapshot rather than the
   original path, treat staged copies as immutable. After the user edits a PDF,
   copy it to a new filename and stage that, then re-check its text.
d. Build the worklist up front and show it to the user before starting:
   Filing Code, Filing Description, file path, Document Description, one row per
   filing.

## 2. Entering the draft envelope

- Filer Dashboard → **Drafts** → the draft envelope → **Actions → Resume Draft
  Envelope**. The URL pattern is `/OfsWeb/Envelope/AddOrEdit?Id=<draftId>`.
- If the browser lands anywhere unexpected, go Home → Drafts → Resume. Do not
  improvise navigation inside the envelope.

## 3. Per-filing cycle (repeat for every document)

1. **Add Another Filing** (button under the filings grid). A new highlighted blank
   row and its editor appear.
2. **Filing Type → EFileAndServe.** Open the dropdown and click `EFileAndServe`
   (the list is EFile / Serve / EFileAndServe). Keyboard fallback: focus the
   combo, then `Down Down Return`.
3. **Filing Code** (a Kendo combobox with a flaky filter, see §5). Use the code
   from the worklist. Codes seen in practice include `Supporting Exhibit`,
   `Exception to Report of Sale`, `Request for Hearing/Trial`,
   `Certificate of Service` and `Proposed Order`. The list differs by court and
   case type; confirm the code with the user if it's not in the worklist.
4. **Filing Description**: for example `EXHIBIT 12 - <title from Exhibit List>`.
   Click and type.
5. **Upload the Lead Document** by finding the *hidden file input* for the lead
   document and using the browser tool's file-upload action on that element. Do
   NOT click the visible upload button: it opens a native file picker, which is a
   dead end for automation.
6. **Wait for processing.** "Uploading… 100%" means the transfer finished and the
   server is processing. Small PDFs (<400 KB) often take 20–40 s; large ones
   (1.5–3.5 MB) 60–120 s or more, and longer late at night. Re-screenshot about
   every 30 s until the file row shows a **Description** field beneath it.
7. **Document Description** auto-fills with the Filing Code text (for example
   "Supporting Exhibit"). Click it, select all, and type the real description.
   Verify by zooming on the field; typed text can double (see §5). Fix with
   select-all and retype.
8. **Save Changes.** The page greys while saving. Wait for the green toast
   **"Success — Filing Information saved successfully"** (often 30–90 s) before
   doing anything else.
9. Scroll to the grid and confirm the new row shows the right Filing Code and
   Description and that the item count went up. Then loop to step 1.

## 4. Wait-time discipline

- After Save or upload, always wait at least 20 s before concluding anything failed.
- A click or keystroke *timeout* doesn't mean the action failed; the action often
  lands anyway. Re-screenshot and check state before retrying. Blind retries
  double-type text and double-click buttons.
- Keep individual waits short (≤10 s each, ≤50 s per tool call) so a single call
  doesn't time out.
- **Hung save** (spinner for more than 4–5 minutes, no toast): the request is
  dead. Navigate away (a "Leave site?" dialog appears; accept losing the
  in-flight edit), then re-enter via Home → Drafts → Resume. Check the grid to see
  whether the filing committed, and redo it if not. If you land on the sign-in
  page, hand off to the user (rule 2).

## 5. Kendo combobox quirks (Filing Code)

- The search box can keep the previous filter text while showing an *unfiltered*
  list (the debounce never fired).
- Nudge: click into the search box, type one character, wait 1 s, Backspace, wait
  2 s. If it's still unfiltered, select all and retype the filter (for example
  `supporting exh`), then wait 2–3 s.
- Watch for doubled text ("supporting exhibitsupporting exhibit"). Fix with
  select-all and retype.
- Last resort: skip the filter and scroll the raw list. `Supporting Exhibit` sits
  just below `Supplemental Document` and `Supporting Document`; read carefully,
  because the three names are nearly identical.
- Page zoom can change mid-session if the user is watching. After any gap or
  surprise, take a fresh screenshot and recompute coordinates. Never reuse
  coordinates across a zoom change.

## 6. Finishing (and stopping)

1. Check the grid: every planned filing is present with the correct code and
   description, and there are no stray blank rows. Delete a stray row only after
   asking the user (row Actions → Delete).
2. Review the Fees section and note the state of the Submission Agreements
   checkboxes. Don't tick agreements on the user's behalf.
3. Report the final grid inventory to the user, row by row.
4. **Stop. The user reviews and clicks Submit.**

## 7. Known one-off traps (all observed live)

- **Empty grid ("There are no filings") right after a save** is usually a stale
  view. Server state was intact; recover via Home → Drafts → Resume.
- **A description silently lost in a save race:** re-open only that filing's
  editor, re-enter it, Save, wait for the toast, then continue.
- **"Couldn't determine which page" or a lost tab context:** re-read the browser's
  tab list, re-select the File & Serve tab, then retry.
- **Desktop screen-control tools often treat browsers as read-only.** Do all
  interaction through the browser tool, not desktop clicks.
