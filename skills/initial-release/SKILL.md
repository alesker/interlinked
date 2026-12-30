---
name: initial-release
description: Prepare a feature-ready local project for its first 0.1.0 release. Use to organize Git history, verify the release, and leave a tagged repository ready to push.
---

# Initial release

Use when the user considers the project feature-ready and wants to prepare its first release.

## Boundaries

- Follow the repository's instructions and the global Git authorization rules. Ask before any required local Git action the user has not authorized, such as initialization, staging and committing, or tagging.
- Stop at local readiness. Leave remote configuration, pushing, hosted releases, and package publication to a separate request.

## Workflow

1. **Inspect the project**
   - Identify the intended project root, build and package tools, version source, supported runtime, and distribution method from the project. Ask about missing repository or package coordinates only when they are needed for accurate setup instructions.
   - Check the Git root, branch, index, history, remotes, and tags. Account for existing work and Git operations in progress. Ask before initializing inside a parent repository. If unrelated work would prevent a clean release, use a separately authorized checkout for the release or stop for a decision.
   - Inspect candidate files and outgoing history for credentials and private data. Exclude local configuration and generated files the project does not ship. Report sensitive findings by path without exposing their contents; treat exposure in outgoing history as a release blocker.

2. **Prepare the project for distribution**
   - Make the README useful to a new consumer: describe the project, state requirements, and link to normal installation and usage. Document the intended remote or package source when known, without claiming it is already published.
   - Ensure builds and installs do not depend on sibling checkouts or ignored local files. Keep release dependencies, manifests, lockfiles, and ignore rules consistent with the ecosystem and the project's existing conventions.

3. **Set the initial version**
   - Use `0.1.0` unless the user specifies another version. Update the project's existing version source and any metadata derived from it that the ecosystem requires. If the project derives its version from tags, the tag is sufficient.
   - Keep runtime requirements and dependency versions separate from the release version. Use the existing package or release tooling in a metadata-only mode. Check lifecycle scripts and disable automatic commits, tags, or publication.
   - Determine the tag name before creating release commits. Default to `v0.1.0` for version `0.1.0`; follow the ecosystem's spelling when it requires another form. Report any existing tag that conflicts with the intended release.

4. **Create coherent local history**
   - Initialize Git only if needed. In a repository with no history, start with a minimal `Initial commit` containing the project introduction and repository housekeeping. Preserve existing history and add needed release commits on the intended branch.
   - Use the user's established commit-message style. Commit one independently useful deliverable at a time, including the code, tests, docs, and dependency metadata it needs. Keep coupled changes together when separating them would leave a broken intermediate commit.
   - Stage explicit paths or hunks and inspect the staged diff before committing. Check each deliverable on its own. If later or unrelated work is present, verify a snapshot containing only that commit's intended content and its predecessors. Do not build that snapshot from an index containing unrelated work. If working in a separate checkout, confirm the original index and working files are unchanged.

5. **Verify and tag**
   - Run the project's applicable build, test, formatting, and static checks. Verify the normal consumer entry point from the release content when practical. If a required check fails or another release blocker remains, report it and stop before tagging.
   - Confirm the intended commit includes the full release and the release checkout is clean. If the tag does not exist, create an annotated tag on that commit. Reuse an existing tag only if it is annotated and resolves to the verified commit. Report conflicts without replacing or moving a tag.
   - Check that the tag resolves to the intended commit and the release checkout is still clean.

## Output

Report the branch and final commit, the commits created in order, the tag and its target, and which checks passed, failed, or could not run. State whether the repository is ready to push or identify the remaining blockers.
