# design-control-loop

Adapted from HumanLayer's [`design-control-loop`](https://github.com/humanlayer/skills/tree/main/plugins/design-control-loop) skill.

Source revision: `39fb32786ae7a7cd864cf2c237148c38b1e4db07`.

The skill is bundled with Pi, Codex, and Claude Code. During the design interview, choose the CLI that will apply the change: Pi is the default, and Codex and Claude Code are alternatives. The design agent and actuator can be different. The chosen CLI runs locally and in CI, for both recurring runs and `/iterate` feedback; the workflow handles Git publishing.

The original work is MIT-licensed; see `LICENSE`.
