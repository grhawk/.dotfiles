# Changelog

All notable changes to this repository are documented here.

## Unreleased

- Add an `n8n-cli` wrapper for running the n8n CLI with npx.
- Open Hermes instead of Codex from the notes shell helper.
- Add Hermes shell completion and Herdr-aware launch helpers.
- Improve Hammerspoon quiet-hours scheduling and set its end time to 07:30.
- Add shell setup for GitLab authentication and Rust, update the Codex vault
  helper, configure the PlatformIO path, and add a Ruff command wrapper.
- Add the `sshh` tmux-backed SSH wrapper and an `octopi` host; remove the old
  `bin/ssh` symlink and GitLab SSH host entry.
- Add the `git_split` commit-splitting helper and its upstream submodule.
- Show commit hashes in the `lg` Git log alias.
- Add `otelcol-local` for running the OpenTelemetry Collector with local
  configuration files.
