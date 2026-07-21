---
name: personio-attendance
description: Automate Personio attendance tracking — clock in/out, edit daily work hours and breaks, view monthly summaries (overtime, absence, work model), filter the day grid, and export timesheets. Use when the user mentions Personio, Anwesenheit, Arbeitsbeginn/Arbeitsende, Stundenzettel, Überstunden, or asks to track/edit/export their work hours on a Personio tenant.
allowed-tools: mcp__browseros_tabs, mcp__browseros_snapshot, mcp__browseros_act, mcp__browseros_navigate, mcp__browseros_read, mcp__browseros_grep, mcp__browseros_wait, mcp__browseros_run, mcp__browseros_diff, mcp__browseros_download
---

# Personio Attendance Tracking

Automate attendance (Anwesenheit) tracking on Personio via browseros MCP tools.
Covers clock-in/out, viewing monthly attendance, editing individual days, exporting
timesheets, and reading summary data — all on the German-language Personio UI.

## When to use

- "clock me in" / "start my work timer" / "Arbeitsbeginn"
- "clock me out" / "stop my work timer" / "Arbeitsende"
- "check my hours" / "how many hours did I work this month"
- "edit my time for [date]" / "add hours for [date]"
- "export my timesheet" / "Stundenzettel exportieren"
- "do I have any overtime" / "Überstunden"
- "document what I worked on today" / "record my hours for today"

## Prerequisites

- An authenticated Personio session in the browser (already logged in).
- The `browseros` MCP tools available: `tabs`, `snapshot`, `act`, `navigate`, `read`, `grep`, `wait`, `run`, `diff`.
- The tenant URL, e.g. `<tenant>.app.personio.com` — ask the user if not known.
- The employee ID, e.g. `<employeeId>` — ask the user if not known.

## URL structure

```
https://{tenant}.app.personio.com/attendance/employee/{employeeId}
  ?viewMode={daily|weekly|monthly}
  &startDate={YYYY-MM-DD}
```

- `viewMode=monthly` is the default and most useful for overview.
- `startDate` is the first day shown (for monthly, typically the 1st of the month).
- If `viewMode` / `startDate` are omitted, Personio defaults to the current month.

Example:
```
https://<tenant>.app.personio.com/attendance/employee/<employeeId>?viewMode=monthly&startDate=2026-07-01
```

## Comment convention — CRITICAL

**Comments must contain ONLY issue tracker ticket IDs** (e.g. `PROJECT-10322`), no descriptions.

- Single issue: `PROJECT-10322`
- Multiple issues: `PROJECT-10322 PROJECT-10195 PROJECT-10308`
- Never include descriptive text like "email template finetuning" or "reverted changes" — just the issue IDs.
- Use `recall` to determine which issues were worked on that day, then list only the IDs matching the user's ticket pattern (e.g. `<PROJECT_PREFIX>-[0-9]+`). Ask the user for the prefix if not known.

## Available projects

The project dropdown (combobox `Wählen Sie ein Projekt aus.`) shows project codes
specific to the user's organization. Ask the user which project code to select for
the work being documented, or infer from the ticket prefix via `recall`. The exact
codes vary per tenant — do not assume any fixed list.

## Core workflow

All interactions follow the **Observe → Act → Verify** loop:

1. `tabs(action: "list")` — find the Personio tab page ID, or `tabs(action: "new", url: ...)` to open one.
2. `snapshot(page)` — capture the accessibility tree; note `[ref=eN]` handles.
3. `act(page, kind, ref)` — click/fill/press using refs from the snapshot.
4. `diff(page)` — verify the action's effect without a full re-snapshot.
5. Re-snapshot after navigation or if refs go stale (they always do after navigate).

**Refs are ephemeral.** After any `navigate`, `act` that opens a menu, or page
re-render, old refs are invalid. Snapshot again before the next action.

## Page anatomy

### Sidebar (always present)

