# Non Sequitor

A small personal Jekyll blog for **shanalily**, using the established
[Minima](https://github.com/jekyll/minima) theme. The first post is **2026 in twelve
reading words**, with a standalone retro poster, monthly book examples, and
linked content sources. The About page uses the owner's supplied wording. No analytics or custom domain is
configured. The only JavaScript is the small Archive tag filter.

Expected project-site address: **https://shanalily.github.io/shoshibanana/**
This is the intended address, **not confirmation of a live site**.

## Publishing status: Pages still needs enabling

The source repository `shanalily/shoshibanana` is **public**, as requested by the
owner. Public repositories support GitHub Pages without the private-repository
paid-plan requirement. See [GitHub Pages availability](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages).
The latest settings check found no Pages site configured (Pages API returned
404, repository `has_pages: false`). **No deployment has been completed.**
Build/test CI works without Pages; the owner can enable hosting separately.

Both this repository's source/history and the future website are public.
Never commit secrets, private notes, personal contact details, or private photos.
All rendered posts, pages, feeds and assets will be publicly readable when
hosting is enabled. Review the generated `_site` directory before publishing.
Exclusions and automated checks are guardrails, not a confidentiality guarantee.

## Develop and test

### With Docker (no host Ruby needed)

Requires Docker and Bash. The helper uses a pinned official Ruby 3.3 image,
runs as your user with dropped capabilities, and mounts only this project.
It stores gems in ignored `vendor/` and Bundler settings in ignored `.bundle/`.
The first install needs network access and may take a few minutes to compile
native gems.

```sh
./script/docker bundle install
./script/docker                   # production build + offline site checks
./script/docker serve             # foreground preview; Ctrl-C to stop
```

Preview at **http://localhost:4000/shoshibanana/**, not the domain root.
The container port is bound only to localhost. If port 4000 is busy, use
`PORT=4001 ./script/docker serve` and preview on localhost port 4001 instead.
Changes to content rebuild
automatically; restart after changing `_config.yml`. On Docker hosts where
file watching is unavailable, use `./script/docker serve --force_polling`.

### In GitHub Codespaces (Herdr + Pi)

The dev container in `.devcontainer/` provides this project's Ruby 3.3
(the pinned image used by `script/docker`) with Bundler 2.6.9, Node 22, the
[Herdr](https://herdr.dev) terminal workspace manager and the
[Pi](https://pi.dev) coding agent, running as the non-root `vscode` user. Exact
versions are pinned in `.devcontainer/Dockerfile` (downloads are SHA-256
verified); Pi's dependency tree is locked in `.devcontainer/pi/package-lock.json`.
Nothing is logged in, started or configured for you, and no credentials are part
of the image or repository.

1. **Create or open** a Codespace yourself from the repository's **Code →
   Codespaces** menu. Creating one uses your own Codespaces quota. First creation
   builds the image and runs `bundle check || bundle install`, which installs gems
   into the ignored `vendor/bundle`. After editing `.devcontainer/`, run
   **Codespaces: Rebuild Container** from the Command Palette.
2. **Run Herdr** in a terminal: `herdr`. Split a pane (`ctrl+b` then `v`, or
   right-click), then run `pi` in a pane. `ctrl+b` then `q` detaches Herdr and
   running `herdr` again reattaches. Do not run `herdr update` or `pi update`;
   change the pinned versions and rebuild instead.
3. **Log in to Pi with your own GitHub Copilot plan.** In Pi, run
   `/login github-copilot`, leave the GitHub Enterprise domain blank for
   github.com, and enter the shown code at GitHub's device page (this works in a
   remote terminal; if a callback cannot reach Pi, paste the final URL or code
   back). Then pick a model with `/model`, or list models with
   `pi --list-models`. The Codespace's own `GITHUB_TOKEN` is repository-scoped and
   is not a Copilot credential. Pi keeps `auth.json`, `settings.json` and sessions in
   `~/.pi/agent/`, and Herdr keeps `~/.config/herdr/config.toml` and session state
   in your home directory. These live only in that Codespace's private home, never
   in Git; do not commit them or paste keys into the repository. `/logout` removes
   Pi's credential, and deleting the Codespace removes the rest.
   Pi can run any command with your permissions; read `docs/security.md` in its
   package (`/opt/pi/node_modules/@earendil-works/pi-coding-agent/`) and review
   its changes.
4. **Preview, build and test** with the native tools (no Docker is needed inside):

   ```sh
   bundle exec jekyll serve --host 0.0.0.0   # preview; Ctrl-C to stop
   ./script/check                            # production build + site checks
   ./script/test-tags                        # tag fixtures and filter script
   ```

   Port 4000 is forwarded with Codespaces' default **private** visibility (only
   you can open it; do not make it public). Open the forwarded URL from the Ports
   tab and add **`/shoshibanana/`**, since the site keeps its project-site
   `baseurl`. To preview at the root instead, add `--baseurl ""` to the serve
   command; this changes only that preview and not `_config.yml`.
   `SITE_NATIVE_RUBY=1`, set by the dev container, makes `script/test-tags` use the
   container's Ruby rather than start Docker; unset it outside the container.
   Live reload is not forwarded; refresh the page after edits.

`.github/workflows/devcontainer.yml` builds this configuration with the reference
devcontainer CLI and runs the build, tag tests and preview inside it on pull
requests that touch it. That is not a hosted Codespace test; interactive Herdr,
Pi login and port forwarding in Codespaces are verified manually.

### With local Ruby

Install Ruby **3.3.x** and Bundler **2.6.9**, then:

```sh
gem install bundler -v 2.6.9
bundle config set --local path vendor/bundle
bundle install
./script/check
bundle exec jekyll serve
```

The preview URL is the same. `script/check` cleans old output, performs a real
production Jekyll build with strict front matter, and checks generated pages,
navigation, internal links/assets, the project subpath, canonical URLs, feed,
mobile/semantic basics, and accidental non-site artifact files. It does not
contact the future website or require GitHub credentials. `./script/test-tags`
builds synthetic tagged posts in a temporary copy (never committed) and runs the
real `assets/archive-filter.js` under Node 22 against a fake DOM; it is not a
real-browser test. A browser check at
both phone and desktop widths is still recommended, including keyboard navigation.

Commit `Gemfile.lock`: it pins the resolved dependencies for local builds and CI.
Use `bundle update` deliberately, rerun checks, and review the lockfile diff.
The Actions workflows are pinned to full commit SHAs; update those deliberately
too. This custom Actions build uses Jekyll directly, not the `github-pages` gem's
older dependency set. Ruby versions are specified in `.ruby-version`, the Gemfile,
the Docker helper, the dev container Dockerfile, and the workflow; keep them
aligned when upgrading.

## Write and customize

- The introduction in `index.md` links to Archive and the feed. The current
  `about.md` uses the owner's exact supplied text plus LinkedIn and Goodreads
  links; edit it only when desired.
- Edit `_config.yml` for title, description, author and navigation (`header_pages`).
  Keep `url: "https://shanalily.github.io"` and `baseurl: "/shoshibanana"` for
  this project site. Do not rename the repository to a profile/user site.
- Add dated posts as `_posts/YYYY-MM-DD-short-title.md`:

  ```yaml
  ---
  layout: post
  title: "Your title"
  date: 2026-01-01 12:00:00 +0000
  ---
  ```

  Use the intended publication date and write Markdown after the closing `---`.
  The placeholder welcome post has been replaced by
  `_posts/2026-12-30-twelve-words-for-a-reading-year.md`.
  Home, Archive and the Atom feed update automatically. Keep at least one post
  to exercise the feed checks. Future posts require another build after their
  publication time; no scheduler is configured.
- Tag posts with standard Jekyll tags in front matter, e.g.
  `tags: [books, crafting]`. Each tag links to the Archive filtered to it, and
  the Archive's **Filter by tag** control (with *Show all posts*) lists every tag
  used by a published post automatically, so a new tag just needs to be written
  on a post. Tags are case-sensitive (`Books` and `books` differ); quote tags
  with special characters, e.g. `tags: ["sci-fi & fantasy"]`. `_data/tags.yml`
  lists `books`, `games` and `crafting` so they are offered even before any post
  uses them; add a line there only to offer a tag with no posts yet. Without
  JavaScript the Archive shows the full post list and hides the filter control.
  Filtered links look like `/shoshibanana/archive/?tag=books`.
- For unpublished drafts use `_drafts/title.md`, then preview with
  `./script/docker serve --drafts`. Normal builds omit drafts. Drafts are not a
  safe place to store secrets either.
- Put public images in `assets/` and supply descriptive alternative text.
  Use Liquid-relative links so URLs work below `/shoshibanana/`:

  ```liquid
  [About]({{ '/about/' | relative_url }})
  ![Description of image]({{ '/assets/photo.jpg' | relative_url }})
  ```

  To link another post, capture `post_url` then apply the filter:

  ```liquid
  {% capture destination %}{% post_url 2026-12-30-twelve-words-for-a-reading-year %}{% endcapture %}
  [Reading year]({{ destination | relative_url }})
  ```

The site inherits Minima's responsive layout, semantic landmarks and local CSS.
A small header override keeps labeled navigation visible at every screen size,
and a footer override omits the redundant title heading on the home page.
`assets/main.scss` uses orange links (`#c2410c`) with darker-orange hover/focus
(`#9a3412`), darker metadata, and a visible keyboard focus outline. Only the
masthead/site title uses the ornate blackletter **UnifrakturMaguntia** font;
body text and post headings retain Minima's legible defaults. The title scales
and wraps on narrow screens, with `font-display: swap` and serif fallbacks.
The page background is a pale grey and white diamond pattern (CSS gradients only);
the header, content column and footer stay solid white.
No custom theme fork or front-end build tool is needed.

### Reading poster

`assets/images/2026-reading-words-retro.svg` is the shareable twelve-word poster.
All lettering is outlined, so it has no runtime font downloads, external images,
or JavaScript dependencies. The post's alternative text lists the twelve
month/word pairs; its monthly headings and prose provide a readable text version.
The source of each book-content example, the consultation date, and research
limitations are included in the post itself. No raw reading exports, private
notes, ratings, or research datasets are published.

The public page generated from `assets/reading-words-fonts.md` records each word's
typeface, Google Fonts source and original license URL. The SVG contains glyph
outlines, not redistributed font files. To change the image's lettering, replace
it with a new outlined export rather than relying on font-family fallbacks.

### Display-font attribution

The unmodified `assets/fonts/unifrakturmaguntia/UnifrakturMaguntia-Book.ttf`
comes from the official [Google Fonts source directory](https://github.com/google/fonts/tree/26be2797742d47542bd5e8e9153cea3a792fba85/ofl/unifrakturmaguntia).
Copyright © 2010 j. 'mach' wust (reserved font name UnifrakturMaguntia) and
© 2009 Peter Wiegel. It is redistributed under the **SIL Open Font License 1.1**;
the complete required copyright/license notice is included alongside the font
in [OFL.txt](assets/fonts/unifrakturmaguntia/OFL.txt) and in the built website.
That license covers the font, not this whole repository. Preserve it when
redistributing the font. The font is self-hosted: no Google Fonts/CDN request,
tracking, extra JavaScript or font build step is used.

## Review, then enable Pages

The implementation is delivered for review; do not merge without owner approval.
`.github/workflows/site.yml` runs **Build and test** on pull requests and pushes
to `main`. PR jobs have read-only repository permissions and no deployment
credentials. There is no `pull_request_target` workflow or PAT.

Deployment is disabled unless repository variable **`PAGES_ENABLED` is exactly
`true`**. Leave it unset until the owner configures Pages. Even after it is
set, artifact upload and deployment run only on `main` (push or manual dispatch),
and deployment depends on a successful build/test job. Only the deployment job
gets `pages: write` and `id-token: write` permissions.

When the owner is ready to publish (do not overwrite settings they already configured):

1. In this repository's **Settings → Pages → Build and deployment**, select
   **GitHub Actions**. No visibility, billing or custom-domain change is needed.
2. Configure/protect the **`github-pages`** environment so only `main` may deploy;
   add required reviewers if desired.
3. In **Settings → Secrets and variables → Actions → Variables**, add repository
   variable `PAGES_ENABLED` with value `true` (not a secret or token).
4. After the reviewed changes are approved and merged, run **Actions → Site →
   Run workflow** on `main`, or let a new `main` push trigger it.
5. Inspect the build and deploy job logs, the `github-pages` environment deployment,
   and the deployment URL. Verify the home page, a post, About, Archive, CSS and
   `/shoshibanana/feed.xml` at the intended public address before calling it live.

If setup fails, inspect the actual error rather than repeatedly retrying or
changing visibility/billing. If a normal build fails, fix that separately from
hosting. Unset `PAGES_ENABLED` to prevent future deployments; that does not
unpublish an already deployed site. Standard hosted Actions runners are free for
public repositories; no billing settings are modified here.

References: [requested GitHub Jekyll guide](https://docs.github.com/en/pages/setting-up-a-github-pages-site-with-jekyll/creating-a-github-pages-site-with-jekyll),
[custom Pages workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages),
[Jekyll with Bundler](https://jekyllrb.com/tutorials/using-jekyll-with-bundler/).
