# MDEC Filing Assistant

Two Claude skills for people who file in Maryland's electronic courts (MDEC):

| Skill | What it does |
|---|---|
| `mdec-envelope-filing` | Loads a **draft** envelope in Odyssey File & Serve from a folder of court-ready PDFs: one filing per document, Filing Type, Filing Code, descriptions taken word for word from your papers, Lead Document upload, save. **It never clicks Submit.** You review the draft and file it yourself. |
| `mdec-docket-harvester` | Downloads every document in a Maryland Judiciary Case Search docket you have access to, then renames the files into a numbered, dated catalog (`NNNN_YYYYMMDD_Description.pdf`) with a manifest that lets you undo the rename. |

Both skills come from real filing sessions. The pacing, waits and recovery steps
exist because something broke without them.

## Requirements

- Claude Code, or another Claude surface that loads plugins.
- A browser tool that drives **your own** Chrome, such as Claude in Chrome. For
  the harvester it must be able to run JavaScript in the page.
- You must already be **signed in** to the portal. The skills never type
  usernames, passwords or codes. If a session expires they stop and ask you to
  sign in.
- Windows PowerShell 5.1 or later for the harvester's rename script.

## Install

```text
/plugin marketplace add sasha-thecornerspore-dev/mdec-claude-skills
/plugin install mdec-filing-assistant@thecornerspore
```

## Use

- "Build the MDEC envelope from the PDFs in `D:\Case\Filing 2026-11-20`." Claude
  shows you the worklist first, loads each filing, and stops before Submit.
- "Download the whole docket for this case and catalog it." Claude checks the
  multi-download permission with you, runs a small batch, verifies it, and only
  then runs the rest. It dry-runs the rename and shows you the plan before
  renaming anything.

## Safety rules built into the skills

- No final Submit, no credentials, and no ticking of submission agreements.
- Descriptions are copied from your documents, never paraphrased.
- Saved filings aren't reopened "to check". Verification comes from the grid.
- Downloads are paced to avoid the portal's throttle, and nothing runs at scale
  until a first batch has been verified on disk.
- Renames are dry-run first and fully reversible (`-Undo`).

## Not legal advice

These skills automate data entry and file handling in your browser. They don't
decide what to file, which Filing Code a document requires, or how a document
should be described, and they don't review the legal content of anything. Check
every filing in the draft before you submit it. For anything consequential, talk
to a lawyer.

This project is independent and is not affiliated with or endorsed by the
Maryland Judiciary or Tyler Technologies. "MDEC" and "Odyssey File & Serve" are
named only to describe the systems the skills work with. Use them only on cases
you're entitled to access, and follow the portal's terms of use.

## Privacy Policy

**Data collection.** The plugin itself collects nothing. It contains instructions
(skills) and one local PowerShell script. It has no server and no analytics, and
makes no network requests of its own.

**Usage and storage.** When you use a skill, Claude reads your PDFs and the
portal pages through the browser and file tools you've connected, and only to do
the task you asked for. Downloaded court documents are saved to the folder you
choose. The rename script writes `_ORIGINAL_NAMES_manifest.csv` to that same
folder. Nothing is stored anywhere else by this plugin.

**Third-party sharing.** The plugin shares nothing with anyone. Your documents go
to the court portal only when you upload them yourself. What Claude sees during a
session is handled under Anthropic's terms and privacy policy, and the portal
under the Maryland Judiciary's.

**Data retention.** The plugin keeps no data. Files and the manifest stay in your
folder until you delete them.

**Contact.** Open an issue at
<https://github.com/sasha-thecornerspore-dev/mdec-claude-skills/issues>.

## Related

[MDEC Docket Manager](https://github.com/sasha-thecornerspore-dev/mdec-docket-manager)
is a separate desktop app that monitors a docket on a schedule and keeps the
archive up to date without a browser session.

## License

MIT. See [LICENSE](LICENSE).
