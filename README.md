# @webship.co/workspace-appwrite

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-appwrite) · [GitHub](https://github.com/webship/workspace-appwrite) · [Issues](https://github.com/webship/workspace-appwrite/issues) · [Releases](https://github.com/webship/workspace-appwrite/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Appwrite for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
site of the open-source back end in containers (its self-hosted edition from the official images at the current
release, the compose file of its own installer turned into services of the project), a tool that runs the back end's
own CLI tasks, the default accounts in their roles and a test project made through the site's own API, the [Appwrite step pack](https://github.com/webship/appwrite-steps) wired into the
workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each listed in the
workspace folder of its kind.

The workspace is container-based (DDEV by default): an Appwrite site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file
of its own (`.ddev/config.appwrite.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other image-based plugins run theirs: a generic project with the platform's official images as services,
behind the project's web server.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-appwrite --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate appwrite --with-needs                        # plugins.appwrite in settings.yml
bash core/scripts/plugins.sh --install appwrite                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure appwrite                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require appwrite --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove appwrite` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-appwrite-project.sh`, `cmd-tools-appwrite-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `appwrite-site-builder`, `appwrite-tester` | `ai-agents/` |
| The skill `appwrite-scenarios` | `ai-skills/` |
| The command `/appwrite-test` | `ai-commands/` |
| The prompts `appwrite-build-and-test`, `appwrite-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate appwrite --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install appwrite
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the site, its databases and the script that talks to its API are the containers'. The plugin asks for no command of
its own on the machine. Its sites run on DDEV, the workspace's default runtime; the builder does not offer the other
runtimes of the workspace yet.

The machine needs room: the official images take about 6 GB on disk (the console's alone is 2 GB), and a site uses
about 2 GB of memory (each of its containers is capped: the API, the workers and ClickHouse at 1 GB, MariaDB at
768 MB, the others at 384 or 512 MB). Start a site only with at least 4 GB of memory free.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-appwrite-project.sh` | The builder, in the Build list as **Appwrite (the self-hosted back end, with its test project)**, installed into every sites folder |
| `commands/cmd-tools-appwrite-cli.sh` | The back end's own CLI tasks and the run of a site: what the site is, a CLI task, a restart, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-appwrite.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_appwrite_users`, `add_appwrite_users`, `cancel_appwrite_users`, `testing_configure_appwrite`) |
| `scripts/args/arg-appwrite.sh`, `arg-appwrite-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/app/appwrite-site.py` | The step pack's site script: the first account and the organization, the account developer (invited, the invitation accepted through the project's mail catcher), the project Shop and its test data, the counts and the tidy of a site through its own API, run in the web container, the password on its standard input |
| `scripts/app/appwrite-compose.py` | The step pack's converter: the compose file and the .env the back end's installer writes, turned into services of the project, each capped in memory, without what a test site does not need |
| `scripts/app/nginx-site.conf` | The project's web server: the live connection, the API and the console, each passed on to its service |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/appwrite-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/appwrite-tester.md` | The agent that writes and runs scenarios with the Appwrite step pack |
| `ai/skills/appwrite-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/appwrite-test.md` | The slash command `/appwrite-test <site>`: set up, match every step, run, report |
| `ai/prompts/appwrite-build-and-test.md`, `appwrite-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Appwrite here |
| `features/appwrite.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a PHP platform

An Appwrite site is a set of services (its API and workers in PHP, its console, MariaDB, Redis, ClickHouse), and DDEV
has no project type for it. The plugin keeps the
shape of the reference and changes only this:

| | WordPress (the reference) | Appwrite |
| --- | --- | --- |
| Project | `--project-type=wordpress`, nginx and PHP | `--project-type=generic --webserver-type=nginx-fpm --docroot=public --omit-containers=db`: the web server passes every request on (`.ddev/nginx_full/nginx-site.conf`): `/v1/realtime` with the upgrade its live connection needs, `/v1` to the API, the rest to the console; no database container of the container tool's own |
| Recognised by | The DDEV project type | The file `.ddev/config.appwrite.yaml`: where the site's service answers, its release, its address, whether it was installed, and the plugin's claim on the project |
| The site | PHP of the web image | The services the back end's own installer writes (its image run with `--no-start`, with new secrets for each build), turned into services of the project (`.ddev/docker-compose.appwrite.yaml`), each capped; the installer's proxy, the MQTT gateway, the runtimes of functions and sites and the optional AI services left out |
| Getting the code | `wp core download` | The images: nothing is built |
| Install | `wp core install` | The site makes its databases on its first start; `--install` gives it the first account `administrator` and the organization Webship |
| Database | The container tool's | `mariadb:10.11` as the service `mariadb`, with Redis and ClickHouse, in volumes of the project |
| Mail | The container tool's mail catcher | The same: the site's SMTP is the web container's mail catcher |
| Accounts | WP-CLI | The site's own API, by a script in the web container, the password on its standard input |
| Test data | WP-CLI | The project Shop, its users, a database with a table and five rows, a bucket with a file, through the site's API |
| Removing it | `ddev delete` | The same, and the volumes go with the project |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`appwrite`) |

