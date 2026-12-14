---
name: split-custom-site
description: Set up and run a Split test (A/B, multivariate or URL split) on a website built in code (plain HTML, static generators, Next.js, React, Vue, Astro) and connected to Split as a custom website, with the Split MCP. Interactive questions, a written plan, then install, markup or JavaScript API, goals, a staging deploy and staging check, start and cleanup. Use when asked to create, wire or launch a Split test on a custom (non-Webflow) site.
---

<!-- skill-version: 2 -->

# Split: run a test on a custom website

A guided playbook for an AI agent working on a site built in code and
connected to Split as a **custom website**. Split's script (`c-split.js`)
shows one version of the tested part to each visitor and removes the others,
or, in a framework that re-renders, tells the site's code which version to
render.

The full contract (install, markup, JavaScript API, goals, how Split picks a
version) is at `https://app.withsplit.com/skills.md`. This playbook is the order to do it in,
and the checks between the steps. Section numbers below (§) point into that
document.

> **Which playbook?** `get_site_info` tells you. A site built in Webflow uses
> `https://app.withsplit.com/skills/webflow.md` (connected as a Webflow site) or
> `https://app.withsplit.com/skills/webflow-custom.md` (connected as a custom website).

The agent works in nine phases and changes nothing before phase 4:

1. Connection check
2. Questions
3. Plan (wait for approval)
4. Build: install, draft test and goals, versions
5. Deploy to staging and check the page
6. Staging check (required before start)
7. Deploy live and start
8. Watch and finish
9. Clean up

---

## Setup (once)

- **Claude.ai:** add a custom connector with the URL `https://app.withsplit.com/api/mcp`,
  sign in, and pick the site.
- **Claude Code, Cursor and other clients:** in the Split app open the site,
  then **API keys** → **Create key** (custom-website keys start with
  `sk_splitc_`), then:

  ```bash
  claude mcp add split --transport http https://app.withsplit.com/api/mcp \
    --header "Authorization: Bearer sk_splitc_YOUR_KEY"
  ```

The agent also needs the site's code (a repository or project it can edit),
or the user makes the code changes from the agent's instructions.

---

## Ground rules

1. **The user decides every deploy to the live site.** Deploy to staging or a
   preview the way the project already does; if it has no such step, ask.
2. **Change only what the test asks for.** Copy, headings, links, ids, forms
   and styles outside the tested part stay as they are, in **both** versions.
   Version A is the page as it is today.
3. **Follow the project's own way of working:** its branches, reviews, tests,
   linter and build. Run them before asking for a deploy.
4. **One test per page at a time.** Two tests on one page affect each other's
   results.
5. **Deleting is always asked first.**

---

## Phase 1: Connection check

`get_site_info`, then:

- Confirm the domain with the user: it is the site they mean, and the code you
  have is that site's code.
- `other_lane_warning` is present: the domain is also connected as a Webflow
  site. Stop and tell the user; a page must load only one Split script.
- `installation` is not `verified` (`not_installed`, `waiting_for_signal`
  or `stale`): the snippet is missing or not live yet.
  Installing it is part of the plan (4.1).
- `tracking_authorized` is false: the test can be built and checked, but it
  can't start until the site owner authorises tracking in the Split app.
- `records_without_consent_manager` is false and the site has no consent
  manager: Split will record nothing (§8). The owner adds one, or turns on
  recording without one in the Split app.
- A 401: the key was revoked or the connector disconnected. Show the setup
  above and stop.
- A 402 ("a free trial is not available", "upgrade to Pro"): the site has no
  plan that includes the MCP. It can appear the first time Split sees the
  script, when the site's trial is refused (for example, the team has used its
  trials). Stop and ask the owner to upgrade the site in the Split app.

---

## Phase 2: Questions

Ask in two or three short rounds, with choices the user can pick.

**Round 1, page and change**
- The page: its live URL, and where it lives in the code.
- What changes: text, a button, an image, a section, a layout, or a second
  page (URL split).
- The test type: `ab_test` (two versions), `mvt` (several parts at once, each
  with its own versions) or `url_split` (visitors sent to a second page).

**Round 2, versions and goal**
- Version A: read it from the code and the live page, never from memory.
- Version B: the user's copy, or suggest two or three options. Change one idea
  at a time.
- The primary goal: the click, form, page, scroll depth or time on page that
  counts as success, or a custom event the code sends. Other goals are
  optional.

**Round 3, settings and deploys**
- Test name and key. The key goes into the markup or the code: letters,
  digits, `-` and `_`, for example `pricing-hero-headline-v1`.
- Traffic: 100% unless the user wants less.
- How the site is deployed: where staging or previews live, and who deploys.
  The **staging domain** must be one of the site's domains in Split (the
  site's settings in the Split app, **Domains**). It can stay switched off;
  the check still runs there.

