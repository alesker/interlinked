# Interlinked

![](https://static.wikia.nocookie.net/bladerunner/images/2/24/BR2049_baseline_test.jpg)

## Within cells interlinked

This provides shared AI-agent capabilities and harness configuration.

`baseline` [GNU Stow](https://www.gnu.org/software/stow/) module links shared [agents](agents/), [skills](skills/), and [templates](templates/) under `~/.agents/`
and installs [OpenCode](https://github.com/anomalyco/opencode) configuration under `~/.config/opencode/`.

```sh
mkdir -p ~/.agents/skills ~/.config/opencode
stow baseline
```

Create both directories before running Stow.
This keeps third-party skills and local OpenCode files outside the checkout.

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

The [`skills/`](skills/) directory contains the skills installed by the `baseline` Stow module.
To install skills without Stow, use GitHub CLI:

```sh
gh skill install alesker/interlinked --all
```
or
```sh
gh skill install alesker/interlinked <skill-name>
```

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

### Linking Claude Code

After installing `baseline`, link the shared instructions, agents, and skills
into Claude Code:

```sh
./interlink.sh claude
```

Use `./interlink.sh --check claude` to check the links.


## Within cells interlinked

> *What a day, hmmm?*

![](https://static.wikia.nocookie.net/bladerunner/images/7/7d/Joi_and_K.jpg)
