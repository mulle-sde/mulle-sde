# AGENTS.md


# Agent and AI information

## MANDATORY FIRST STEPS - DO THIS IMMEDIATELY

🚨 **CRITICAL: YOU MUST DO THIS AT THE START OF EVERY CHAT SESSION** 🚨

DO NOT skip these steps. DO NOT treat them as optional. DO NOT proceed with any
task until you have completed ALL of these commands in order:


### Step 1: REQUIRED

```bash
mulle-bashfunctions flags
mulle-bashfunctions toc
```

### Step 3: REQUIRED - List available commands

```bash
mulle-sde commands
```


## MANDATORY BEFORE DOING YOU FIRST CODING EDITS

🚨 **YOU MUST HAVE RUN THIS COMMAND BEFORE WRITING OR MODIFYING ANY CODE** 🚨

```bash
value="$(mulle-sde env get PROJECT_DIALECT)"
value="${value:-$(mulle-sde env get PROJECT_LANGUAGE)}"
mulle-sde howto show --keyword styleguide --keyword "${value}"
```

This gets the style information for the project. It is NOT optional.


## WHEN A BUILD, RUN OR TEST LOOKS STALE

Run `mulle-sde verify` first (or `mulle-sde test verify` in a test project).

It compares the built product with the project's sources and reports `STALE`,
`MISSING` or `UPTODATE` without changing anything. Only then decide whether to
`recraft` or clean. Do not inspect `dependency/`, `stash/`, `kitchen/` or other
build internals to diagnose staleness, and do not use `mulle-sde dependency-dir`
for it.