| Ref target | German label | English meaning |
|---|---|---|
| link | `Startseite` | Home |
| link | `Inbox` | Inbox |
| link | `Unternehmen` | Company / employees |
| link | `An- und Abwesenheit` | Attendance & absence (team calendar) |
| link | `Support` | Support |
| link | `{employee name}` | Own profile |

### Clock-in / clock-out widget (sidebar)

| Ref target | German label | English meaning | State |
|---|---|---|---|
| button | `Arbeitsbeginn erfassen` | Record start of work (clock in) | Enabled when not clocked in |
| timer | `Arbeit` | Running work timer | Shows elapsed time when clocked in |
| button | `Arbeitsende erfassen` | Record end of work (clock out) | Disabled until clocked in |

**Clock in:** click the `Arbeitsbeginn erfassen` button.
**Clock out:** click the `Arbeitsende erfassen` button — only works after clock-in; verify it's not `[disabled]`.

### Employee header

Shows employee name, role, team, manager (linked), org-chart button, `Mehr Optionen` dropdown, and the tab bar:

`Überblick` · `Persönliche Informationen` · `Gehalt` · `Dokumente` · **`Anwesenheit`** (selected) · `Abwesenheit` · `Historie` · `Erinnerungen`

The attendance tab is already selected when on the `/attendance/employee/...` URL.

### Month navigation bar

| Ref target | German label | English meaning |
|---|---|---|
| button | `Heute` | Jump to today / current month |
| button | `Zum vorherigen Monat` | Previous month |
| button | `Zum nächsten Monat` | Next month |
| button | `Juli 2026` (month + year) | Month picker — click to open date picker |
| button | `Monat` (collapsed) | View-mode selector: Tag / Woche / Monat |

### Summary cards (4 articles below nav bar)

| Heading | German label | English meaning | Example content |
|---|---|---|---|
| `Erfasste Arbeitsstunden` | Recorded work hours | Hours worked vs. target | `0h/184h` |
| `Abwesenheit` | Absence | Link to time-off page | `0h` |
| `Überstunden` | Overtime | Approved overtime this month | `3h`, sub-label `Überstunden genehmigt` |
| `Arbeitszeitmodell` | Work-time model | Weekly schedule | `40h/Woche` + daily breakdown `M8h D8h M8h D8h F8h SS.` |

Read these with `read(page, format: "markdown")` and parse, or `grep` the snapshot for the heading text.

### Day grid (treegrid)

The main table. Columns:

`Datum` | `Beginn Ende` | `Erfasste Arbeitsstunden` | `Fortschritt` | `Überstunden` | `Pausen` | `Abwesenheit` | `Status`

- Each row is one day (1. Juli through 31. Juli for a month view).
- Working days show a target: `0h/8h` (0 hours worked / 8 hours expected).
- Weekends (Sat/Sun) show no target — just the date, no `0h/8h` progress cell.
- Each row has a checkbox (`Auswählen {date}`) for multi-select.
- Each row has a three-dot options button: `Optionen für Anwesenheitsübersicht`.

### Per-day options menu (three-dot button)

Click the `Optionen für Anwesenheitsübersicht` button to open a small menu:

| Menu item | English meaning | Notes |
|---|---|---|
| `Tag mit 0 Std. erfassen` | Record day with 0 hours | Quick-add a zero-hours entry |
| `Anwesenheitsübersicht löschen` | Delete attendance overview | Disabled when the day has no entries |

**Important:** This menu does NOT open the day for editing. To edit start/end
times, breaks, and comments, click the **row itself** (the whole div), not the
three-dot button. See "Editing a specific day" below.

### Secondary actions menu (`Nebenaktionen anzeigen`)

The `Nebenaktionen anzeigen` button (collapsed, near view-mode selector) opens a
filter and export menu:

