# OpenCode context management

This directory contains a project-level OpenCode configuration for long-running
robotics work that combines source changes, large build logs, remote systems,
physical hardware, and recorded demonstrations.

## Files

- `opencode.jsonc` configures native compaction, bounded tool output, fixed
  model assignments, plugins, and ignored build/recording artifacts.
- `dcp.jsonc` configures Dynamic Context Pruning before native compaction is
  required.
- `context-rules.md` defines the information that must survive compaction and
  agent handoffs.

## Install

Copy the main configuration to the project root and the DCP configuration to
the project's `.opencode` directory:

```bash
cp configs/opencode/opencode.jsonc ./opencode.jsonc
mkdir -p .opencode
cp configs/opencode/dcp.jsonc .opencode/dcp.jsonc
```

The `instructions` path in `opencode.jsonc` assumes
`configs/opencode/context-rules.md` remains in the repository.

The configured model IDs are intentionally fixed by role. Confirm that all
three are available from the configured providers before starting a session:

- `anthropic/claude-haiku-5-5` for focused exploration and compaction;
- `anthropic/claude-sonnet-5-5` for implementation and routine validation;
- `openai/gpt-6.1-sol` for isolated complex EtherCAT and confinement
  debugging.

This keeps routine work on lower-cost models and reserves the strongest model
for failures that need deeper cross-component reasoning. It also avoids
unplanned model switching that can discard reusable prompt-cache prefixes.

## Telemetry

The OpenTelemetry plugin reports model selection, input/output/reasoning/cache
tokens, cost, retries, tool duration, and session totals. It remains inactive
until telemetry and a trusted local collector are configured, for example:

```bash
export OPENCODE_ENABLE_TELEMETRY=1
export OPENCODE_OTLP_ENDPOINT=http://127.0.0.1:4318
export OPENCODE_OTLP_PROTOCOL=http/protobuf
```

Do not set `OPENCODE_CAPTURE_PROMPT_IN_LOGS` or
`OPENCODE_CAPTURE_MODEL_CONTEXT`. They can export source code, system
instructions, command output, or other sensitive context.

## Cost and context behavior

- DCP starts nudging focused compression before the session reaches native
  compaction.
- Native compaction runs in the background at 80% context utilization and
  retains approximately 20,000 recent tokens.
- Repeated reads, duplicate commands, and old failed-tool inputs are pruned.
- Large tool output is capped; full logs remain in scratch files and only
  relevant excerpts enter model context.
- Milestone checkpoints retain the exact hardware, snap, branch, validation,
  blocker, and next-action state needed to resume safely.

Review measured cache reuse and total cost alongside delivered outcomes. A
cheaper model is not necessarily cheaper for a turn if switching to it loses a
large cached prefix.
