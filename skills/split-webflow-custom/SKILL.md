---
name: split-webflow-custom
description: Set up and run a Split test (A/B, multivariate or URL split) on a site built in Webflow but connected to Split as a custom website, with the Split MCP and the Webflow MCP. Script in the page's head code, versions marked with data-split-* custom attributes in the Designer, components duplicated rather than edited, a staging publish and staging check before start, cleanup back to the original afterwards. Use when the Split connection is a custom-website key (sk_splitc_) and the site is built in Webflow.
---

<!-- skill-version: 2 -->

# Split: run a test on a Webflow site connected as a custom website

A guided playbook for an AI agent. It is for a site **built in Webflow** but
connected to Split as a **custom website**: the Split script (`c-split.js`)
sits in the site's own custom code, and the versions of a test are marked by
hand with `data-split-*` custom attributes in the Webflow Designer. Split shows
one version to each visitor and removes the others from the page.

Teams use this setup when they want to choose which pages carry the script,
check every test on their own staging domain first, or cannot install the
Split app in their Webflow workspace.

> **Which playbook?** `get_site_info` tells you. A custom-website connection
> (keys start with `sk_splitc_`) uses this one. A site connected as a
> **Webflow site** in Split (keys start with `sk_split_`) uses
> `https://app.withsplit.com/skills/webflow.md` instead. Never connect one domain both
> ways: two Split scripts on one page break each other's tests.

The agent works in nine phases and changes nothing before phase 4:

1. Connection check
2. Questions
3. Plan (wait for approval)
4. Build: draft test and goals, script, versions
5. Staging publish (the user) and raw HTML check
6. Staging check (required before start)
7. Live publish (the user) and start
8. Watch and finish
9. Clean up

---

## Setup (once)

### Split MCP

- **Claude.ai:** add a custom connector with the URL `https://app.withsplit.com/api/mcp`,
  sign in, and pick the custom website.
- **Claude Code, Cursor and other clients:** in the Split app open the site,
  then **API keys** → **Create key** (custom-website keys start with
  `sk_splitc_`), then:

  ```bash
  claude mcp add split --transport http https://app.withsplit.com/api/mcp \
    --header "Authorization: Bearer sk_splitc_YOUR_KEY"
  ```

The full contract for custom websites (install, markup, goals, how Split picks
a version) is at `https://app.withsplit.com/skills.md`. This playbook adds the Webflow side.

### Webflow MCP

Connect Webflow's own MCP server to the same client. Call `webflow_guide_tool`
once per session before the other Webflow tools, as that server asks. Designer
tools work only while the site is open in the Designer, in a tab in the
foreground.

Head code (a page's and the site's) is read and written with
`data_scripts_tool` (`get_page_freeform_code`, `set_page_freeform_code`):
read the current block first, then write the whole block back. A "custom code
block not found" answer means the block is empty, not an error.

The Webflow APIs cannot add elements inside a component's slot. That step is
written as a **Designer click-list**: an agent that can drive a real browser
may follow it, otherwise give it to the user and wait. Each API step below has
its click-list as a fallback.

---

## Ground rules

1. **The agent never publishes.** Not to the staging domain and not to the
   live site. A Webflow publish pushes every unpublished change on the site,
   including other people's work in progress, so it is always the user's step.
   Tell the user what is ready and wait for them to say it is published.
2. **Change only what the test asks for.** Copy, heading tags, links, ids,
   forms, interactions and styles outside the tested part stay exactly as they
   are on the live site, in **both** versions. Version A must match the live
   page. Spot a typo outside the test? Report it; don't fix it.
3. **Never edit anything shared.** No change to a component's definition,
   props, variants or slots, and no change to an existing class or variable: a
   class edited on one page restyles every page that uses it. When the test
   needs a style change, stop and ask.
4. **Deleting is always asked first.**
5. **One test per page at a time.** Two tests on one page affect each other's
   results.

---

## Phase 1: Connection check

Run in parallel:

- Split: `get_site_info`
- Webflow: `webflow_guide_tool`, then list the sites the connection can reach

Outcomes:

- `get_site_info` returns the site and its domain: confirm with the user that
  it is the site they mean. If the domain doesn't match the Webflow site, stop.
- `other_lane_warning` is present: the domain is also connected as a Webflow
  site in Split. Stop and tell the user; a page must load only one Split
  script.
