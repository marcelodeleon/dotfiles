# Implement Plan extension

Run `/implement-plan` in the repository that should receive the implementation.

The command:

1. scans `~/projects/plans` recursively for Markdown files with `**Status:**` metadata;
2. opens a fuzzy-search picker;
3. reports `Implemented: <title>` without starting a model turn when status is `Completed`;
4. otherwise creates a fresh Pi session in the current working directory and immediately asks it to implement the selected plan;
5. instructs the implementation session to mark the plan `Completed` only after implementation and validation succeed.

Use `/implement-plan <query>` to open the picker with an initial fuzzy query.

Set `PI_PLANS_ROOT` to override the plans directory.

The current Pi working directory is intentionally the target repository. Repository metadata is therefore not required in plan files.