No public domain, no hosted service and no account anywhere: the site answers at `https://<name>.ddev.site` through
the container tool's router. Appwrite is under the BSD-3-Clause licence; the plugin only runs its official images.
Functions and sites cannot be deployed on such a site: their runtimes are left out.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Appwrite (the build makes them with the site's own API).

| User | Role in Appwrite | What they can do |
| --- | --- | --- |
| `administrator` | Owner of the organization (the console's first account) | Everything, the members and the invitations among it |
| `developer` | Developer | Every project and its resources; no invitations, no member management |

Roles as Appwrite documents them: https://appwrite.io/docs/advanced/security/roles

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-appwrite-project.sh appwritesite --install --add-users                              # the current release, 2.8.1
bash cmd-appwrite-project.sh appwritesite --appwrite-version 2.8.1 --install --add-users    # a release of the official image
bash cmd-appwrite-project.sh appwritebare                                                    # the site as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The console's first account, `administrator` (`administrator@example.com`), owner of the organization Webship. Without it the console asks for a first account itself |
| `--add-users` | With `--install`: the account developer (invited with the role Developer) and the project Shop: its users Jane Customer and John Customer, the database Store with the table Orders and five rows, the bucket Documents with the file welcome.txt |
| `--appwrite-version <X.Y.Z>` | The release tag of the official image, `2.8.1` (the current one) by default |
| `--launch` | Open the site when it is ready |

The site answers at `https://appwritesite.ddev.site`. A project of the same name is deleted first, with its volumes.

A build takes about three minutes once the images are on the machine (pulling them the first time takes longer); the
site then uses about 2 GB of memory. Check the free memory and disk first (`free -g`, `df -h /`), and build one site
at a time on a machine others use.

### Work on a site

```bash
bash cmd-tools-appwrite-cli.sh appwritesite                              # release, addresses, accounts
bash cmd-tools-appwrite-cli.sh appwritesite --appwrite-cli doctor        # a task of the back end's own CLI in its API container
bash cmd-tools-appwrite-cli.sh appwritesite --appwrite-cli version
bash cmd-tools-appwrite-cli.sh appwritesite --restart                    # restart the project and wait for the site
bash cmd-tools-appwrite-cli.sh appwritesite --logs                       # the end of the API's log
bash cmd-tools-appwrite-cli.sh appwritesite --counts                     # what the site holds: members, projects, users, rows, files
bash cmd-tools-appwrite-cli.sh appwritesite --tidy                       # remove what a stopped test run left
bash cmd-tools-appwrite-cli.sh appwritesite --add-users                  # the default account and the project Shop
bash cmd-tools-appwrite-cli.sh appwritesite --cancel-users               # remove developer from the organization
```

The back end's CLI tasks (`doctor`, `version`, `vars`, ...) run in its API container. A value of `--appwrite-cli`
that starts with a dash is joined to the flag with `=`, or the tool takes it for an option of its own.

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Owner of the organization (the console's first account) | `administrator` |
| `developer` | `developer@example.com` | Developer: every project and its resources, no invitations | `developer` |

Each account has the password of the workspace's other default lists and signs in with its email address. They are
made through the site's own API, by the site script run in the web container (the password on its standard input:
never on a command line or in a file). The console refuses every sign-up after its first account, so developer is
invited by administrator, and the invitation is accepted through the mail the site sent to the project's mail
catcher. With them comes the project Shop and its test data.

**Cancel** removes developer from the organization through the site's API; the first account stays. They are for local sites and
for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh appwritesite appwrite       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh appwritesite appwrite
```

A site built without `--install` has not the workspace's first account: the tools say so and change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh appwritesite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh appwritesite --run            # run the suite in the container
bash cmd-tools-testing.sh appwritesite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For an Appwrite site it also adds `@webship-js/appwrite-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the manager account that
removes what a scenario made, the project's mail catcher (`mailUrl`), the browser messages that are not the app's
fault (a visitor's 401, the self-hosted console's 404 for its plans, the refusals' 400, 401, 409 and 501), the users
registry (the handles above, overridable with `CMS_<HANDLE>_EMAIL` and `_PASSWORD`), the tags that keep the pack's assertions that must fail out of a
normal run, and the site's address in place of the starter's `http://localhost:8080`. It places
`tests/features/site.feature` when the project has none, and makes sure the default accounts and the
project Shop are in a site with its first account once it answers again (installing the webship-js add-on restarts
the project, and the site with it). Run it again and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `appwrite-scenarios` lists them
by area):

```gherkin
Feature: The orders
  Scenario: A developer reads an order
    Given I am a logged in user with the "developer" user
    When I open the project "Shop"
    And I open "Databases" in the project menu
    And I open the database "Store"
    And I open the table "Orders"
    Then the row with "Beta Foods" should show "paid" in the column "status"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `appwrite-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `appwrite-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `appwrite-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the default accounts and the test project |
| Command | `/appwrite-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `appwrite-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `appwrite-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh appwrite-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh appwrite-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh appwrite-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/appwrite.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