- `tracking_authorized` is false: the test can be built and checked, but it
  can't start until the site owner authorises tracking in the Split app. Say so
  now.
- `records_without_consent_manager` is false and the site has no cookie or
  consent banner: Split will record no results. The site owner either adds a
  consent manager or turns on recording without one in the Split app. Say so
  now. The staging check works either way.
- Split fails: show the Split MCP setup above and stop. A 401 means the key was
  revoked or the connector was disconnected.
- A 402 ("a free trial is not available", "upgrade to Pro"): the site has no
  plan that includes the MCP. It can appear the first time Split sees the
  script, when the site's trial is refused (for example, the team has used its
  trials, or the domain was connected before as a Webflow site). Stop and ask
  the owner to upgrade the site in the Split app.
- Webflow fails or times out: ask the user to open the site in the Designer
  and bring that tab to the front, then retry once.

---

## Phase 2: Questions

Ask in two or three short rounds, with choices the user can pick.

**Round 1, page and change**
- The page: its live URL and its Webflow page.
- What changes: a headline, a button, an image, a section, a whole form or
  pop-up, or a second page (URL split).
- The test type: `ab_test` (two versions), `mvt` (several parts at once, each
  with its own versions) or `url_split` (visitors sent to a second page).

**Round 2, versions and goal**
- Version A: read it from the page, never from memory.
- Version B: the user's copy, or suggest two or three options. Change one idea
  at a time.
- The primary goal: the click, form, page, scroll depth or time on page that
  counts as success. Other goals are optional.

**Round 3, settings**
- Test name and key. The key goes into `data-split-test`: lowercase letters,
  digits and hyphens, for example `pricing-hero-headline-v1`.
- Traffic: 100% unless the user wants less.
- The **staging domain** to check on (usually the site's `*.webflow.io`
  address). It must be one of the site's domains in Split: `get_site_info`
  lists them under `domains` (the site's settings in the Split app,
  **Domains**, add more). A staging domain can stay switched off; the check
  still runs there.
- **A site with only a `*.webflow.io` address** (no custom domain): that
  address is both staging and live, so the phase 5 publish is also the live
  publish. Tell the user. It is safe while the test is a draft (Split shows A
  and removes B), and phase 7 needs no second publish.

Then check the page and key are free: `list_tests`, and look for a draft,
running or paused test on the same page, or any test with the same key. If
there is one, stop and tell the user.

A page with no content yet has nothing to test against. Building and publishing
the page comes first, as its own step the user approves; plan the test once
the page is live.

---

## Phase 3: Plan

Read the page first: the Webflow page's elements around the tested part, and
the live HTML (see phase 5 for how). Decide which build path the tested part
needs:

- **Path 1, plain element:** the part that changes is an ordinary element on
  the page, not inside a component instance.
- **Path 2, inside a component:** the part that changes sits inside a
  component instance (a section, a hero, a card). Its definition is shared, so
  it is never edited: the test is built in a **duplicate** of the component.
- **URL split:** no versions on the page. B is a second Webflow page.

Write the plan and wait for an explicit yes, even when the user answered every
question up front: show the plan once and continue on their yes. List:

1. The page, the build path, and exactly what B changes. Nothing else changes.
2. The Split test: name, key, type, traffic, page.
3. Each goal: name, type, how it matches, which one is primary. Show that it
   counts **both** versions the same way.
4. Where the script goes, and whether the page already has it.
5. Path 2: the duplicate's name, the component group it goes in, and the
   original instance that will be hidden (not deleted).
6. What the user does by hand: the staging publish, the live publish, any
   Designer click-list, and goal actions the agent must not do (a real form
   submit).
7. A line confirming that no hide class, `display: none` or visibility setting
   will be added to any version.

Stop until the user approves.

---

## Phase 4: Build

### 4.1 Create the draft test and its goals

```
create_test {
  name: "<test name>",
  test_key: "<key>",
  test_type: "ab_test",
  page_url: "/<page path>",
  traffic_percentage: 100
}
```

- `page_url` is the path only; the home page is `"/"`.
- `mvt`: pass `factors` (name, key, levels; the first level is the current
  version).
- `url_split`: pass `redirect_url`, the second page's path (`/pricing-b`).

The test is created as a **draft**. Don't start it.

Add the goals with `create_goal`; the first one is primary unless you pass
`is_primary`. See 4.5 for how to match them.

Then `get_markup_guide { test_id }` for the exact attribute values. Never
invent attributes.

