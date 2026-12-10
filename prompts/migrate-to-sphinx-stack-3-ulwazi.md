---
name: migrate-to-sphinx-stack-3-ulwazi
description: Kickoff prompt for migrating canonical/robotics_documentation to Sphinx Stack 3.0 and the Ulwazi theme.
run-from: the workspace folder that holds robotics_documentation/, sphinx-stack/ and the saved reference pages
---

Migrate the Ubuntu Robotics documentation from the Canonical Sphinx theme to Sphinx Stack 3.0 and its new default theme, Ulwazi.

## Why

The canonical-sphinx theme is deprecated. Its development stops at the end of the 27.04 cycle, and Sphinx Stack 3.0 is the first template release built on Ulwazi. Teams are expected to switch during 27.04.

## The repository

`robotics_documentation/` is a clone of canonical/robotics_documentation. What matters for this task:

- It was last synced with the Sphinx Stack 2.0 template and uses `canonical-sphinx~=0.6`.
- The docs are about 100 pages under `docs/`, in both MyST Markdown and reStructuredText.
- Read the Docs builds with `fail_on_warning: true`, so a single Sphinx warning fails the build.
- Intentional differences from the template are recorded in `patches/`. One exists today, for the pymarkdown lint rules.
- `docs/conf.py` flags a second divergence in a comment (redirects stay on sphinx-reredirects with an inline mapping), but it has no patch yet.
- `docs/_templates/` overrides the current theme's header and footer, and `docs/_static/` carries a local cookie banner. Both were written for the old theme, so check each against what Ulwazi provides.
- Published URLs and existing redirects must keep working.

## References, all saved locally

Work from these and do not fetch them from the web. The only network use should be installing dependencies.

- `robotics_documentation/.agents/skills/documentation-migration/SKILL.md`: the migration skill. Read it first. Follow its workflow, its `patches/` pattern and its scope rules.
- `sphinx-stack/`: a clone of canonical/sphinx-stack at the 3.0 release. It is the source for every template-owned file, and its `docs/` folder holds the 3.0 release notes and update guide. Record the commit you copy from (`git -C sphinx-stack rev-parse HEAD`) in the commit message.
- `Configure the Ulwazi theme — Sphinx Stack documentation.html`: the step-by-step guide for the `conf.py` and `requirements.txt` changes.
- `Welcome to the Ulwazi theme preview — The Ulwazi theme sample documentation.html`: the Ulwazi sample page. Open it only to check how an element should render.
- `Deprecating the Canonical Sphinx theme - Announcements - Canonical Discourse.pdf`: the announcement summarised under "Why". You do not need to open it.

## Before you start

Check that every reference above exists. If one is missing, stop and tell me which. Do not replace it with a web fetch or with what you remember, because the point of the saved copies is that everyone works from the same version.

Read the skill and the configuration guide in full before changing anything. Open the other references only when a step needs them.

## Accuracy

Ulwazi is new, so do not rely on memory for its options. Take every setting name, extension name and directive from the guide, the release notes or the template's own `conf.py`. If those sources disagree, or the repo does something they do not cover, ask me.

Keep template-owned files identical to the template. When you find a difference that is not recorded in `patches/`, do not keep or drop it silently. Collect all such differences and ask me about them once, in a single list. Reapply patches only at the end, after I approve.

## Scope

In scope: syncing template-owned files, switching the theme, and the content changes the 3.0 release notes require. Out of scope: rewording pages, restructuring the docs, and dependency changes beyond what the template sets. If you spot something worth fixing outside this scope, list it in your report instead of fixing it.

Work on a fresh branch from `main` in a git worktree, as the readme's maintainer workflow describes. Keep the template sync, the content changes, the configuration changes and the `patches/` updates in separate commits.

## Done

- `make clean-doc`, `make html`, `make lint-md`, `make spelling` and `make linkcheck` pass in `docs/`, and the build has no warnings.
- Every remaining difference from the template has a patch, and `git apply patches/*.patch` applies cleanly to the pristine template files.
- The built pages render correctly: the banner, the footer, the sidebar navigation, and one example of each directive type the docs use.

Do not push or open a pull request. Stop after local validation and report. The skill's CI steps apply after I review.

## Context and token use

- Treat the branch as the record of progress. Commit each finished step with a message that says what was decided and why, so the work can resume from `git log` after a context reset or in a new session.
- If you can delegate to subagents, use them for sweeps across many pages, and ask for a list of `file:line` matches back, not file contents.
- Keep logs and scratch files outside the repository so they cannot end up in a commit.
- Compare the repo against the template with `diff -rq` over the template-owned paths, then open only the files that differ.
- The saved HTML pages are mostly markup. Strip the tags and read the text, or grep for the setting you need.
- Do not open generated or vendored files such as `docs/_build/`, `cookie-banner.css` or `bundle.js`. Compare them by checksum.
- Find affected pages with grep across `docs/` instead of reading pages one by one.
- Send build and lint output to a log file and read only the warnings, the errors and the last lines.

## Report

- The commits you made, with one line each.
- Each divergence kept, with its patch file, and each one removed.
- The checks you ran and their results, including any that failed.
- Anything you left out of scope, and open questions for me.
