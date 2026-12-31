# Blueprint.Angular

[![PR Validation](https://github.com/Neskatin/Blueprint.Angular/actions/workflows/pr.yml/badge.svg)](https://github.com/Neskatin/Blueprint.Angular/actions/workflows/pr.yml)
[![Nightly](https://github.com/Neskatin/Blueprint.Angular/actions/workflows/nightly.yml/badge.svg)](https://github.com/Neskatin/Blueprint.Angular/actions/workflows/nightly.yml)
[![Deployment](https://github.com/Neskatin/Blueprint.Angular/actions/workflows/deployment.yml/badge.svg)](https://github.com/Neskatin/Blueprint.Angular/actions/workflows/deployment.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Blueprint/Boilerplate for Angular projects.

<!-- blueprint:start -->
## Using this template

This repository is a GitHub template. It gives a new Angular repository a ready-made
build setup, CI/CD pipelines, dependency updates, license checks, and AI agent
instructions, so you can start writing code right away.

### What's included

| Area                 | What you get                                                                                              |
|----------------------|-----------------------------------------------------------------------------------------------------------|
| Workspace            | Angular 22 workspace for one or many projects, with a publishable library and an app that uses it         |
| Styling              | Angular Material theme in SCSS, Tailwind CSS 4 using the Material colors                                  |
| Packages             | pnpm with a locked version and frozen lockfile in CI, Node.js version in `.nvmrc`                         |
| Package feeds        | `.npmrc` with npmjs.org and GitHub Packages for `@neskatin`                                            |
| Tests                | Vitest with coverage and JUnit reports                                                                    |
| Code style           | Oxfmt and Oxlint, ESLint only for Angular, template, and accessibility rules                              |
| Versioning           | GitVersion (ContinuousDelivery) with `+semver:` commit message bumps                                      |
| CI/CD                | PR validation, nightly validation with audit, deployment to GitHub Packages with repository tags          |
| Dependency updates   | Renovate configuration for npm packages, Node.js, and pnpm                                                |
| License compliance   | License check of all production packages against an allow-list                                             |
| AI agents            | `AGENTS.md` with Angular rules, referenced by `CLAUDE.md` and `GEMINI.md`                                 |
| Developer experience | `Makefile` with shortcuts, issue templates, PR template, changelog                                        |

### Create a new project

1. Click **Use this template** on [GitHub](https://github.com/Neskatin/Blueprint.Angular) and create your repository.
2. Clone the new repository, create a branch, and run the setup script from its root:

   ```bash
   git switch -c setup
   ./setup.sh
   ```

   The script asks for a few values and suggests defaults from the git remote
   and the folder name. To run it without prompts:

   ```bash
   # Library with a demo app: projects/my-project, projects/my-project-demo
   ./setup.sh --name My.Project --description "My project" --yes

   # Application only: projects/my-app
   ./setup.sh --name My.App --type app --yes
   ```

   Run `./setup.sh --help` for all options. Execute the script, do not `source` it.

3. Review the changes, commit and push, then open a pull request. PR Validation runs on it right away:

   ```bash
   git status && git diff
   git add -A && git commit -m "Initialize My.Project from Blueprint.Angular" && git push -u origin HEAD
   ```

### What `setup.sh` does

- Keeps the library and the demo app (`--type library`), or only the app (`--type app`)
- Replaces the template name, package name, repository URL, and description in all files
- Renames the Angular projects, their classes, and selectors
- Sets the npm scope of the package (default: `@neskatin`)
- Updates the author and the license year
- Enables the GitHub workflows by renaming `.github/workflows/*.yml.disabled` to `*.yml`
  (GitHub ignores the disabled files, so nothing runs before setup)
- Removes this section from the README
- Installs the dependencies and formats the result
- Optionally, with the GitHub CLI (`gh`): creates the GitHub environment for
  publishing and sets the default GitHub Actions token to read-only
- Deletes itself (keep it with `--keep-script`)

Requirements: `bash`, `perl`, `git`, Node.js, and pnpm. `gh` (authenticated) and `jq` are optional.

### After setup

- Install the [Mend Renovate GitHub App](https://github.com/apps/renovate) for your repository.
- Add the Renovate secret `GITHUB_PACKAGES_TOKEN` (classic PAT with `read:packages`)
  in the [Mend developer portal](https://developer.mend.io).
- Protect `main` and require the **PR Validation** checks.
<!-- blueprint:end -->

## Prerequisites

- [Node.js](https://nodejs.org) in the version from `.nvmrc` (`nvm install`)
- [pnpm](https://pnpm.io) through Corepack (`corepack enable`), the version is pinned in `package.json`
- `make` (optional, for the shortcuts below)

## Getting started

```bash
make restore   # install the dependencies
make start     # start the dev server on http://localhost:4200
make test      # run all tests
```

Before you open a pull request, run all checks at once:

```bash
make check     # restore, lint, license, i18n, build, test
```

### Make targets

| Target          | Without `make`                   | Description                                             |
|-----------------|----------------------------------|---------------------------------------------------------|
| `make help`     |                                  | List all targets                                        |
| `make restore`  | `pnpm install --frozen-lockfile` | Install the locked dependencies                         |
| `make start`    | `pnpm start`                     | Start the dev server                                    |
| `make build`    | `pnpm build`                     | Build all projects, libraries first                     |
| `make test`     | `pnpm test`                      | Run all tests with coverage (HTML report in `coverage`, JUnit in `test-results`) |
| `make format`   | `pnpm format`                    | Apply code formatting                                   |
| `make lint`     | `pnpm lint`                      | Check formatting, code, templates, and accessibility    |
| `make lint-fix` | `pnpm lint:fix`                  | Fix lint and formatting problems                        |
| `make license`  | `pnpm license`                   | Check the licenses of all production packages           |
| `make i18n`     | `pnpm i18n`                      | Check that translations are complete                    |
| `make i18n-extract` | `pnpm i18n:extract`          | Update the source catalog `messages.xlf` from the code  |
| `make audit`    | `pnpm audit:prod`                | Check production packages for known vulnerabilities     |
| `make outdated` | `pnpm outdated`                  | List outdated packages                                  |
| `make version`  |                                  | Show the version from GitVersion (needs the .NET SDK)   |
| `make clean`    |                                  | Remove build output, caches, and test results           |
| `make check`    |                                  | Run all pre-PR checks                                   |

`make start`, `make build`, and `make test` accept a project, e.g. `make test PROJECT=blueprint-app`.
Use `pnpm test:watch <project>` to run tests in watch mode.

### Private GitHub Packages

`.npmrc` maps npm scopes to GitHub Packages. The registry needs a token even for public
packages. Authenticate once per machine with a classic personal access token with the
`read:packages` scope. It is stored in your user configuration, never in the repository:

```bash
pnpm config set "//npm.pkg.github.com/:_authToken" <token>
```

## Project structure

```text
.
├── projects/
│   ├── blueprint-lib/         # Library, published as @neskatin/blueprint-lib
│   └── blueprint-app/         # Application
├── tools/                     # Scripts behind the pnpm commands
├── .github/                   # Workflows, issue and pull request templates
├── angular.json               # Angular workspace with all projects
├── .npmrc                     # Package feeds
├── .nvmrc                     # Node.js version
├── pnpm-workspace.yaml        # pnpm settings
├── .oxfmtrc.json              # Formatter
├── .oxlintrc.json             # Linter for TypeScript and JavaScript
├── eslint.config.mjs          # Linter for Angular, templates, and accessibility
├── npm-allowed-types.json     # Allowed licenses of production packages
├── npm-ignored-packages.json  # Packages skipped by the license check
├── npm-package-overrides.json # Corrected license information of packages
├── GitVersion.yml             # Versioning configuration
├── renovate.json5             # Dependency update configuration
└── AGENTS.md                  # Instructions for AI coding agents
```

### Add projects

```bash
pnpm ng generate application my-app
pnpm ng generate library my-lib
```

`build`, `test`, and `lint` pick up new projects automatically. In addition:

- **Application:** run `pnpm ng generate @angular/material:ng-add --project my-app` for the
  Material theme. For Tailwind, copy `projects/blueprint-app/src/tailwind.css` into the `src`
  folder of the app and add it before `styles.scss` to `styles` in `angular.json`.
- **Library:** set the scoped name in `projects/my-lib/package.json` and in the `paths` of
  `tsconfig.json`, and point that path to `./projects/my-lib/src/public-api.ts`. To publish it,
  add a target to the pull request and deployment workflows:

  ```json
  {"mode": "npm", "outputPath": "dist/my-lib"}
  ```

### Styling

- `styles.scss` contains the Angular Material theme and global SCSS, `tailwind.css` contains
  Tailwind. They are separate because Tailwind 4 does not support Sass.
- Tailwind knows the Material colors, e.g. `bg-primary`, `text-on-surface`, `border-outline`.
- Use Tailwind for layout and your own elements. Customize Material components with their
  `mat.*-overrides()` mixins, because Material styles take precedence over Tailwind classes.
<!-- library:start -->
- Do not use Tailwind classes in the library, consumers would have to configure Tailwind for
  them. Use SCSS with the Material variables (`var(--mat-sys-primary)`).
<!-- library:end -->

### Translations

The app uses the built-in Angular translations with English as source language and German,
French, and Italian as translations. The catalogs are in `projects/blueprint-app/src/locale`.

1. Mark texts with `i18n` in templates (`i18n-aria-label` for attributes) and with `$localize`
   in TypeScript.
2. Run `make i18n-extract` to update `messages.xlf`.
3. Copy new messages to every `messages.<locale>.xlf` and add a `<target>`. `make i18n` lists missing,
   untranslated, and stale messages.

`pnpm start --configuration=de` starts the dev server in German (or `fr`, `it`), it serves one
language at a time.
The production build creates one app per language in `dist/blueprint-app/browser/<locale>`. The
web server must redirect `/` to a language and fall back to the `index.html` of that language.

To add a language, add its catalog to `i18n.locales` in `angular.json`, and a `build` and `serve`
configuration like `de` for the dev server. `make i18n` checks every
project with an `i18n` section and skips all others.
<!-- library:start -->

The app extracts and translates the texts of the library as well. Apps that use the published
library need `@angular/localize` and have to translate its texts in their own catalogs.
<!-- library:end -->

## CI/CD

All workflows use the reusable workflows from
[Neskatin/Workflows](https://github.com/Neskatin/Workflows).

| Workflow                                            | Trigger                                    | What it does                                                         |
|-----------------------------------------------------|--------------------------------------------|----------------------------------------------------------------------|
| [PR Validation](.github/workflows/pr.yml.disabled)           | Pull requests to `main`, manual            | Lint, test, build, and pack (no publishing)                          |
| [Nightly](.github/workflows/nightly.yml.disabled)            | Daily at 02:00 UTC on `main`, manual       | Lint, test, build, and audit (reports high vulnerabilities)          |
| [Deployment](.github/workflows/deployment.yml.disabled)      | Push to `main` with changes in `projects/` etc. | Version, build, publish, tag `v<version>` and `latest`          |

Publishing and tagging run in the GitHub Environment `Blueprint.Angular`. Add protection
rules there if releases need an approval.

<!-- library:start -->
The library is published as `@neskatin/blueprint-lib`.

<!-- library:end -->
<!-- app:start -->
The application is attached to the deployment run as the artifact `zip_deployment`.

<!-- app:end -->
## Versioning

Versions are calculated by [GitVersion](https://gitversion.net) from git history and
`v`-prefixed tags. By default, each release increments the patch version. To bump a
different part, add one of these to a commit message (the
[pull request template](.github/pull_request_template.md) has a block for it):

```text
+semver: major
+semver: minor
+semver: patch
```

Run `make version` to see the version for the current commit.

## Dependency updates

[Renovate](https://docs.renovatebot.com) opens pull requests for npm packages, Node.js, pnpm, and
the tools in `dotnet-tools.json` once a month. Minor and patch updates are grouped, major
updates get their own pull request. For a new Angular major version, run `pnpm ng update` to
apply the migrations. Security updates ignore the schedule. Nothing is merged automatically.

## License compliance

`make license` checks all direct and transitive production packages against
`npm-allowed-types.json`. It is part of `make check` and the pull request validation.
Expressions such as `(MIT OR GPL-3.0-only)` pass if one of the licenses is allowed, with
`AND` all of them must be.

Use the other files to ignore packages or to fix missing or wrong license information:

- `npm-ignored-packages.json`: package names, `*` is a wildcard (`@neskatin/*`)
- `npm-package-overrides.json`: the license of an exact package version

```json
[
  {
    "Id": "some-package",
    "Version": "1.2.3",
    "License": "MIT",
    "LicenseUrl": "https://github.com/owner/some-package/blob/main/LICENSE"
  }
]
```

## AI coding agents

`AGENTS.md` contains the rules for coding, accessibility, and pull requests.
`CLAUDE.md` and `GEMINI.md` reference it, so all agents follow the same rules.
Update `AGENTS.md` when your project's conventions change.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Record notable changes in
[CHANGELOG.md](CHANGELOG.md).

## License

This project is licensed under the [MIT License](LICENSE).
