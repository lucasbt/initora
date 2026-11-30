# AGENTS.md — initora project page

This is the `gh-pages` branch: the static site published at
<https://lucasbt.github.io/initora/>. It holds no toolkit code.

**Full guide:** `.agents/pages.md` on `main`
(`git show origin/main:.agents/pages.md`). Read it before editing.

Essentials:

- Branch from `origin/gh-pages` and open the pull request into `gh-pages`.
  Merging publishes the site. No workflows, version bump, or release run here.
- Plain HTML and CSS, no build step. Edit `index.html`, `styles.css`, and `i18n.js`
  (translations).
- The code on `main` is the source of truth; describe only what it does.
- Every `data-i18n` key exists in both `en` and `pt`, and the HTML default text
  is identical to the `en` entry.
- When `styles.css` or `i18n.js` changes, increment its `?v=N` in `index.html`.
- Icons are inline Font Awesome Free SVGs (class `icon`); do not add an icon
  library or CDN.
- Preview with `python3 -m http.server 8000`.
- This file is excluded from the published site in `_config.yml`.