### 4.2 Add the Split script

`get_install_snippet` returns the snippet: three lines that stay together and
in this order, as high in the head code as possible:

1. the `<style id="split-anti-flicker">` line (without it, visitors see both
   versions until the script runs);
2. the `<link rel="preload" as="fetch" ...>` line;
3. the `<script src=".../c-split.js" data-site-id="..." async>` line.

Copy it from the tool, never from memory.

**Where:** in the tested page's own head code (the recommended way: only pages
that run a test load the script), or in the site-wide head code (simpler: one
place for every page). `get_install_snippet` says "every page"; on a
Webflow site the tested pages are enough.

With the Webflow MCP: `data_scripts_tool > get_page_freeform_code`, put the
snippet at the top of the head block, then `set_page_freeform_code` with the
whole block, and read it back. Designer click-list for one page: **Pages** panel → the page → the gear (Page
settings) → **Custom code** → **Inside `<head>` tag** → paste at the top →
**Save**. Site-wide: **Site settings** → **Custom code** → **Head code**.

Rules:
- Read the existing head code first. The current snippet already there: leave
  it. Never add it twice, and never on a page and site-wide at once.
- An older snippet (a script tag loaded with `defer`, no style line, or no
  preload line): replace it with the current one.
- Don't use Webflow's registered scripts for this: they wrap code in a
  `<script>` tag and cannot carry the style and preload lines.
- URL split: put the script on **both** pages, so goals on the second page are
  counted.
- Tell the user the page now loads an extra script; they may be measuring page
  speed.

### 4.3 Path 1: plain element

**A single element changes** (a heading, a button):

1. On A: `data_element_tool > set_attributes` with `data-split-test` = the key
   and `data-split-variant` = `a`.
2. Add B right after A: `data_element_builder` (plain text) or
   `data_whtml_builder` (text with styled spans), with A's classes, A's link
   and B's text, and `data-split-test` = the key, `data-split-variant` = `b`.
   For a heading, set B's level to A's (`set_heading_level`), so an `h1`
   stays an `h1`.
3. Read B back (`query_elements`) and check its text, tag and classes.

**Several elements change, or the change is more than one element:** wrap
each changing part in a **wrapper** (4.4) and mark the wrappers instead. Use
one A/B pair of wrappers per changing part, all under the **same** test key:
Split switches every pair together.

### 4.4 Wrappers

A wrapper is a plain `div` around the content that changes, carrying the
attributes, with `display: contents` so it adds no box and flex or grid
parents lay out exactly as before.

- Reuse a class on the site that sets only `display: contents`. If there is
  none, ask, then create one (for example `split-wrap`). It is a new class,
  not an edit to an existing one, so nothing else on the site changes.
- The A wrapper and the B wrapper are siblings, A first.
- Attributes go on the wrappers as **custom attributes** (Settings tab →
  Custom attributes), with the values from `get_markup_guide`. For `mvt` each
  wrapper carries `data-split-factor` and `data-split-level`.

### 4.5 Path 2: inside a component

The component's definition is shared by every page that uses it, so it is
never edited. Build the test in a duplicate:

1. **Duplicate** the component. Name it so it is easy to find and remove later,
   for example `split-<page>-<test type>-<part>`, put it in its own component
   group (for example `split-test-components`), and give it a description that
   names the test key.
2. **Build both versions inside the duplicate.** The Webflow APIs cannot add
   elements inside a component's slots, so this is a Designer click-list:
   1. **Components** panel → search the duplicate → **right-click** its tile →
      **Open component**. (A left-click inserts an instance on the current
      page instead.)
   2. Select the content that changes. In the **Navigator**, right-click it →
      **Wrap in** → **Box**. Give the box the `display: contents` class (4.4)
      by picking the existing class from the list. Add the custom attributes
      `data-split-test` = the key and `data-split-variant` = `a`.
   3. Select the A wrapper → duplicate it (`cmd+d` or `ctrl+d`). Change the
      copy's `data-split-variant` to `b`.
   4. In the B wrapper, change only what the test asks for. Build new content
      from existing components and existing classes. A copied element still
      bound to a component prop: in Properties, click the binding and
      **Disconnect** it, then set B's own value, or the change also lands in A.
   5. Leave the component (**Return to previous instance**).
3. **Place the duplicate on the page** where the original instance is, and
   copy **every** prop value from the original instance onto it. A duplicate's
   variants get new ids: match them by **name**.