Then check the page and key are free: `list_tests`, and look for a draft,
running or paused test on the same page, or any test with the same key. If
there is one, stop and tell the user.

Optional: `plan_test` estimates how long the test needs from the page's
daily visitors, the goal's usual rate and the smallest lift worth knowing.
Show the user the result if it is `long` or `not_realistic`.

---

## Phase 3: Plan

Read the code first: the page's template or component, the layout that holds
`<head>`, and how the page renders. Then choose the approach (§3), the first
decision and the one that matters most:

| The tested part is rendered by | Use |
|---|---|
| Static HTML, Astro, Hugo, Jekyll, server templates, server-rendered pages that are not hydrated | **Attributes** (§4, §4a) |
| React, Next.js, Vue, Svelte or anything else that hydrates and re-renders | **The JavaScript API** (§6) |

Attributes inside a hydrated component look like they work, then the framework
puts the removed version back and visitors see both. Multivariate tests use
attributes only; if the parts to test are inside hydrated components, suggest
an A/B test instead.

Write the plan and wait for an explicit yes, even when the user answered every
question up front: show the plan once and continue on their yes. List:

1. The page, the approach, the files to change, and exactly what B changes.
2. The Split test: name, key, type, traffic, page.
3. Each goal: name, type, how it matches, which one is primary. Show that it
   counts **both** versions the same way.
4. Whether the snippet is already installed, and if not, which file it goes in.
5. How it reaches staging, and who deploys staging and live.
6. Goal actions the agent must not do (a real sign-up or purchase).

Stop until the user approves.

---

## Phase 4: Build

### 4.1 Install or update the snippet

`get_install_snippet` returns the snippet, the same snippet as JSX
(`snippet_jsx`) for React layouts, the file it goes in for the site's
technology, and the Content-Security-Policy directives. Copy it from the tool,
never from memory or another site.

- Three lines in `<head>`, as high as possible, together and in order: the
  style, the preload line, the script tag (§2). Without the style, visitors see
  both versions until the script runs.
- Once per site, in the layout every page shares, unless the user wants it only
  on some pages.
- An older snippet (`defer`, no style line, no preload line): replace it.
  `verified` only means Split has seen a script, not that it is the current
  snippet, so read the page's `<head>` even when the site is verified. Replace
  it at least on the tested page, and ask before changing it site-wide.
- The site sends a CSP header: add the directives the tool returned.
- Split is off on `localhost`. To try it locally, add
  `data-allow-localhost="true"` to the script tag, and remove it before the
  change is merged.

### 4.2 Create the draft test and its goals

```
create_test {
  name: "<test name>",
  test_key: "<key>",
  test_type: "ab_test",
  page_url: "/<page path>",
  traffic_percentage: 100
}
```

- `mvt`: pass `factors` (name, key, levels; the first level is the current
  version).
- `url_split`: pass `redirect_url`, the second page's path (`/pricing-b`).

The test is a **draft**. Don't start it. Add the goals with `create_goal`
(4.5). `get_markup_guide { test_id }` gives the exact markup and keys. The
markup can be written before or after `create_test`, as long as the key is
the same.

### 4.3 Versions with attributes (§4, §4a)

- Both versions are siblings in the same place, each with
  `data-split-test` = the key and `data-split-variant` = `a` or `b`
  (multivariate: `data-split-factor` and `data-split-level`, from
  `get_markup_guide`).
- Both versions ship in the HTML. No conditional rendering, no
  `display: none`, no hide class: Split hides B until it decides, then removes
  the version not shown.
- Keep the versions close in height at desktop and phone widths, so the page
  doesn't move (a longer B heading may wrap to an extra line).
- An id that A's content or the page's scripts rely on stays in A only. A
  script that binds to a tested element when the page loads must wait for the
  `split-ready` class on `<html>`.

### 4.4 Versions with the JavaScript API (§6)

- Render A until Split is ready, then the version `split.getVariant(key)`
  returns.
- Call `split.expose(key)` from the code that puts the version on screen (in
  React, the effect), never from the render body: reading a variant records
  nothing on purpose.
- React: `@withsplit/react` does this for you (`useSplitVariant`,
  `<SplitTest>`, `useSplitGoal`). Add it only if the user agrees to the new
  dependency; the hand-written effect in §6 is equivalent.
- `split.ready()` never rejects. If Split can't load, `getVariant` returns
  `a`, so the page shows what it shows today.
- Single-page apps: route changes are picked up through the History API; call
  `split.page()` only for a router that doesn't use it.

### 4.5 Goals (§5)

- **Count both versions the same way.** A goal that matches only B's elements
  biases the test.
- Clicks and forms inside the tested part: add
  `data-split-goal="<goal key>"` to the element in both versions, and create
  the goal with that `goal_key`. Or use a `css_selector` that matches both.
  The attribute survives a restyle; a class selector may not.
