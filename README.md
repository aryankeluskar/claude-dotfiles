# claude-dotfiles

Portable agent configuration synced across machines: Claude Code settings and
hooks, plus a shared skills tree that Claude Code, OpenAI Codex, and Cursor can
all consume. Clone it on any new machine, run one script, and you have the same
setup. The GitHub repo name is still `claude-dotfiles`.

Only curated, portable config lives here — **never** credentials, history, or
session state (see [What is NOT synced](#what-is-not-synced)).

## Layout

```
claude-dotfiles/
├── claude/
│   ├── settings.json              # Claude Code settings + hook wiring
│   ├── hooks/                     # assume_yes_stop.py, save-last-response.sh
│   ├── statusline.py
│   └── gateguard-gitaware.patch   # applied by apply.sh onto the ecc plugin
├── agents/skills/                 # canonical skills (one copy in the repo)
│   ├── fetch-paper/
│   ├── find-skills/
│   ├── humanizer/
│   ├── make-interfaces-feel-better/
│   └── stop-slop/
├── apply.sh                       # repo -> live, backs up Claude overwrites
├── pull.sh                        # git pull; re-apply only if upstream changed
├── push.sh                        # live -> repo, commit, push (curated skills only)
└── .gitignore                     # backstop so secrets/state can never be committed
```

`agents/skills/` is the single in-repo copy. `apply.sh` installs that tree into
`~/.agents/skills/` (the shared user-level skills dir) and then symlinks each
skill into the per-tool dirs that actually differ:

| Tool | Live skill path | When apply.sh touches it |
| --- | --- | --- |
| Shared / Codex (current) | `~/.agents/skills/<name>/` | Always. Official Codex user-level path is `$HOME/.agents/skills`. Cursor also reads this dir. |
| Claude Code | `~/.claude/skills/<name>` → `../../.agents/skills/<name>` | Always (Claude config is always installed). |
| Cursor | `~/.cursor/skills/<name>` → `../../.agents/skills/<name>` | Only if `~/.cursor` already exists. Creates `~/.cursor/skills` in that case. |
| Codex (legacy) | `~/.codex/skills/<name>` → `../../.agents/skills/<name>` | Only if `~/.codex` already exists. Creates `~/.codex/skills` in that case. Older Codex and `$skill-installer` still use `$CODEX_HOME/skills`. |

If Cursor or Codex is not installed, that tool's extra glue is skipped; the rest
of apply still succeeds. Missing skill dirs are created with `mkdir -p` only
when that tool's config root already exists (or, for Claude, always). Extra
skills already sitting in any of those live dirs are left alone.

## Set up on a new machine

```bash
git clone https://github.com/aryankeluskar/claude-dotfiles.git ~/dotfiles-claude
~/dotfiles-claude/apply.sh      # installs into ~/.claude and ~/.agents
                                # plus ~/.cursor/skills and ~/.codex/skills if present
```

Clone path is `~/dotfiles-claude` — do not rename it. The Claude `SessionStart`
hook calls `~/dotfiles-claude/pull.sh`.

Then **restart Claude Code** (and Cursor / Codex if you use them) so settings
and skills load.

Requirements:

- **python3** on PATH — the Stop hook runs on it. On macOS: `command -v python3`,
  and if missing, `xcode-select --install` (or `brew install python`).
- **git**. Paths use `$HOME`, so the same `settings.json` works on Linux
  (`/home/<you>`) and macOS (`/Users/<you>`).

### Claude Code

`apply.sh` copies `claude/settings.json`, hooks, and `statusline.py` into
`~/.claude`, reapplies the GateGuard git-repo airbag patch when the ecc plugin
is present, rsyncs the five skills into `~/.agents/skills/`, and recreates
`~/.claude/skills/<name>` symlinks. Restart Claude Code so the new
`settings.json` and hooks load.

### Codex

Current Codex CLI / app user-level skills are `$HOME/.agents/skills` — that is
the canonical live copy this repo installs. `apply.sh` also symlinks the same
five skills into `~/.codex/skills/` when `~/.codex` exists, so older Codex and
`$skill-installer` still see them. Codex follows those symlinks. Restart Codex
(or wait for its live skill scan) after apply.

Skills themselves use `SKILL.md` (Agent Skills spec). `humanizer` also ships
`AGENTS.md` for agents working inside that skill folder.

### Cursor

Cursor loads user-level skills from `~/.agents/skills/` and `~/.cursor/skills/`
on the local machine (and, for compatibility, `~/.claude/skills/` and
`~/.codex/skills/`). `apply.sh` links the five repo skills into
`~/.cursor/skills/` when `~/.cursor` exists. Restart Cursor after apply.
Cloud Agents / remote workers do not receive these user-level dirs; use project
skills in a repo for those.

### Handoff prompt (paste into a fresh Claude Code)

```
Set up my synced Claude Code config on this machine from my dotfiles repo.

1. Clone it (settings.json, my Stop/UserPromptSubmit/SessionStart hooks, custom skills):
   git clone https://github.com/aryankeluskar/claude-dotfiles.git ~/dotfiles-claude
2. Install it (copies into ~/.claude and ~/.agents, recreates skill symlinks, links
   Cursor/Codex skill dirs if those tools are installed, backs up anything it overwrites):
   ~/dotfiles-claude/apply.sh
3. The hook needs python3 — check `command -v python3`; if missing, install it
   (macOS: `xcode-select --install` or `brew install python`).
4. Verify and report anything that fails:
   - ~/.claude/settings.json is valid JSON with hooks for Stop, UserPromptSubmit, SessionStart
   - Stop hook fires only in bypass mode: piping '{"permission_mode":"bypassPermissions"}'
     into `python3 ~/.claude/hooks/assume_yes_stop.py` prints JSON with "decision":"block";
     piping '{"permission_mode":"default"}' prints nothing
   - `ls -l ~/.claude/skills/` shows symlinks resolving into ~/.agents/skills/
   - SessionStart hook runs ~/dotfiles-claude/pull.sh (auto-pulls config each launch)
5. Restart Claude Code so the new settings + hooks load.

Going forward: after editing config on any machine I run ~/dotfiles-claude/push.sh;
this machine auto-pulls on next launch. Only install what's in the repo — never copy
credentials or session files.
```

## Day-to-day sync

- **After editing config** on any machine: `~/dotfiles-claude/push.sh` (captures live
  Claude settings/hooks/statusline, plus live edits to the **five repo skills**
  under `~/.agents/skills/`, then commits and pushes). Extra skills that live
  only in `~/.agents/skills` are not copied into this public repo.
- **Other machines** auto-pull on the next Claude Code launch (via the `SessionStart`
  hook), or pull on demand: `~/dotfiles-claude/pull.sh`.

Pull is automatic; **push stays manual** so half-finished edits don't propagate.

## How the hooks work

All hooks are wired in `claude/settings.json` and only do anything in
**bypass-permissions mode** (they're no-ops in default/plan/acceptEdits/dontAsk).

- **`Stop` → `assume_yes_stop.py`** — at turn-end, injects a standing instruction:
  keep doing in-scope work, no slop (no manufactured docs/recaps), and — since the
  user is usually AFK — reach them via `PushNotification` / `AskUserQuestion` (both go
  to the phone) on decisions, completion, or blockers. By default it nudges **once**
  per turn, then lets the turn end (notify-on-completion, no empty-round grinding).
- **`UserPromptSubmit` → `assume_yes_stop.py --reset`** — clears the per-turn round
  counter at the start of each turn, restoring the full round budget.
- **`SessionStart`** — runs `pull.sh` in the background to auto-pull the latest config.
  Safe no-op if the repo isn't cloned or has no remote.

### Tuning

The Stop hook's round budget is set by `ASSUME_YES_MAX_ROUNDS` (default `1`):

```bash
export ASSUME_YES_MAX_ROUNDS=3   # force up to 3 "keep going" rounds per turn
```

The round counter is a single global file (`~/.claude/.stop-hook-rounds/rounds`), so
the cap holds even if the session id rotates mid-run.

## What is NOT synced

Secrets and per-machine state never leave the machine and are blocked by `.gitignore`:
`.credentials.json`, `.git-credentials`, `.netrc`, `.env`, `auth.json`,
`history.jsonl`, `projects/`, `sessions/`, `session-env/`, `todos/`, `tasks/`,
`transcripts/`, `plans/`, caches, `statsig/`, `telemetry/`, `debug/`, and
`*-cache.json`. MCP auth and other machine secrets stay local.

This repo also does **not** sync:

- The rest of `~/.agents/skills` (hundreds of extra live skills). `push.sh` only
  updates the five skill directories already in this repo.
- Cursor user settings, Codex `config.toml` / `auth.json`, plugins, or subagent defs.
- Credentials, history, or session files from any agent.

This repo is public, so it intentionally contains no secrets. If you ever add
machine-specific or sensitive config, make the repo private first.
