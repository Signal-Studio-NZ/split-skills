---
name: split-test-cleanup
description: Clean up FINISHED Split tests on Webflow sites and custom websites, and prove it. Finds completed or archived tests whose markup (data-split-test / -variant / -factor / -level / -goal) is still on the site, checks the winner is still live, removes the markup in a safe order (delete losers, strip the winner, publish or deploy, audit, mark, archive last) and only passes a test when Split's audit_cleanup finds none of its markup. Use when asked to audit leftover test attributes, clean up after a test, or check a finished test's winner stays live.
---

<!-- skill-version: 3 -->

# Split: clean up a finished test

When a test is finished, Split keeps the winner live: split.js shows the
winner to everyone, removes the loser in the browser, and a URL split sends
every visitor to a winning page. Nothing more is tracked. The markup is still
on the site, though. This playbook removes it safely and proves it is gone.

Split cannot change a Webflow page or a site's code. Its tools **find** and
**verify**; the change itself is made in the Webflow Designer or in the
codebase.

Detailed checklists the tools point to:
- Webflow sites: `https://app.withsplit.com/webflow-cleanup.md`
- Custom sites: section 11 of `https://app.withsplit.com/skills.md`, "Clean up a finished
  test"

## 0. Which kind of site

The MCP address is `https://app.withsplit.com/api/mcp` for both; the key or connector decides
the site.

| | Webflow site | Custom site |
|---|---|---|
| Key prefix | `sk_split_` | `sk_splitc_` |
| Where the change happens | Webflow Designer: delete the losers, Remove Split markup from the winner, publish | The site's code: delete the losers, remove the attributes, deploy. A custom website built in Webflow: the same in the Designer, then publish |

If the Split MCP is not connected, stop and say so. A 401 means the key was
revoked or the connector disconnected: create a new key on the site's
**API keys** page in the Split app, or reconnect.

## 1. Audit (read-only)

1. `get_site_info`: confirm the site.
2. `find_cleanup_items` (no `test_id`): every finished test not yet marked
   cleaned. For each, note:
   - `winner`, and whether Split still serves it (`split_serves_winner`)
   - `keep`: the winner's elements (Webflow element IDs on Webflow)
   - `delete`: the losing elements
   - `goal_attributes`: goal attributes that can go (`Leave it` means another
     live test uses that goal key)
3. `audit_cleanup` (no arguments): what is actually published.
   - `cleanup`: leftover markup of finished tests, to remove
   - `keep`: markup of tests still in use. **Never touch it.**
   - `unknown`: markup no test knows about (usually a deleted test). Ask the
     user before removing it.
   - `pages[].checked: false`: pages it could not load on any of the
     site's domains. Run it again with `url`. `instead_of` means the first
     address failed and another of the site's domains served the page.
4. Show a short table per test and **wait for the user's go-ahead** before any
   change.

## 2. Winner-live check

For each item with `split_serves_winner: true`, the winner must be on the
page. Load the page in a normal browser (or ask the user to) and check only
the winning version shows. A finished test with no winner keeps the control
(A, or level 0 of each factor); that is expected.

## 3. Clean up, one test at a time, in this order

1. **Delete the losers** (`delete`).
2. **Strip the winner** (`keep`), keeping the element and its content:
   - Webflow, connected with the Split app: in the Designer, open the Split
     app, open the test, select each element under `keep` and click **Remove
     Split markup**.
   - Webflow, tagged by hand or through the Webflow MCP: `elements` is empty,
     so find the element by its `selector` and remove `data-split-test` and
     `data-split-variant` (or `data-split-factor` and `data-split-level`) with
     `data_element_tool > remove_attribute`; delete losers with
     `remove_element`. Remove the `split-u-preview-hidden` class if present.
   - Custom site: remove the same attributes in the code. A test built with
     the JavaScript API: replace the branch with the winning code.
   - Custom website built in Webflow: in the Designer, delete the losing
     version and remove the `data-split-*` custom attributes from the winner
     (unwrap or delete its wrapper). A test built in a duplicate of a
     component ends on the **original** component: move it back from where it
     was hidden, set its props so it renders like the winner, then remove the
     duplicate's instance (ask first). If no other test runs on the page,
     remove the Split snippet from its head code. Full steps:
     `https://app.withsplit.com/skills/webflow-custom.md`, phase 9.
3. **Goals:** handle each entry in `goal_attributes` as it says.
4. **Publish** (Webflow, every domain; ask the user, who may want to check
   the staging domain first) or **deploy** (custom).
5. `audit_cleanup { test_id }`: its `cleanup` list must not include the test.
6. `mark_cleanup_done { test_id }`: the gate. If it refuses, fix what
   `leftover` lists and go back to step 4. Pass `url` when the test's page is
   a pattern or every page. Use `checked_by_hand` **only** when no page can be
   loaded at all, after searching the code for the test key and its goal keys.
7. **Archive last, and only if the user wants it:**
   `update_test_status { test_id, status: "archived" }`. An archived test is
   no longer served, so a B winner reverts to A if the cleanup is not live.

**URL split tests** have no markup. B won: make the winning page the live one
(move its content to the original URL, or add a 301 redirect), publish or
deploy, archive, mark. A won: remove or unpublish the variant page if it is
not needed, archive, mark.

## 4. Report

Per test: the winner, what was removed, the audit result, the gate result
(`mark_cleanup_done` passed, or refused and why), archived or not. List
anything left in `unknown` and any page that could not be checked.

## Rules

- Never edit markup of a test listed under `keep`.
- Never archive before the cleanup is published or deployed.
- Never use `checked_by_hand` to get past a refusal that listed leftovers.
- The audit reads the HTML the server sends. On sites rendered in the browser
  (React, Vue), also search the code.