- Clicks and forms outside the tested part (a button under a tested heading):
  tag the element once, or match it with a selector. It is the same element
  in both versions, so it already counts them the same way.
- Code paths (a successful sign-up, an added item): call
  `split.track("<goal key>")` and create a `custom` goal with that key.
- `pageview`, `scroll` and `time` goals need no code.

### 4.6 URL split

No markup on the page. B is a second page on the same site, at the path in
`redirect_url`. The snippet must be on both pages (goals on the second page
count only if it is). Version A's page doesn't change.

### 4.7 Before asking for a deploy

Run the project's tests, linter and build. Read the diff: nothing outside the
tested part, the goals and the snippet has changed. Check what the deploy
itself ships too: a build folder can hold pages that are not live yet
(staging-only pages, drafts). Compare it with what is live and deploy only the
change you made.

---

## Phase 5: Deploy to staging and check the page

Deploy to staging or a preview the way the project does, or ask the user to.

- **Attributes:** read the raw HTML the server sends, not a page converted to
  Markdown (which drops `data-*` attributes):

  ```bash
  curl -sL "<staging page URL>?cb=$(date +%s)" | grep -oE '<[a-z0-9]+ [^>]*data-split-test="<key>"[^>]*>'
  curl -sL "<staging page URL>?cb=$(date +%s)" | grep -oE '<[a-z0-9]+ [^>]*data-split-goal="[^"]*"[^>]*>'
  curl -sL "<staging page URL>?cb=$(date +%s)" | grep -oE '<script[^>]*c-split[^>]*>|<style id="split-anti-flicker"'
  ```

  The first line lists the tagged elements: expect one per version (or per
  factor level). Grep inside tags as shown: the snippet's own style line
  contains `data-split-variant="b"` and `data-split-level` selectors, so a
  plain `grep data-split` over the whole page counts too many. Expect each
  goal element and the snippet once.
- **JavaScript API or a page rendered in the browser:** `curl` can't see the
  versions. In a browser, check that `window.__split` shows a version number
  and that the console has no Split warnings.

The usual reasons for nothing showing are in §8: the snippet not deployed,
a framework stripping attributes, a CSP blocking the script.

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
   - A and B are close in height, so nothing below them moves;
   - only that version is in the page;
   - nothing jumps or flickers while the page loads;
   - no console errors after a reload;
   - the page's own features still work in **both** versions;
   - nothing outside the tested part differs from the live page.
3. Do each goal action. **Never submit a real form** (a sign-up or a
   purchase): leave that goal for the user to fire, and say so. A click on a
   link counts when it is clicked, so letting the next page load is fine; just
   don't fill in or submit anything there.
4. `get_staging_check { test_id, check_id }`. Repeat until `passed: true`;
   each failing item comes with a hint.

Anything fails: the test stays a draft. Fix it, deploy to staging again, and
start a new check.

---

## Phase 7: Deploy live and start

1. Ask the user to deploy to the live site (or deploy when they say so). A
   draft on the live site is safe: for a test that is not running, Split shows
   A, so the page looks as it does today. Make sure the live deploy carries
   only this change (4.7).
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

Report results honestly: if `significant` is false, the answer is "not yet
conclusive", not "no difference" (§11). Don't archive yet: an archived test is
no longer served, so a winning B falls back to A until the cleanup is live.

---

## Phase 9: Clean up

Follow `https://app.withsplit.com/skills/test-cleanup.md`. In the code: delete the losing
version, remove the `data-split-*` attributes from the winner (a test built
with the JavaScript API: replace the branch with the winning code and remove
its `getVariant` and `expose` calls), deploy, then `audit_cleanup`,
`mark_cleanup_done`, and archive last. The snippet stays: other tests use it.

---

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Both versions show after a moment | Attributes inside a hydrated component | Use the JavaScript API (§6) |
| Both versions flash on load | Snippet without its style line, or lines out of order | Replace it with the snippet from `get_install_snippet` |
| B never appears | A hide class, `display: none` or conditional rendering on B | Remove it; both versions ship |
| `window.__split` is undefined | Snippet not deployed, blocked by CSP, or an ad blocker in your browser | §8 |
| Nothing recorded on localhost | Split is off on `localhost` | `data-allow-localhost="true"` while developing only |
| Visitors counted but no conversions | Goal matches only one version, or a `custom` goal never tracked | Match both versions; call `split.track` with the goal key |
| Check records nothing | Headless browser, or curl | Use a real browser, or give the user the links |
| Start refused | Check not passed, no primary goal, or tracking not authorised | Do what the error says |

## Not for

- **Sites built in Webflow:** `https://app.withsplit.com/skills/webflow.md` or
  `https://app.withsplit.com/skills/webflow-custom.md`.
- **Cleaning up a finished test:** `https://app.withsplit.com/skills/test-cleanup.md`.
