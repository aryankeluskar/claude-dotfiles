---
name: fetch-paper
description: Save an arXiv paper on disk as LaTeX, a PDF, and the paper's own GitHub repos so an agent can read them. Use when the user pastes an arXiv link or asks to fetch a paper into refs or papers.
---

# Fetch paper

Run from the project directory the user is working in. `refs/` and `papers/` are created there.

A bare id or a title is the same task once you have an abstract URL. For a title, use the paper whose abstract-page title is that title. If more than one paper has it, ask which id.

## Done

Stop only when every item below is true. If one is not, fix it and check again.

- `papers/<Title> - <id>.pdf` exists and begins with `%PDF`. Example: `FlowPlace - Flow Matching for Chip Placement - 2604.23658.pdf`.
- `refs/<Title>/` contains the LaTeX. Image and vector figures are still there, including pdf and eps figures. Fonts and video are not.
- Each GitHub repo the paper is releasing sits at `refs/<Title>/<repo>/` with no `.git`. Repos the paper only cites are absent.
- `<Title>` is the `citation_title` on the abstract page. Write `:` as ` - ` and `/` as `-`. `<id>` has no `vN` suffix. A slash in an old id becomes a hyphen so the PDF stays one file.

## Get it

The id is the one in the link: `2407.12282` from `https://arxiv.org/abs/2407.12282v2`. Download the version in the link. Name the files with the bare id.

1. Fetch `https://arxiv.org/abs/<id>` and read `citation_title`. `export.arxiv.org` returns 403. Use the LaTeX `\title` only when the abstract page has no title.
2. Save `https://arxiv.org/pdf/<id>` to the papers path.
3. Save `https://arxiv.org/src/<id>`. It is a gzipped tar. Extract it into `refs/<Title>/`. If it is not a tar, it is one gzipped file. Decompress that into the same folder. Delete fonts and video (`ttf` `otf` `woff` `woff2` `eot` `tfm` `pfb` `pfm` `afm` `vf` `gif` `mp4` `mov` `avi` `webm` `mkv`). Leave png, jpg, pdf, eps, and svg.
4. Read the `.tex` files and the abstract page. `git clone --depth 1` each repo the paper is releasing as its code, data, or benchmark. A GitHub link in the author block, including a badge whose text is GitHub, is that repo. Leave a link that is just someone else's library. Delete `.git` after the clone. If that directory name is already part of the source, use `<repo>-code`. If you cloned the wrong repo, delete it and clone the right one. If a clone is large because of data the user did not ask for, delete those directories and say what you removed.