4. **Hide the original, don't delete it.** Move the original instance into a
   `div` whose visibility is off (reuse one if the page has one). A hidden
   element is not rendered in the published page, and the original is there to
   switch back to after the test.

### 4.6 Version rules (both paths)

- **Never hide a version yourself.** No `display: none`, no hide class, no
  visibility setting on B. Split keeps B hidden until it decides, then removes
  the version not shown; it cannot undo your hide.
- **Ids stay in A.** An id that A's content or the page's scripts rely on is
  never copied into B. If B must carry the same id (a whole form or pop-up
  swapped), both copies are in the page until Split removes one, and a script
  that looks the id up when the page loads finds A's copy. Such scripts must
  run after Split has decided: wait for the `split-ready` class on `<html>`
  before binding.
- **Webflow interactions don't follow a duplicate.** Interactions bound to the
  original elements (tabs, pop-up close buttons, reveals) may do nothing in the
  copy. Compare with the live page and rebuild what is missing on the copy.
- **Rich text loses formatting through the API.** A heading copied through the
  API can come back as plain text. Compare heading tags with the live page and
  restore them in the Designer.

### 4.7 Goals

- **Count both versions the same way.** A goal that matches only B's elements
  biases the test.
- **A goal element outside the tested part** (a button under a tested
  heading) is the same element in both versions, so it already counts them the
  same way. Match it by an existing class, id or attribute and leave it
  untouched: a new attribute on it changes the live page.
- Elements you add in B can carry their own goal attribute: custom attribute
  `data-split-goal` = the goal key, then a `click` or `form_submit` goal with
  `goal_key` set to it.
- Elements inside a shared component can't take a new attribute without
  editing something shared. Match them by an existing id or attribute instead,
  and combine both in one selector, for example
  `[data-split-goal="signup"], #hero-signup-button`.