| Menu item | English meaning | Notes |
|---|---|---|
| `Arbeitsfreie Tage anzeigen` | Show non-working days | Toggle visibility of weekends/free days |
| `Zukünftige Tage anzeigen` | Show future days | Toggle visibility of future dates |
| `Nicht chronologisch sortieren` | Non-chronological sort | Reorder rows |
| `Nur Tage mit Problemen anzeigen` | Show only days with issues | Filter to incomplete/missing entries |
| `Stundenzettel exportieren` (expandable) | Export timesheet | Opens submenu (see below) |

#### Timesheet export submenu

| Menu item | English meaning |
|---|---|
| `Stundenzettel als PDF exportieren` | Export timesheet as PDF |
| `Exportieren Sie die Tage im Stundenzettel als CSV-Datei.` | Export days as CSV |
| `Exportieren Sie die Zeiträume im Stundenzettel als CSV-Datei.` | Export time periods as CSV |

## Procedures

### 1. Navigate to the attendance page

```
tabs(action: "new", url: "https://{tenant}.app.personio.com/attendance/employee/{employeeId}?viewMode=monthly&startDate={YYYY-MM-DD}")
```

Or if a tab is already open: `navigate(page, action: "url", url: ...)`.

### 2. Clock in / clock out

1. Snapshot the page.
2. Grep the snapshot for `Arbeitsbeginn erfassen` (clock in) or `Arbeitsende erfassen` (clock out).
3. Click the matching button ref.
4. Diff to verify: the timer starts (clock-in) or the button disables (clock-out).

**Clock-out is disabled until you've clocked in.** Check for `[disabled]` on the
`Arbeitsende erfassen` button before attempting.

### 3. Navigate to a different month

- **Previous month:** click `Zum vorherigen Monat`
- **Next month:** click `Zum nächsten Monat`
- **Jump to today:** click `Heute`
- **Pick a specific month:** click the month-name button (e.g. `Juli 2026`) to open a date picker.

After clicking, refs are invalidated. Snapshot again before further actions.

Alternatively, change the `startDate` query param in the URL and `navigate`:

```
navigate(page, "url", "https://{tenant}.app.personio.com/attendance/employee/{id}?viewMode=monthly&startDate=2026-06-01")
```

### 4. Switch view mode (day / week / month)

1. Click the `Monat` button (collapsed) — opens a menu.
2. Select `Tag` (day), `Woche` (week), or `Monat` (month).
3. Snapshot again.

### 5. Read attendance summary for the month

Use `read(page, format: "markdown")` and extract the summary card values:

- **Erfasste Arbeitsstunden**: `Xh/Yh` (worked / target hours for the month)
- **Abwesenheit**: `Xh` (absence hours)
- **Überstunden**: `Xh` (approved overtime)
- **Arbeitszeitmodell**: `Xh/Woche` + daily breakdown

### 6. Read per-day attendance data

The treegrid rows contain each day's data. Use `grep(page, pattern: "0h/8h", over: "ax")`
to find days with incomplete hours, or grep for specific dates like `"1\\. Juli"`.

For structured extraction, use `run` with JavaScript to query the grid DOM.

### 7. Editing a specific day

**Critical: click the ROW, not the three-dot options button.**

The three-dot button (`Optionen für Anwesenheitsübersicht`) only shows a small menu
("record 0h" / "delete"). To edit start/end times, breaks, and comments, you must
**click the row div itself**.

1. Snapshot the page.
2. Find the row for the target date. Each row has `role="row"` and an accessible
   name like `"Auswählen 1. Juli 1. Juli 0h/8h Optionen für Anwesenheitsübersicht"`.
3. Click the **row ref** (e.g. `e63`), NOT the options button (`e67`).
4. The row expands into an inline editor:

#### Inline day editor

