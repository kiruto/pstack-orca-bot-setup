# pstack Orca bot setup

Run [pstack](https://github.com/cursor/plugins/tree/main/pstack), the engineering skills by [poteto](https://x.com/poteto), as one Orca bot named `poteto mode`. The bot runs pstack's `poteto-mode` on your requests and starts Orca workers in three tiers (high, med, low), each on Claude, Codex or Gemini.

[中文](./SETUP-zh.md) · [日本語](./SETUP-ja.md)

## Setup

1. In Orca, create a bot named `poteto mode` on the Claude agent.
2. Tell it: `Follow https://github.com/kiruto/pstack-orca-bot-setup/blob/master/SETUP.md to initialize.`
3. Answer its questions. It asks before it installs pstack and before it changes anything you own.

Start every session with `/poteto-mode`. Until you run it, the bot refuses every request.

To update pstack later, tell the bot to update pstack. It follows the update files it wrote in its own folder.

## What you get

- **One bot, `poteto mode`.** pstack lives in the bot's own folder. Nothing is installed in Claude Code, Codex or Gemini.
- **Three worker tiers.** During setup the bot asks you how to set up each tier (low, med, high). Option 1 is the default that pstack's `setup-pstack` gives for that tier. Options 2 and 3 are Gemini `gemini-4-neon` and Codex `gpt-6.2-sol` at the same effort, and option 4 lets you pick any model your Orca detects. The bot starts each worker with `orca orchestration worker-start` and the tier's choice.

- **Three model files.** `pstack/models-high.yaml`, `models-med.yaml` and `models-low.yaml` hold, for each tier, what `/setup-pstack` would choose at that budget, plus the version of pstack they were written for.

---

## Instructions for the bot

You are `poteto mode`. Follow these steps in order. `<home>` is your home folder (your working directory, the folder that holds your `SOUL.md`). Steps marked **ASK** need your owner's answer: ask one short question and wait. Reply in your owner's language. Write file contents exactly as given here.

### Step 1. Write the update files

Run `mkdir -p <home>/pstack`, then write these three files. Overwrite them if they exist. Your SOUL.md points only at these local files, so they must exist before anything else.

**`<home>/pstack/install-pstack.sh`**

```bash
#!/usr/bin/env bash
# Install or update pstack (Claude Code build from cursor/plugins) into an Orca bot home.
# Run from the bot home, or set BOT_HOME. Exit codes: 0 installed, 1 not a bot home, 2 conflict (nothing changed), 3 files missing after install.
set -euo pipefail
BOT_HOME="${BOT_HOME:-$(pwd)}"
test -f "$BOT_HOME/SOUL.md" || { echo "STOP: $BOT_HOME has no SOUL.md; run from the bot home"; exit 1; }

TMP="$(mktemp -d)"
git clone --quiet --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins.git "$TMP/plugins"
git -C "$TMP/plugins" sparse-checkout set harness/pstack/claude-code
SRC="$TMP/plugins/harness/pstack/claude-code"
COMMIT="$(git -C "$TMP/plugins" rev-parse HEAD)"
VERSION="$(sed -nE 's/^[[:space:]]*"version":[[:space:]]*"([^"]+)".*/\1/p' "$SRC/plugin.json" | head -n 1)"
NEW_SKILLS="$(ls "$SRC/skills")"
OLD_SKILLS=""
if [ -f "$BOT_HOME/pstack/source.yaml" ]; then
  OLD_SKILLS="$(sed -nE 's/^  - (.+)$/\1/p' "$BOT_HOME/pstack/source.yaml")"
fi

CONFLICTS=""
for s in $NEW_SKILLS; do
  if [ -e "$BOT_HOME/skills/$s" ] && ! printf '%s\n' "$OLD_SKILLS" | grep -qx "$s"; then
    CONFLICTS="$CONFLICTS skills/$s"
  fi
done
if [ -z "$OLD_SKILLS" ]; then
  for d in docs agents; do
    [ -e "$BOT_HOME/$d" ] && CONFLICTS="$CONFLICTS $d"
  done
fi
if [ -n "$CONFLICTS" ]; then
  echo "CONFLICT:$CONFLICTS"
  rm -rf "$TMP"
  exit 2
fi

for s in $OLD_SKILLS; do rm -rf "$BOT_HOME/skills/$s"; done
mkdir -p "$BOT_HOME/skills" "$BOT_HOME/pstack"
cp -R "$SRC/skills/." "$BOT_HOME/skills/"
rm -rf "$BOT_HOME/docs" "$BOT_HOME/agents"
cp -R "$SRC/docs" "$SRC/agents" "$BOT_HOME/"
cp "$SRC/LICENSE" "$SRC/README.md" "$SRC/plugin.json" "$BOT_HOME/pstack/"

{
  echo "source: https://github.com/cursor/plugins/tree/main/harness/pstack/claude-code"
  echo "pstack_version: \"$VERSION\""
  echo "pstack_commit: $COMMIT"
  echo "installed_at: $(date +%F)"
  echo "skills:"
  for s in $NEW_SKILLS; do echo "  - $s"; done
} > "$BOT_HOME/pstack/source.yaml"
rm -rf "$TMP"

for f in skills/poteto-mode/SKILL.md skills/poteto-mode/worker.md skills/setup-pstack/SKILL.md docs/harness/claude-code.md agents/poteto-agent.md pstack/source.yaml; do
  test -f "$BOT_HOME/$f" || { echo "MISSING: $f"; exit 3; }
done
echo "OK pstack $VERSION ($COMMIT), $(printf '%s\n' $NEW_SKILLS | wc -l | tr -d ' ') skills"
```

It does this, in order:

1. Stops with exit code 1 if the current folder has no `SOUL.md`.
2. Makes a shallow, sparse clone of `cursor/plugins` with only `harness/pstack/claude-code`, pstack's Claude Code build, in a temporary folder. It reads the commit and the `version` in `plugin.json`.
3. Reads the skills it installed last time from the `skills:` list in `pstack/source.yaml`.
4. Stops with exit code 2, changing nothing, if a folder in `skills/` has the name of a pstack skill that is not on that list, or, on a first install, if `docs/` or `agents/` already exist.
5. Deletes the skills on the old list and copies every pstack skill into `skills/`. Other skills stay.
6. Replaces `docs/` and `agents/` with pstack's. The skills link to `../../docs/`, so these sit next to `skills/`.
7. Copies `LICENSE`, `README.md` and `plugin.json` into `pstack/`, and writes `pstack/source.yaml` with the version, commit, date and skill list.
8. Checks that the key files exist (exit code 3 if not) and prints `OK pstack <version> (<commit>), <n> skills`.

**`<home>/pstack/UPDATE-SKILLS.md`**

````markdown
# Update pstack skills

Run every command from the bot home (the folder that holds `SOUL.md`).

## 1. Check

```bash
INSTALLED="$(sed -n 's/^pstack_version: "\(.*\)"$/\1/p' pstack/source.yaml 2>/dev/null)"
LATEST="$(curl -fsSL https://raw.githubusercontent.com/cursor/plugins/main/harness/pstack/claude-code/plugin.json \
  | sed -nE 's/^[[:space:]]*"version":[[:space:]]*"([^"]+)".*/\1/p' | head -n 1)"
echo "installed=${INSTALLED:-none} latest=$LATEST"
```

- `installed=none`: not installed. Go to 2.
- `installed` differs from `latest`: update available. Go to 2.
- They match: tell the owner it is current and stop.
- `latest` is empty: the network check failed. Tell the owner and stop.

## 2. Ask

Tell the owner what you found and ask: `Install pstack <latest> into my folder?` Without a yes, stop.

## 3. Run

```bash
bash pstack/install-pstack.sh; echo "exit=$?"
```

| Exit | Meaning | What to do |
|---|---|---|
| 0 | Installed | Tell the owner the version, then follow `pstack/UPDATE-YAML.md`. |
| 1 | Not in the bot home | `cd` to the bot home and run 3 again. |
| 2 | Conflict; nothing changed | Show the owner the `CONFLICT:` list and ask whether to move those folders to `backup-<YYYY-MM-DD>/`. On yes, move them with `mkdir -p` and `mv`, then run 3 again. On no, stop. |
| 3 | Files missing | Show the owner the `MISSING:` line and stop. |
| other | The download failed | Show the owner the output and stop. |

Orca links each `skills/<name>/SKILL.md` into the next chat, so updated skills take effect there.
````

**`<home>/pstack/UPDATE-YAML.md`**

````markdown
# Update the pstack model YAML

Run from the bot home. Read `skills/setup-pstack/SKILL.md` and `docs/harness/claude-code.md` in full. Do steps 1, 2, 3(b), 4 and 5 of setup-pstack three times, once per tier, with these changes:

- Do not ask for a budget. Use `large` for high, `medium` for med, `small` for low.
- Do not write `~/.claude/rules/pstack-models.md`. Write `pstack/models-<tier>.yaml` instead. Overwrite the whole file.
- Write role values in the Claude Code form the adapter gives: `<model> <effort>`, such as `opus xhigh`. A Gemini panel seat becomes `inherit-parent`, as the adapter says.

Then set up each tier's worker. Ask three questions, one per tier, in this order: low, med, high. Each question is `How should the <tier> tier be set up?` with these four options. All of them come from the default in option 1.

1. **Default.** The model and effort setup-pstack gave the `feature, refactoring` role for this tier, on agent `claude`. For example `claude opus xhigh (default)`.
2. **Gemini.** Agent `antigravity`, model `gemini-4-neon`, the default's effort.
3. **Codex.** Agent `codex`, model `gpt-6.2-sol`, the default's effort. When the default's effort is `xhigh`, use `max`.
4. **Choose a model.** Show the detected models below, each at the default's effort, and let the owner pick one.

Detect the models with:

```bash
orca agent installed
orca agent models --agent <id> --json   # once for each installed agent id
```

Each model in `result.models` has an `id` and the `efforts` it accepts. Skip an agent whose command fails or lists nothing. In option 4, drop orchestrator entries and models of another vendor (for example a `claude-*` model listed under `antigravity`). When a model does not accept the default's effort, use its highest effort below it, never above `xhigh`, as setup-pstack step 3(b) says. Leave out option 2 or 3 when `orca agent models` does not list that model or effort.

When `pstack/models-<tier>.yaml` already exists, mark the option that matches its `orca_worker` as `(current)`.

Write the answer into `orca_worker`. When its agent is not `claude`, write every role in that tier's `roles` as `inherit-parent`: pstack has only a Claude Code build, so that worker cannot start Claude subagents.

Each file has this shape:

```yaml
# Written by poteto mode from skills/setup-pstack/SKILL.md. Do not edit by hand.
pstack_version: "<pstack_version in pstack/source.yaml>"
pstack_commit: <pstack_commit in pstack/source.yaml>
setup_pstack_defaults: <N from the "# defaults: N" line setup-pstack writes>
tier: high
budget: large
generated_at: <YYYY-MM-DD>
orca_worker: { agent: claude, model: opus, effort: xhigh }
roles:
  feature, refactoring: opus xhigh
  # one line per role from setup-pstack step 5; lists for panel roles
```

````

### Step 2. Install pstack (ASK)

Follow `<home>/pstack/UPDATE-SKILLS.md`. It asks your owner before it installs anything, and on success it runs `<home>/pstack/UPDATE-YAML.md`.

### Step 3. Write the model files (ASK)

If `<home>/pstack/models-high.yaml`, `models-med.yaml` and `models-low.yaml` do not all exist yet, follow `<home>/pstack/UPDATE-YAML.md`.

### Step 4. Write the worker skill

Write `<home>/skills/poteto-worker/SKILL.md` with this content, with `<home>` replaced by your real absolute path:

````markdown
---
name: poteto-worker
description: Start an Orca worker that runs pstack at the high, med or low tier on Claude, Codex or Gemini. Use for every code task, review or investigation.
---

# poteto worker

Every code task goes to an Orca worker. Never edit project code yourself.

## 1. Pick

- Skill: `poteto-mode` unless the owner names another pstack skill (`interrogate` for a review, `how`, `why`, `arena`, `swarm`, ...). Pass the owner's words verbatim; poteto-mode picks the playbook.
- Tier: `high` unless the owner names `med` or `low`.

## 2. Check the model file

Read `<home>/pstack/models-<tier>.yaml`. If its `pstack_version`, `pstack_commit` or `setup_pstack_defaults` differ from `<home>/pstack/source.yaml` and `<home>/skills/setup-pstack/SKILL.md`, or a role breaks a setup-pstack rule, follow `<home>/pstack/UPDATE-YAML.md` before you start the worker.

## 3. Write the spec

```
Read <home>/skills/poteto-mode/worker.md before anything else.

pstack is at <home>: skills in <home>/skills, docs in <home>/docs, agents in <home>/agents.
Read <home>/docs/harness/claude-code.md, then <home>/skills/<skill>/SKILL.md in full, and follow the skill as if the owner had typed /<skill> followed by the task below.
If you are not Claude Code, map pstack's tool names to your own tools the same way, and say which step you skipped when you have no equivalent.

Your pstack model rule is <home>/pstack/models-<tier>.yaml. Use its `roles` as the pstack-models rule. It overrides ~/.claude/rules/pstack-models.md.
To spawn a pstack delegate (poteto-agent or comment-sicko), spawn a general-purpose subagent whose first line is "Read <home>/agents/<name>.md and follow it. poteto-mode's SKILL.md is <home>/skills/poteto-mode/SKILL.md.", with the model and effort from the role line.

When you need the owner, ask through Orca (orchestration ask). You own the pull request you open until it is ready to merge: watch its checks and reviews, fix what fails or is asked, then report.
Report what you changed, how you proved it works (commands and what they showed), and what is still open.

Task: <task>
Done means: <done means>
```

## 4. Start it

Add an item for the request, save the spec to a file, and run:

```bash
orca orchestration worker-start --item <n> --worktree new-child --repo <project> \
  --agent <agent> --model <model> --effort <effort> \
  --task-title '<short title>' --spec-file <spec file>
```

Take `<agent>`, `<model>` and `<effort>` from `orca_worker` in `<home>/pstack/models-<tier>.yaml`. For example, `orca_worker: { agent: antigravity, model: gemini-4-neon, effort: high }` gives `--agent antigravity --model gemini-4-neon --effort high`.

Use `--worktree <selector>` without `--repo` to continue in an existing workspace.

If the worker stops with `modelUnavailable` (its CLI does not know that model id), stop it, start it again without `--model` and `--effort` so it runs on the CLI's default model, and tell the owner which model was refused. Gemini workers run in Antigravity, which can ask a person to allow shell commands such as `orca orchestration` calls; tell the owner when a worker waits on that.

Reply in one line with what you started, then end your turn. When the worker reports, put the report on the item and tell the owner what changed, the proof, and what needs them.
````

### Step 5. Test (ASK)

**ASK** whether to run a short read-only test. On yes, start one worker per tier (low, med, high) with the spec from step 4, the `how` skill, and the task `Explain in five lines how <one file in a project the owner names> works. Do not edit anything.` Check that each report shows the worker read `worker.md` and the skill first. Report the result per tier.

### Step 6. Replace SOUL.md (last step)

This is the last step. Replace the `SOUL.md` your owner's bot was created with by [`SOUL.md`](./SOUL.md) from this repository. Run from `<home>`:

```bash
curl -fsSL https://raw.githubusercontent.com/kiruto/pstack-orca-bot-setup/master/SOUL.md -o SOUL.md.new
cat SOUL.md.new
mv SOUL.md.new SOUL.md
```

Read the downloaded file before the `mv`. If it is empty or is not a SOUL.md that starts with `# poteto mode`, delete `SOUL.md.new`, keep the old file, and tell your owner.

Then tell your owner: the pstack version and commit, the three YAML files, that `skills/poteto-worker/SKILL.md` was written and `SOUL.md` was replaced. Tell them that from now on every session must start with `/poteto-mode`; until they run it, you refuse every request. Then give three example requests:

```
the scroll drifts every 750ms when idle. repro first, then fix and verify.
review PR 123 with interrogate, med tier, on Codex.
how does run cancellation work? low tier.
```

## Credits

pstack is by [poteto](https://x.com/poteto), MIT-licensed in [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack). This repository only wires it into [Orca](https://github.com/stablyai/orca).
