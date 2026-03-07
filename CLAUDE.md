# CLAUDE.md

This file provides guidance for AI assistants working on this repository.

## Repository Overview

This is a **GitHub profile repository** (`hustlepatiently/hustlepatiently`). GitHub treats a repository with the same name as the account as a special repository — its `README.md` is automatically displayed on the user's GitHub profile page at `github.com/hustlepatiently`.

## Repository Structure

```
hustlepatiently/
└── README.md    # GitHub profile page content (rendered on profile)
```

That's it. There is no application code, no dependencies, no build system, and no tests.

## Purpose

The sole purpose of this repository is to manage the content displayed on the GitHub profile page. Changes to `README.md` are immediately reflected on the public profile.

## Development Workflow

### Making Changes

1. Edit `README.md` directly — it is the only file that matters.
2. Commit and push to the default branch (`master` or `main`) for changes to appear on the profile.

```bash
git add README.md
git commit -m "Update profile README"
git push origin master
```

### Previewing Changes

GitHub renders the README using standard GitHub Flavored Markdown (GFM). You can preview locally using any Markdown renderer, or use the GitHub web editor's Preview tab.

## Content Conventions

- The file uses **GitHub Flavored Markdown (GFM)**.
- Emoji shortcodes (e.g., `👋`, `🌱`) are supported and render on GitHub.
- HTML comments (`<!-- ... -->`) are supported and will not be visible on the rendered profile.
- There are no linting rules or formatting requirements — keep it readable.

## What AI Assistants Should Know

- **No code to run**: There are no build steps, test commands, or scripts.
- **No dependencies to install**: Nothing to `npm install`, `pip install`, etc.
- **Single file**: All work happens in `README.md`.
- **Markdown only**: Changes should be valid Markdown.
- **Profile visibility**: Content in `README.md` is publicly visible on the GitHub profile page.

## Branch Information

- `master` — default branch; content here appears on the live GitHub profile.
- Feature branches (e.g., `claude/...`) are used for drafting changes before merging to `master`.
