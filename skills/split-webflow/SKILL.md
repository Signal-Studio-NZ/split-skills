---
name: split-webflow
description: Set up an A/B test on a Webflow site with the Split MCP and the Webflow MCP. Interactive questions, a written plan, then end-to-end execution from tagging the elements to publish, staging check and start. Use when asked to create, wire or launch a Split A/B test on a Webflow page (hero CTA text, headline, image swap, layout block).
---

<!-- skill-version: 2 -->

# Split: set up an A/B test on a Webflow site

A guided playbook for an AI agent. Version A is an element already on the
Webflow page, version B is a copy of it placed right next to it, and Split's
script (split.js) shows one of the two to each visitor and removes the other.

The agent works in seven phases and writes nothing before phase 4:

1. Connection check
2. Questions
3. Plan (wait for approval)
4. Build: tag A, add B, create the test and its goal, publish
5. Check the published HTML
6. Staging check (required before Start)
7. Start and spot-check

The markup rules are strict. Split reads two attributes and nothing else, and a
version hidden with `display: none` stays hidden for good.

> **People rather than agents** can do all of this without code: install the
> Split app in the Webflow Designer, create the test in the Split dashboard,
> and connect A and B on the canvas. A test connected that way needs no staging
> check. This playbook is for an agent working through the Webflow MCP.

---

## Setup (once)

### Split MCP

- **Claude.ai:** add a custom connector with the URL `https://app.withsplit.com/api/mcp`,
  sign in, and pick the site.
- **Claude Code, Cursor and other clients:** in the Split app open the site,
  then **API keys** → **Create key** (Webflow-site keys start with
  `sk_split_`), then:

  ```bash
  claude mcp add split --transport http https://app.withsplit.com/api/mcp \
    --header "Authorization: Bearer sk_split_YOUR_KEY"
  ```

The connection check calls `get_site_info`. It must return the site, with
`script_installed: true`. If the script is not installed, install it from the
site's setup in the Split app first: a test cannot run without it.

### Webflow MCP

Connect Webflow's own MCP server to the same client and open the site in the
Webflow Designer. Designer tools (`designer_tool`, `data_element_tool`,
`data_element_builder`, `data_whtml_builder`) work only while the Designer tab
is open and in the foreground; a backgrounded tab is the most common reason
calls time out. Call `webflow_guide_tool` once per session before the other
Webflow tools, as that server asks.

Publishing through `data_sites_tool > publish_site` needs the Webflow
connection to have access to the site's workspace. If it does not, publishing
is a manual step (Publish in the Designer).

---

## Phase 1: Connection check

Run in parallel:

- Split: `get_site_info`
- Webflow: `webflow_guide_tool`, then `designer_tool` with `get_current_page`

Outcomes:

- **Both work:** go to phase 2.
- **Split fails:** show the Split MCP setup above and stop. A 401 means the key
  was revoked or the connector was disconnected.
- **Webflow times out:** ask the user to bring the Designer tab to the front,
  then retry once. Still failing: show the Webflow MCP setup and stop.

---

## Phase 2: Questions

Ask in two or three short rounds, with choices the user can pick, not all at
once.

**Round 1, site and target**
- The Webflow site (confirm it, even when only one is reachable).
- The live URL of the page (the `*.webflow.io` address or the custom domain).
- What to test: CTA text, headline, image, layout block, other.

**Round 2, copy**
- Control copy: read it from the page (`data_element_tool > query_elements`
  with a text filter), or ask.
- Variant copy: ask, or suggest two or three options. For a CTA prefer action
  plus benefit; for a headline change one idea at a time (speed vs outcome,
  trust vs price) rather than swapping synonyms.

**Round 3, test settings**
- Test name: `{Area} {Element}: {control} vs {variant}`.
- Test key (`split_test_key`): `{area}-{element}-{idea}-v{n}`, for example
  `hero-cta-watch-video-v1`. Lowercase letters, digits and hyphens.
- Goal: a click on the tested element itself (good for a CTA) or on a CTA
  further down (good for a headline, which is not itself clicked). Prefer an
  attribute selector such as `[data-split-test="<key>"]` over a class: a class
  like `.button` matches every button on the page.
- Traffic: 100% unless the user wants less.

---

## Phase 3: Plan

Write the plan and wait for an explicit yes. List:

1. The element to tag as A (its element ID and a one-line description).
2. The copy of it to add as B: element type, classes copied from A, link
   target, exact text, and whether it is built with `data_element_builder`
   (plain text) or `data_whtml_builder` (text with styled spans).
3. The Split test: name, key, `ab_test`, traffic, page URL.
4. The goal: name, `click`, the selector, `is_primary: true`.
5. What the user does by hand (publish if the agent cannot; open the staging
   check links if the agent has no real browser).
6. A line confirming that no hide class, `display: none` or other attribute
   will be added.

Stop until the user approves.

---

## Phase 4: Build

### 4.1 Tag version A

`data_element_tool > set_attributes` on A:

```json
[
  { "name": "data-split-test",    "value": "<test key>" },
  { "name": "data-split-variant", "value": "a" }
]
```

Nothing else.

