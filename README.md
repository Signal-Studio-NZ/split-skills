# Split agent skills

Step-by-step workflows that let an AI agent run [Split](https://www.withsplit.com)
A/B tests for you through Split's MCP server: Claude Code, Claude.ai, Cursor and
other MCP clients.

| Skill | What it does | Works on |
|---|---|---|
| [`split-webflow-ab-test`](skills/split-webflow-ab-test/SKILL.md) | Sets up an A/B test on a Webflow page: asks what to test, writes a plan for your OK, tags the two versions with the Webflow MCP, creates the test and its goal in Split, publishes, runs Split's staging check and starts the test. | Webflow sites |
| [`split-test-cleanup`](skills/split-test-cleanup/SKILL.md) | Cleans up a finished test: finds the markup it left on the site, removes it in a safe order (losers first, winner kept live) and proves it is gone with Split's `audit_cleanup` and `mark_cleanup_done`. | Webflow sites and custom websites |

## Before you start

- A Split account with your site connected and the Split script installed
  ([app.withsplit.com](https://app.withsplit.com)).
- MCP access, included with the Pro plan. Team members can use it; viewers cannot.
- For `split-webflow-ab-test` only: Webflow's own MCP server connected to the
  same client, and the site open in the Webflow Designer while the agent works.

## 1. Connect Split's MCP server

Each connection works on one site.

**Claude.ai:** Settings → Connectors → add a custom connector with the URL
`https://app.withsplit.com/api/mcp`, sign in, and pick the site.

**Claude Code, Cursor and other clients:** in the Split app open the site →
**API keys** → **Create key**. Webflow sites get keys starting `sk_split_`,
custom websites `sk_splitc_`. Then, for Claude Code:

```bash
claude mcp add split --transport http https://app.withsplit.com/api/mcp \
  --header "Authorization: Bearer YOUR_KEY"
```

Other clients: add an HTTP MCP server with the same URL and an
`Authorization: Bearer YOUR_KEY` header.

## 2. Add the skills

**Claude Code:**

```bash
git clone https://github.com/Signal-Studio-NZ/split-skills.git
cp -R split-skills/skills/* ~/.claude/skills/
```

Or copy them into a project's `.claude/skills/` folder to use them in that
project only.

**Claude.ai and other MCP clients:** nothing to install. Once connected, Split's
MCP server offers the same workflows as prompts (`webflow_ab_test`,
`test_cleanup`) and tells the client about them when it connects.

**Agents without skill support:** give the agent the `SKILL.md` file, or its
link, as instructions.

## 3. Ask for it

- "Set up a Split A/B test on my Webflow home page hero CTA."
- "Test a new headline on /pricing with Split."
- "Clean up my finished Split tests and check the winners are still live."

The setup skill asks a few questions and shows you a plan before it changes
anything. The cleanup skill reports what it found and waits for your go-ahead
before removing markup.

## More

- Custom (non-Webflow) sites: the full agent guide (install, markup,
  JavaScript API, goals, every MCP tool) is at
  [app.withsplit.com/skills.md](https://app.withsplit.com/skills.md).
- The skills are also published at
  [app.withsplit.com/skills/index.md](https://app.withsplit.com/skills/index.md).
- Help: [withsplit.com/help](https://www.withsplit.com/help)

## How this repo is kept up to date

The skills are maintained in the Split app and published at
`app.withsplit.com/skills/`. This repo is a copy of that published text;
`scripts/sync.sh` downloads it again. If the two ever differ, the app is right.
