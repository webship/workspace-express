<p align="center"><img src="https://raw.githubusercontent.com/webship/workspace-express/1.0.x/assets/logo.svg" alt="Express icon" width="96"></p>

# @webship.co/workspace-express

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-express) · [GitHub](https://github.com/webship/workspace-express) · [Issues](https://github.com/webship/workspace-express/issues) · [Releases](https://github.com/webship/workspace-express/releases) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/express) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Express for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes an Express
app (the step pack's own demo app at a line of Express, or an app from its repository) and serves it with Node.js in a
container of its own; the [Express step pack](https://github.com/webship/express-steps) wired into the testing setup
of that app; and its AI items — two agents, a skill, a command and two prompts for building and testing Express apps —
each listed in the workspace folder of its kind.

The app brings its own language in its own container: Node 24's official image, pinned by digest, its packages
installed in the app's folder (`app/node_modules`) at the first start (`npm ci` with a lock file) and kept after.
Nothing of Node.js or npm runs on the machine.

- **Its server is the app itself:** node, the container's main process under an init, in production mode, so a stop
  reaches it and Express's error handler shows no stack trace. It listens on `PORT` (3000).
- **The demo app** is the step pack's own small app (MIT), placed with the plugin: accounts (kept in memory while it
  runs), Express's own refusal pages, static files and a session cookie that is Secure behind a TLS proxy (`trust
  proxy` and `secure: 'auto'`: DDEV's router) and not on plain http. Its packages are the line's exact versions (5.3.0,
  the latest, or 4.22.3 with `--line`, with express-session 1.19.0), and its session secret is made by the builder
  into a file only you can read (`.webship-express/session-secret`), never in the code.
- **An app of your own** comes from its repository (`--source`, `--ref`, `--path`, the folder of its `package.json`),
  started with its own command (`--start 'node server.js'`).
- **No database hook:** Express has no database of its own, so the row's Backup keeps the files. An app that brings a
  database brings that database's own plugin.

The workspace is container-based (DDEV by default): an app is a row like any other, so the row menus the core draws
(start, stop, launch, backup, restore, clone, remove, tests) work on it. The builder builds on DDEV by default, and with
`--runtime` on Docker Compose, Podman or a Kubernetes cluster: see [Runtimes](#runtimes).

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require express --with-needs     # npm install into the dashboard
bash core/scripts/plugins.sh --activate express --with-needs    # plugins.express in settings.yml
bash core/scripts/plugins.sh --install express                  # the builder, functions, args, AI items
bash core/scripts/plugins.sh --configure express                # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require express --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page.

| What | Lands in |
| --- | --- |
| `cmd-express-project.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `express-builder`, `express-tester` | `ai-agents/` |
| The skill `express-scenarios` | `ai-skills/` |
| The command `/express-test` | `ai-commands/` |
| The prompts `express-build-and-test`, `express-scenarios-for-a-project` | `ai-prompts/` |

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there).
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its items are placed in.

Everything the builder runs for an app runs in the app's own container, through the container tool the workspace
already needs. An app of your own is cloned with git.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-express-project.sh` | The builder, in the Build list as **Express (demo app)** |
| `scripts/functions/fun-express.sh` | The bash functions behind it; the names the core's tools look for (`set_express_users`, `add_express_users`, `cancel_express_users`, `testing_configure_express`) |
| `scripts/args/arg-express.sh` | Its argparse; the Build form draws the builder's flags from it |
| `scripts/docker-compose.express.yaml` | On DDEV, the app's service, copied into the project's `.ddev/` |
| `demo/` | The step pack's demo app (`app.js`, `public/app.css`), placed with the plugin |
| `testing/site.feature` | The first feature the demo app gets when testing is set up |
| `ai/` | The agents, the skill, the command and the prompts |
| `src/index.ts` | `register(api)`: what the assistant is told about Express here |
| `features/express.feature`, `features/express-runtimes.feature` | Scenarios for the dashboard's own browser suite |

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Express (the build makes them with its own tools).

| User | Role in Express | What they can do |
| --- | --- | --- |
| `tester` | user | Registers and signs in |
| `other` | user | Second account |

Roles as Express documents them: https://expressjs.com/

## The commands

### Build and serve

```bash
cd ~/workspace/dev
bash cmd-express-project.sh app1 --install --add-users                   # the demo app on Express 5.3.0, its two accounts
bash cmd-express-project.sh app1 --install --line 4.22.3                 # on Express 4.22.3
bash cmd-express-project.sh app1 --install --source https://example.org/app.git --ref main --start 'node server.js'
bash cmd-express-project.sh app1 --install --runtime docker --launch
```

| Flag | What it does |
| --- | --- |
| `--line 5.3.0` / `--line 4.22.3` | The line of Express of the demo app: its exact packages |
| `--source`, `--ref`, `--path` | An app of your own: its repository, its branch or tag, the folder of its `package.json` |
| `--start` | Its start command, a plain command from its folder (needed with `--source`); it listens on `PORT` (3000) |
| `--install` | Starts it (its packages installed at the first start) and checks its front page |
| `--add-users` | Registers `webship-tester` and `webship-other` through the demo app's own form |
| `--runtime ddev` / `docker` / `podman` / `kubernetes` | The container runtime |
| `--launch` | Opens it in a browser |

### Test an app

```bash
bash cmd-tools-testing.sh app1          # webship-js, the Express step pack, the accounts, a first feature
bash cmd-tools-testing.sh app1 --run
```

The testing setup adds `@webship-js/express-steps` ^2.0.0, its step definitions, the accounts `tester` and `other`
(`EXPRESS_TESTER_PASSWORD`, `EXPRESS_OTHER_PASSWORD`, the workspace's by default), the app's address, and for the demo
app its session cookie's name, the 404 and the 500 its first feature loads on purpose (by their address) and a first
feature. A scenario of the demo app reads:

```gherkin
Feature: The app
  Background:
    Given the HTTP app has the account "tester"

  Scenario: Signed in, refusals, static files and the session cookie
    Given I am signed in to the HTTP app as "tester"
    Then the HTTP app should say "Signed in as webship-tester."
    And the HTTP app's session cookie should be HttpOnly
    And the HTTP app's session cookie should have SameSite "Lax"
    When I sign out of the HTTP app
    Then I should not be signed in to the HTTP app
    And the HTTP app should redirect "/account" to "/login"
    When I go to "/webship-no-such-page"
    Then the HTTP app should answer 404 "Cannot GET /webship-no-such-page"
    When I send the HTTP app the JSON "{bad" at "/api/echo"
    Then the HTTP app should answer 400 "Bad Request"
    And the HTTP app should show no stack trace
    When I ask the HTTP app for "/api/greeting" as "text/plain"
    Then the HTTP app should answer 406 "Not Acceptable"
    And the HTTP app should cache "/app.css" for 3600 seconds
    And the HTTP app should answer "/app.css" again with 304
    And the HTTP app should send the header "X-Powered-By" with "Express"
```

### Runtimes

| Runtime | The address | Proven with this builder |
| --- | --- | --- |
| DDEV (the default) | `https://<name>.ddev.site` | Yes: built in 63 s, the pack 10/10, the first feature 3/3; a stop in 0.2 s |
| Docker Compose (`--runtime docker`) | `http://127.0.0.1:<port>` | Yes: built in 99 s, the pack 10/10; a stop in 0.5 s |
| Podman (`--runtime podman`) | `http://127.0.0.1:<port>` | Yes: the pack 10/10; a stop in 0.7 s |
| Kubernetes (`--runtime kubernetes`) | `http://<node address>:<NodePort>` | Yes (kind): built in 43 s, the pack 10/10; a stop in 0.1 s |

Each proof built the demo app with `--install --add-users` (on core 1.0.54) and ran the step pack's suite on it.
Lando and Docksal are runtimes of the workspace too, not proven with this builder yet: it says so and stops, before
anything is made.

### Users

| Account | Made by |
| --- | --- |
| `webship-tester`, `webship-other` | `--add-users`, or `cmd-tools-add-users.sh <name> express`: the demo app's own register form, with the workspace's password |

The demo keeps its accounts in memory while it runs: a restart forgets them, and the step pack's Background registers
them again. On DDEV every start of the demo says so, with the command that registers them again
(`cmd-tools-add-users.sh <name> express`); on the other runtimes the app's own log says it at its start. `cmd-tools-cancel-users.sh <name> express` says the demo has no way to stop an account.

## The AI items

| Item | Kind | What it is for |
| --- | --- | --- |
| `express-builder` | agent | Builds and fixes Express apps: the demo or one of your own, its packages, its start command |
| `express-tester` | agent | Writes and runs scenarios with the step pack |
| `express-scenarios` | skill | The step pack's phrases, the rules that keep a suite green, four example features |
| `/express-test <app>` | command | Sets the pack up when missing, matches every step, runs, reports |
| `express-build-and-test` | prompt | Builds an app and proves it |
| `express-scenarios-for-a-project` | prompt | Writes and runs scenarios for an app's pages, refusals and headers |

Every item says the workspace is container-based (DDEV by default), and the agents and the skill send the reader to
the book *Automated Functional Testing Recipes* first.

## Develop it

```bash
npm install
npm test        # builds, then the unit tests: the manifest, the scripts, the AI items, the needs
npm run lint    # the TypeScript compiler, no output
```

CI runs the same on Node.js 24 and 26, checks that every shell script parses, and runs the plugin's webship-js
features against a dashboard with the plugin installed (`featuresSite`:
`cmd-express-project.sh ci-express --install --add-users --runtime docker`).

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## License

ISC (see `LICENSE`).

## Logo

The logo is Simple Icons' Express icon (`icons/express.svg` of simple-icons 16.39.0, CC0-1.0), in the colour the set
lists for it (`#0A0A0A`); its path is unmodified. Express and its mark are the OpenJS Foundation's; this plugin is not
affiliated with or endorsed by it. The logo is not covered by this package's licence.

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.