| Ref target | German label | Element type | Purpose |
|---|---|---|---|
| combobox | `Arbeit` | dropdown | Work segment type selector |
| spinbutton | `Stunden` | number input | Start time — hours |
| spinbutton | `Minuten` | number input | Start time — minutes |
| spinbutton | `Stunden` | number input | End time — hours |
| spinbutton | `Minuten` | number input | End time — minutes |
| combobox | `Wählen Sie ein Projekt aus.` | dropdown | **Project selector (MUST set on EVERY segment)** |
| textbox | `Kommentar hinzufügen` | text input | **Comment — issue IDs only (MUST set on EVERY segment)** |
| button | `Löschen` | button | Delete this work segment |
| combobox | `Pause` | dropdown | Break segment type selector |
| spinbutton | `Stunden` | number input | Break start — hours |
| spinbutton | `Minuten` | number input | Break start — minutes |
| spinbutton | `Stunden` | number input | Break end — hours |
| spinbutton | `Minuten` | number input | Break end — minutes |
| button | `Löschen` | button | Delete this break segment |
| button | `Arbeit` | button | Add another work segment |
| button | `Pause` | button | Add another break segment |
| button | `Abbrechen` | button | Cancel changes |
| button | `Speichern` | button | Save changes |

5. Fill the start/end spinbuttons using `act(page, "fill", ref, value)` with numeric values. **Use non-padded values for hours 1–9** (e.g. fill `"8"` not `"08"`) — the hours spinbutton treats `"08"` as malformed and stores `0`, resulting in `00:30` instead of `08:30`. Minutes spinbuttons accept padded values (`"30"`, `"00"`) fine. Always `diff` after filling to verify displayed times match before proceeding.
6. **Set the project** via the project combobox on EACH work segment — click to open dropdown, select project.
7. **Set the comment** via the `Kommentar hinzufügen` textbox on EACH work segment — **issue tracker ticket IDs only** (e.g. `PROJECT-10322`), no descriptions.
8. Click `Speichern` to save, or `Abbrechen` to cancel.
9. Diff to verify the row collapses back and the progress cell updates.

**Multiple segments / auto-split:** When you fill a work span with a break in the
middle, Personio auto-splits the work into TWO work segments around the break
(e.g. 08:30–17:00 with 13:00–13:30 break becomes Arbeit 08:30–13:00 + Pause 13:00–13:30
+ Arbeit 13:30–17:00). **Every work segment needs project and comment set individually.**
Click the standalone `Arbeit` button (bottom of editor, not the combobox) to
manually add another work segment. The `Pause` button adds another break segment.

### 7a. Document a workday (full procedure)

When asked to "document today" or "record hours for [date]", follow this complete flow:

1. **Recall** what was worked on that day using `recall` — search for Jira ticket IDs
   matching the user's ticket pattern (e.g. `<PREFIX>-[0-9]+`) from the target date.
2. **Navigate** to the attendance page for the correct month if not already there.
3. **Click the row** for the target date (NOT the three-dot options button) to open
   the inline editor.
4. **Fill work times**: use the start/end spinbuttons. Personio auto-splits a single
   work span around a break into TWO work segments.
5. **Fill break times**: use the break segment's start/end spinbuttons.
6. **Set project** on EACH work segment:
   - Click the project combobox (`Wählen Sie ein Projekt aus.`) to open the dropdown.
   - Select the appropriate project code (ask the user which code maps to the work being documented).
   - Repeat for every work segment.
7. **Set comment** on EACH work segment — **ticket IDs ONLY** (e.g. `PROJECT-10322`).
   If multiple issues were worked on: `PROJECT-10322 PROJECT-10195`.
8. **Save** by clicking `Speichern`.
9. **Verify**: if the save button appears stuck in "loading" state, reload the page
   and check whether the data persisted (it often does despite the stuck UI).
10. **Confirm** the row shows correct times, project, and comment by expanding the row.

### 8. Export the timesheet

1. Click `Nebenaktionen anzeigen` (secondary-actions button).
2. In the menu, click `Stundenzettel exportieren` (expands a submenu).
3. Choose:
   - `Stundenzettel als PDF exportieren` — PDF download
   - `Exportieren Sie die Tage im Stundenzettel als CSV-Datei.` — CSV (days)
   - `Exportieren Sie die Zeiträume im Stundenzettel als CSV-Datei.` — CSV (periods)
