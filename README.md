# Split agent skills

Step-by-step workflows that let an AI agent (Claude Code, Cursor, Claude.ai and
others) run [Split](https://www.withsplit.com) A/B tests for you through Split's
MCP server.

| Skill | What it does | Sites |
|---|---|---|
| [`split-webflow-ab-test`](skills/split-webflow-ab-test/SKILL.md) | Set up an A/B test on a Webflow site: questions, a written plan, then tagging the two versions with the Webflow MCP, creating the test and goal, publishing, the staging check and starting the test. | Webflow |
| [`split-test-cleanup`](skills/split-test-cleanup/SKILL.md) | Clean up a finished test: remove its markup in a safe order and prove it is gone with Split's `audit_cleanup` and `mark_cleanup_done`. | Webflow and custom websites |

## Use them

**Claude Code:** copy a skill folder into your skills directory.

```bash
git clone https://github.com/Signal-Studio-NZ/split-skills.git
cp -R split-skills/skills/* ~/.claude/skills/
```

**Any MCP client:** you may not need this repo at all. Connected to Split's MCP
server, your client gets the same workflows as MCP prompts
(`webflow_ab_test`, `test_cleanup`), plus short instructions when it connects.

**Read them on the web:** the same text is published at
[app.withsplit.com/skills/index.md](https://app.withsplit.com/skills/index.md).

## Connect Split's MCP server

- **Claude.ai:** add a custom connector with the URL `https://app.withsplit.com/api/mcp`, sign in, and pick your site.
- **Claude Code, Cursor and others:** create a key on the MCP page of the Split app, then:

  ```bash
  claude mcp add split --transport http https://app.withsplit.com/api/mcp \
    --header "Authorization: Bearer YOUR_KEY"
  ```

For custom (non-Webflow) sites, the full agent contract (install, markup,
JavaScript API, goals, MCP tools) is at
[app.withsplit.com/skills.md](https://app.withsplit.com/skills.md).

## How this repo is kept up to date

The skills are maintained inside the Split app and served from
`app.withsplit.com/skills/`. This repo is a copy of that published text:
`scripts/sync.sh` downloads it again. If anything here differs from the app,
the app is right.

Questions or problems: [withsplit.com/help](https://www.withsplit.com/help).