### 4.2 Add version B next to A

- **Plain text** (button, simple heading): `data_element_builder` with
  `creation_position: "after"` and `parent_element_id` set to A's ID. Set the
  text, the same classes as A (`set_style`), the same link as A if it has one,
  and `set_attributes` with `data-split-test` = the key and
  `data-split-variant` = `b`.
- **Styled text** (a headline with a coloured word): `data_whtml_builder`,
  same position, with the full HTML. Webflow class names become kebab-case
  (`Hero Title` is `hero-title`):

  ```html
  <h1 class="hero-title" data-split-test="hero-headline-v1" data-split-variant="b">
    Build <span class="red-color">Production-Ready</span> Agents in Days
  </h1>
  ```

Then read B back (`query_elements` with `children_depth: -1`) and check its
text. If an inner block shows Webflow's placeholder text, set the text on the
parent heading or link, not on the inner block.

### 4.3 No hiding, no extra attributes

- No class that sets `display: none`, and no Webflow visibility setting on B.
  split.js keeps B hidden until it decides and removes the version that is
  not shown; it cannot undo a hide class.
- No `data-split-*` attribute other than `data-split-test` and
  `data-split-variant`.

If an earlier attempt added a hide class, put A's class list back with
`set_style`.

### 4.4 Create the Split test

```
create_test {
  name: "<test name>",
  split_test_key: "<key>",
  test_type: "ab_test",
  page_url: "<live URL>",
  traffic_percentage: 100
}
```

### 4.5 Create the goal

```
create_goal {
  test_id: "<id from create_test>",
  goal_type: "click",
  name: "<goal name>",
  css_selector: "[data-split-test=\"<key>\"]",
  is_primary: true
}
```

### 4.6 Publish

Try `data_sites_tool > publish_site` (the webflow.io address, plus custom
domains if the user wants). If Webflow says the site cannot be found, the
connection has no access to its workspace: ask the user to publish from the
Designer and wait for them.

---

## Phase 5: Check the published HTML

Read the raw HTML, not a converted page (Markdown conversion drops `data-*`
attributes):

```bash
curl -sL "<live URL>?cb=$(date +%s)" | grep -oE 'data-split-[a-z]+="[^"]*"' | sort | uniq -c
```

Expect the key twice, `data-split-variant="a"` once and
`data-split-variant="b"` once. Check the Split script is on the page:

```bash
curl -sL "<live URL>" | grep -oE '<script[^>]*split[^>]*>'
```

Anything missing: do not go on. The usual causes are a site not republished
after the last change, or a hide class left on B.

---

## Phase 6: Staging check (required before Start)

Split will not start an A/B test until its versions count as connected.
Elements tagged through the Webflow MCP count once a staging check passes.

1. `start_staging_check { test_id }` returns a Version A link and a Version B
   link (valid for 30 minutes) and a `check_id`. Visits from these links never
   count in results.
2. Open **both** links in a real browser with a normal user agent. split.js
   ignores headless browsers, so curl and headless automation do not pass the
   check. If you cannot drive a real browser, give the user both links.
3. On each page, do every goal's action (here: click the tagged element).
4. `get_staging_check { test_id, check_id }`. Repeat until `passed: true`;
   each failing item comes with a hint.

---

## Phase 7: Start and spot-check

```
update_test_status { test_id, status: "running" }
```

If it refuses, the error says what is missing (tracking not authorised by the
site owner, no primary goal, check not passed).

Then ask the user to open the live page in two private windows: each is a new
visitor, so over a few tries both versions appear. If only A ever appears,
check for a hide class on B, that the Split script loads, and that the
variant values are exactly `a` and `b`.

---

## Rules

| Attribute | On | Values |
|---|---|---|
| `data-split-test` | A and B | the test key |
| `data-split-variant` | A and B | `a` (control) or `b` (variant) |

- Never invent attributes, and never hide a version yourself.
- Both versions must be in the published page, side by side.
- Do not verify with a tool that converts pages to Markdown; use raw HTML.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Webflow calls time out | Designer tab in the background | Bring it to the front, retry once |
| B never appears | A class with `display: none` on B | Put A's classes back on B |
| B shows Webflow's placeholder text | Text set on an inner block | Set it on the parent heading or link |
| `publish_site` says not found | Connection has no access to that workspace | Publish from the Designer |
| `query_elements` returns `Link` | The builder calls it `LinkBlock` | Use `LinkBlock` when creating |
| Start refused | Check not passed, no primary goal, or tracking not authorised | Do what the error says |

## Not for

- **URL split tests:** no markup. Create the test with `test_type: "url_split"`
  and a `redirect_url` on the site's own domain.
- **Multivariate tests:** use `data-split-factor` and `data-split-level`; see
  `get_markup_guide`.
- **Webflow sites connected to Split as a custom website** (keys start with
  `sk_splitc_`): use `https://app.withsplit.com/skills/webflow-custom.md`.
- **Sites built in code (not Webflow):** use `https://app.withsplit.com/skills/custom-site.md`.
- **Cleaning up a finished test:** use the cleanup skill at
  `https://app.withsplit.com/skills/test-cleanup.md`.