4. The file downloads automatically. Use `download(page, ref)` if a specific element triggers the download.

### 9. Filter the day grid

Via the `Nebenaktionen anzeigen` menu:

| Toggle | Effect |
|---|---|
| `Arbeitsfreie Tage anzeigen` | Show/hide weekends and free days |
| `Zukünftige Tage anzeigen` | Show/hide future dates |
| `Nicht chronologisch sortieren` | Reorder rows non-chronologically |
| `Nur Tage mit Problemen anzeigen` | Show only days with missing/incomplete hours |

These are toggle menu items — click once to enable, click again to disable.

## German → English quick reference

| German | English |
|---|---|
| Anwesenheit | Attendance |
| Abwesenheit | Absence / time-off |
| Arbeitsbeginn erfassen | Clock in |
| Arbeitsende erfassen | Clock out |
| Erfasste Arbeitsstunden | Recorded work hours |
| Fortschritt | Progress |
| Überstunden | Overtime |
| Pausen | Breaks |
| Arbeitszeitmodell | Work-time model |
| Stundenzettel | Timesheet |
| Nebenaktionen anzeigen | Show secondary actions |
| Optionen für Anwesenheitsübersicht | Options for attendance overview |
| Tag mit 0 Std. erfassen | Record day with 0 hours |
| Anwesenheitsübersicht löschen | Delete attendance overview |
| Arbeit | Work |
| Pause | Break |
| Kommentar hinzufügen | Add comment |
| Abbrechen | Cancel |
| Speichern | Save |
| Löschen | Delete |
| Heute | Today |
| Zum vorherigen Monat | Previous month |
| Zum nächsten Monat | Next month |
| Monat | Month |
| Woche | Week |
| Tag | Day |
| Arbeitsfreie Tage anzeigen | Show non-working days |
| Zukünftige Tage anzeigen | Show future days |
| Nicht chronologisch sortieren | Non-chronological sort |
| Nur Tage mit Problemen anzeigen | Show only days with issues |
| Stunden | Hours |
| Minuten | Minutes |
| Ausstehend | Pending (approval) |
| Wählen Sie ein Projekt aus. | Select a project |
| Über Desktop erfasst | Recorded via desktop |

## Error recovery

- **Stale ref ("Unknown ref eN"):** re-snapshot and use the new refs. Refs die after any navigation, menu open, or page re-render.
- **Element not visible:** `act(page, "scroll", direction: "down")`, then snapshot and retry.
- **Login gate:** if the page shows a login form instead of the attendance grid, notify the user to authenticate. Personio requires an active session.
- **Menu didn't open:** snapshot again — the button ref may have changed after a prior action. Click the fresh ref.
- **Save button stuck in "loading":** the data often persists server-side despite the UI hanging. Reload the page and verify the row shows the saved times, project, and comment. If data is missing, re-edit and save again.

## Notes

- The UI language is German. All button labels, menu items, and headings are in German. Grep for German labels, not English.
- Weekend rows (Sat/Sun) do not show a target (`0h/8h`) — they have empty progress cells.
- The clock-out button is `[disabled]` until clocked in. Always check state before clicking.
- The inline day editor (opened by clicking the row) uses spinbuttons for time entry, not text inputs. Use `act(page, "fill", ref, value)` with numeric values.
- **Project and comment are MANDATORY on every work segment** — saving without them is incomplete.
- Comments contain **only issue tracker ticket IDs** (e.g. `PROJECT-10322`), never descriptions.
- Personio auto-splits a work span around a break into two work segments; both need project and comment individually.
- If a Personio tab is already open (check via `tabs(action: "list")`), reuse it rather than opening a new one.
- The `run` tool executes JavaScript in the page context — useful for bulk data extraction from the grid when you need structured data rather than a snapshot.
