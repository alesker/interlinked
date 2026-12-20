# Interlinked

![](https://static.wikia.nocookie.net/bladerunner/images/2/24/BR2049_baseline_test.jpg)

## Within cells interlinked

This provides shared AI-agent capabilities and harness configuration.

[GNU Stow](https://www.gnu.org/software/stow/) installs the configuration modules:

- `agents/` supplies shared, harness-independent capabilities under `~/.agents/`
- `opencode/` supplies [OpenCode](https://github.com/anomalyco/opencode) configuration under `~/.config/opencode/`.

```sh
md ~/.agents/skills ~/.config/opencode
stow agents opencode
./interlink.sh opencode
```

Create both directories before running Stow. This keeps `~/.agents/skills` open to third-party skills and keeps the OpenCode agent link outside the checkout.

If `~/.config/opencode/cli.json` already exists as a regular file, move it aside before running Stow so it can link the shared copy.


## Within cells interlinked

### Agents

#### Primary agents
- Rubber-Duck :duck:
- Plan <sup>[Built-in]</sup>
- Build <sup>[Built-in]</sup>
- Review 
- `Outcome-Verifier` :ghost:
- `Pair-Programmer` :ghost:

#### Sub-agents
- general <sup>[Built-in]</sup>
- explore <sup>[Built-in]</sup>
- prompt-editor
- spell-scribe :ghost:
- tech-skill-smith

## Within cells interlinked

### Skills

- technical-research
- bug-triage
- technical-implementation
- change-inspection
- github-ops
- pr-feedback-triage
- initial-release
- obsidian
- `go-code`
- `go-specs-code`
- `shell-code`

#### Third-party skills

Third-party skills are declared in [`skills.json`](skills.json) and are installed with `gh skill install` (using `gh skill bundle` alias).

`gh skill bundle` alias requires `gh`, Bash, and `jq`.

Import it:

```sh
gh alias import .gh/aliases.yml
```

Use it:

```sh
gh skill bundle --file skills.json --dir "$HOME/.agents/skills"
```

## Within cells interlinked

### Commands

- onboard-agents

## Within cells interlinked

### MCP Tools

- linear

## Within cells interlinked

### Plugins

- shell-env <sup>[Local]</sup>
- spell-library <sup>[Local]</sup>

## Within cells interlinked

### Linking harnesses

Run `interlink.sh` with one or more harness names to link stuff that each harness doesn't already support from `~/.agents/`.


## Within cells interlinked

> *What a day, hmmm?*

![](https://static.wikia.nocookie.net/bladerunner/images/7/7d/Joi_and_K.jpg)
