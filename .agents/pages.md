# Project page (GitHub Pages)

The public page is <https://lucasbt.github.io/initora/>. GitHub Pages serves the
root of the `gh-pages` branch, so merging into that branch publishes the site.

`gh-pages` shares no files with `main`:

| File | Purpose |
| :--- | :--- |
| `index.html` | The page markup and its interaction scripts |
| `i18n.js` | EN/PT dictionary and language switching |
| `styles.css` | Dark purple theme and responsive rules |
| `assets/` | Logos, icons, favicon (separate copies from `main`) |
| `_config.yml` | `theme: null`; excludes `AGENTS.md` from the site |
| `AGENTS.md` | Short pointer to this guide |

## Scope

One static page that tells a visitor what initora does today. The code on `main`
is the source of truth; the README is a secondary reference.

| Section (`id`) | Content | Check against |
| :--- | :--- | :--- |
| hero, `features` | Summary cards | All modules |
| `requirements` | Fedora version, hardware, GPUs, Secure Boot | `AGENTS.md`, `modules/00-system.sh` |
| `install` | Bootstrap commands and first steps | `bootstrap.sh` |
| `modules` | One expandable block per module | `modules/*.sh`, `.agents/modules.md` |
| `apps` | Highlights by category, with the install source | `modules/10-packages.sh`, `modules/20-dev-tools.sh`, `data/*.list` |
| `cli` | Commands, module selection, exit codes | `_cmd_help` in `initora` |
| `config` | `INSTALL_*` switches and data lists | `initora-default.config`, `data/` |
| `safety` | Guarantees and caveats | `.agents/known-issues.md`, modules |
| `contributing` | Branch and pull request flow | `CONTRIBUTING.md` |

## When to update

Update the page when a change on `main` alters something it states: a module's
behavior, an installed tool or its source, a command or option, a switch or its
default, a requirement, or the contribution flow. Pure refactors, CI changes, and
internal documentation do not need a page update.

## Content rules

- State only what the code does. Open the installer function before naming a tool
  or its source (RPM, Flatpak, AppImage, tarball, official installer); a file
  header comment is not enough.
- Mark conditional and optional behavior as such (NVIDIA only when detected,
  wallpapers ask first and default to no).
- Disclose caveats that affect the user (reboots, manual steps, what
  `uninstall` leaves behind). The DNF `gpgcheck` setting is left off the page by
  maintainer decision.
- Do not write the version number or counts that change often, such as the number
  of packages. Link to the releases page and `data/` instead.
  The one exception is the footer's "Latest" version: it is not written in the
  HTML but read at page load from the GitHub releases API (cached in
  `sessionStorage`, hidden on failure), so it cannot go stale.
- The `apps` section lists highlights, not every package.

## Markup, translations, and style

- Plain HTML, CSS, and inline JavaScript. No build step, framework, or new
  external dependency (Google Fonts is the only one; see
  [Fonts, icons, and wordmark](#fonts-icons-and-wordmark)).
- Translatable text carries `data-i18n="section.key"`. Every key exists in both
  `translations.en` and `translations.pt` in `i18n.js`; remove unused keys. `meta.title` and
  `common.copied` are also read by the scripts.
- The HTML default text is English and identical to the `en` entry.
- `applyTranslations` replaces `innerHTML`: keep nested markup such as `<code>`
  inside both entries, and never put `data-i18n` on an element that contains
  another one.
- Next to an icon, the key goes on a `<span>` that holds only the text, so a
  language switch keeps the icon.
- Commands, package names, and product names are not translated.
- Use `.alt` for sections with the secondary background. Reuse `.feature-card`,
  `.doc-card`, `.guidelines-list`, `.code-block`, and `.badge` before adding
  classes.
- After changing `styles.css` or `i18n.js`, increment its `?v=N` in
  `index.html`.

## Fonts, icons, and wordmark

| Use | Font |
| :--- | :--- |
| Text and headings (`--font-sans`) | Plus Jakarta Sans |
| Code (`--font-mono`) | JetBrains Mono |
| Header wordmark (`.logo-word`) only | Sora 700, requested with `text=initora` |

- The wordmark is `<span class="logo-word">init<span>ora</span></span>`:
  lowercase, with "ora" in the violet-to-pink gradient. Sora is downloaded for
  those letters only, so it cannot be used for other text.
- Icons are inline [Font Awesome Free](https://fontawesome.com) SVGs with
  `class="icon"` and `aria-hidden="true"`, credited by a comment in the header
  (CC BY 4.0). No emojis, icon library, or CDN. An icon-only link needs an
  `aria-label`.
- A section title is `<h3><svg class="icon">…</svg><span data-i18n="…">…</span></h3>`
  and uses the same icon as its menu item. Sections without a menu item pick
  their own.
- Feature cards put the icon inside `.feature-icon`.

## Layout

- Closed module blocks share one height: `.module-item summary p` reserves two
  lines. Keep each summary description within two lines in both languages.
- Check the menu after adding or renaming an item: it fits one row on wide
  screens, wraps to a second row below the CSS breakpoint, and scrolls sideways
  on phones.

## Publishing

Page changes use their own pull request, separate from the `main` one:

```bash
git fetch origin
git worktree add -b docs/page-<topic> ../initora-pages origin/gh-pages
cd ../initora-pages
# edit, validate, commit (docs: ...)
git push -u origin docs/page-<topic>
gh pr create --base gh-pages
```

No workflow, version bump, or release runs for `gh-pages`, so the local checks
below are the only validation. After the merge, confirm the build and remove the
worktree:

```bash
gh api repos/lucasbt/initora/pages/builds/latest --jq '.status'   # built
git worktree remove ../initora-pages
```

## Validation

```bash
python3 -m http.server 8000      # from the gh-pages worktree
```

Open <http://localhost:8000> and paste this in the browser console. It must print
three empty lists:

```js
const doc = new DOMParser().parseFromString(
  await (await fetch('index.html')).text(), 'text/html');
const nodes = [...doc.querySelectorAll('[data-i18n]')];
const used = new Set([...nodes.map(n => n.dataset.i18n), 'meta.title', 'common.copied']);
const norm = html => {
  const box = doc.createElement('div');
  box.innerHTML = html;
  return box.innerHTML.replace(/\s+/g, ' ').trim();
};
console.log({
  missing: ['en', 'pt'].flatMap(l => [...used].filter(k => !(k in translations[l])).map(k => `${l}:${k}`)),
  unused: ['en', 'pt'].flatMap(l => Object.keys(translations[l]).filter(k => !used.has(k)).map(k => `${l}:${k}`)),
  differs: nodes.filter(n => norm(n.innerHTML) !== norm(translations.en[n.dataset.i18n] ?? '')).map(n => n.dataset.i18n),
});
```

Then check by hand:

- both languages, at desktop width and about 390 px, with no horizontal page
  scroll;
- navigation anchors, install tabs, copy buttons, and the module blocks;
- no errors in the console.