- Read the page's own scripts before writing a click selector: some sites
  rewrite links on load (to open a pop-up, for example), so match what is in
  the page after it loads, and make sure the selector catches nothing else
  (the nav's buttons, other `#` links).
- `pageview`, `scroll` and `time` goals need no selector.

---

## Phase 5: Staging publish and raw HTML check

Tell the user the build is ready, which page to look at, and ask them to
**publish to the staging domain only**. Wait for their answer.

Then read the raw HTML (not a page converted to Markdown, which drops
`data-*` attributes), and repeat until the build is there:

```bash
curl -sL "<staging page URL>?cb=$(date +%s)" | grep -oE '<[a-z0-9]+ [^>]*data-split-test="<key>"[^>]*>'
curl -sL "<staging page URL>?cb=$(date +%s)" | grep -oE '<[a-z0-9]+ [^>]*data-split-goal="[^"]*"[^>]*>'
curl -sL "<staging page URL>?cb=$(date +%s)" | grep -oE '<script[^>]*c-split[^>]*>|<style id="split-anti-flicker"'
```

The first line lists the tagged elements: expect one per version (or per
factor level). Grep inside tags as shown: the snippet's own style line contains
`data-split-variant="b"` and `data-split-level` selectors, so a plain
`grep data-split` over the whole page counts too many. Expect the snippet
once. For a URL split, expect the snippet
on both pages and no `data-split-test`.

Compare A with the live page: the same headings (and heading tags), text,
links and ids outside the tested part. Anything that differs is a bug in the
build: fix it and ask for another staging publish.

---

## Phase 6: Staging check (required before start)

1. `start_staging_check { test_id }`. `domain` is optional: without it the
   check uses the site's staging domain (or its primary domain), and the
   reply's `origin` says which. Pass `domain: "https://<domain>"` to pick
   another of the site's domains. It works on the **draft**, returns a
   Version A link and a Version B link (valid for 30 minutes) and a
   `check_id`. Visits from these links never count in results.
2. Open **both** links in a real browser with a normal user agent; the script
   ignores headless browsers. If you cannot drive a real browser, give the
   user both links. A small **Split check** box on the page shows progress;
   its conversion count goes up when a goal fires. On each link, at desktop
   and phone widths (a narrow window or the browser's device mode; if you
   can't change the width, ask the user to look on a phone), confirm:
   - the right version shows (for a URL split, B lands on the second page);
   - the other version is gone from the page, not just hidden;
   - nothing jumps or flickers while the page loads, and the layout matches
     the page without the test;
   - no console errors after a reload;
   - the page's own features still work in **both** versions (forms, pop-ups,
     toggles, sliders);
   - nothing outside the tested part differs from the live page.
3. Do each goal action on the page. **Never submit a real form** (a sign-up or
   a purchase): leave that goal for the user to fire, and say so. A click on a
   link counts when it is clicked, so letting the next page load is fine; just
   don't fill in or submit anything there.
4. `get_staging_check { test_id, check_id }`. Repeat until `passed: true`;
   each failing item comes with a hint.

Anything fails: the test stays a draft. Fix it, ask for another staging
publish, and start a new check.

---

## Phase 7: Live publish and start

1. Ask the user to **publish to the live site** (a site with only a
   `*.webflow.io` address is already live after phase 5). A draft on the live
   site is safe: for a test that is not running, Split shows A and removes B,
   so the page looks as it does today.
2. Start only when the user says go:

   ```
   update_test_status { test_id, status: "running" }
   ```

   If it refuses, the error says what is missing (tracking not authorised, no
   primary goal, the script not seen on the site).
3. Open the live page once in a private window and confirm one version shows.

---

## Phase 8: Watch and finish

| Step | Tools |
|---|---|
| Watch | `get_running_tests_summary`, `get_test_results`, `get_test_timeseries`, `get_test_audience`, `get_test_sources` |
| Finish | `update_test_status` → `completed`. Split keeps the leading version live for everyone. |

Don't archive yet: an archived test is no longer served, so a winning B falls
back to A until the cleanup is live.

---

## Phase 9: Clean up

Follow `https://app.withsplit.com/skills/test-cleanup.md`. On a Webflow-built site the
change is made in the Designer:

- **Path 1:** delete the losing element, then remove the `data-split-*`
  attributes from the winner (and unwrap or delete its wrapper).
- **Path 2:** the page ends on the **original** component, not the duplicate.
  Move the original instance out of the hidden `div` to where the duplicate
  sits. If B won, set the original instance's props and variant so it renders
  exactly like B (instance-level only; if B can't be expressed through the
  component's props, stop and ask). Then remove the duplicate's instance (ask
  first), and once it has no instances left, ask before deleting the
  duplicate.
- **Script:** if no other test still runs on that page, remove the snippet from
  the page's head code.
- Ask the user to publish to staging, check the winner shows with no
  `data-split-*` attributes, then ask them to publish live.
- Then `audit_cleanup`, `mark_cleanup_done`, and archive last.

---

## Rules

| Attribute | On | Values |
|---|---|---|
| `data-split-test` | every version (or its wrapper) | the test key |
| `data-split-variant` | A/B versions | `a` (control) or `b` |
| `data-split-factor`, `data-split-level` | multivariate versions | from `get_markup_guide` |
| `data-split-goal` | elements a goal counts | the goal key |

- The agent never publishes; the user does, to staging first.
- Never edit a shared component, class or variable; never hide a version.
- A test never starts without a passed staging check.
- Verify with raw HTML, never with a tool that converts pages to Markdown.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Both versions flash on load | Snippet without its style line, or lines out of order | Replace it with the current snippet from `get_install_snippet` |
| B never appears | A hide class or visibility setting on B | Remove it |
| Layout shifts inside a flex or grid row | Wrapper without `display: contents` | Give it the `display: contents` class |
| A shows the new content too | B's copy still bound to the component prop | Disconnect the binding on B's copy |
| A pop-up or tab stopped working in the test version | Interactions bound to the original's elements | Rebuild them on the copy |
| A heading turned into plain text | Rich text copied through the API | Restore the heading tag in the Designer |
| A page script acts on the wrong copy | B carries A's id and the script ran before Split decided | Bind after `split-ready` is on `<html>` |
| Staging check never sees the script | Snippet not published to that domain, or the domain isn't one of the site's domains in Split | Ask for a staging publish; add the domain in the Split app |
| Check records nothing | Headless browser, or curl | Use a real browser, or give the user the links |
| Start refused | Check not passed, no primary goal, or tracking not authorised | Do what the error says |

## Not for

- **Sites connected to Split as a Webflow site** (the Split app in the
  Designer): `https://app.withsplit.com/skills/webflow.md`.
- **Sites built in code (not Webflow):** `https://app.withsplit.com/skills/custom-site.md`.
- **Cleaning up a finished test:** `https://app.withsplit.com/skills/test-cleanup.md`.
