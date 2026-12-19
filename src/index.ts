/**
 * Appwrite for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/appwrite/ (with the site script that talks to a
 * site's own API, the converter of its installer's compose file, the web server's settings, and the first feature of a
 * site), and its AI items (ai/ in this
 * package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the
 * prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the Build list because it is a
 * cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other. What register() adds is what
 * the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. An Appwrite site is a generic DDEV project: the plugin claims it with .ddev/config.appwrite.yaml,
 * and the core's tools call its functions under appwrite.
 */
export const PLATFORM = 'appwrite';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-appwrite-project.sh', 'cmd-tools-appwrite-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['appwrite-site-builder', 'appwrite-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['appwrite-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['appwrite-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['appwrite-build-and-test', 'appwrite-scenarios-for-an-area'];

/** What the assistant is told about Appwrite in this workspace. */
export function assistantContext(): string {
  return [
    'Appwrite (a plugin, @webship.co/workspace-appwrite): a site is built with',
    '`bash cmd-appwrite-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the open-source back end\'s self-hosted edition from the official images (appwrite/appwrite 2.8.1 by default, with `--appwrite-version`),',
    'the compose file of its own installer turned into services of a generic DDEV project (MariaDB, Redis, ClickHouse, the workers, the console; each capped, about 2 GB in all), at https://<name>.ddev.site;',
    'functions and sites cannot be deployed there (their runtimes are left out); its mail goes to the project\'s mail catcher (port 8026).',
    '`--install` makes the console\'s first account administrator, owner of the organization Webship;',
    '`--add-users` invites the account developer (the role Developer, which may not invite), each @example.com,',
    'and makes the project Shop: its users Jane Customer and John Customer, the database Store with the table Orders and five rows, the bucket Documents with a file.',
    '`bash cmd-tools-appwrite-cli.sh <name>` says what the site is; `--appwrite-cli <task>` runs a task of the back end\'s own CLI in its API container (doctor, version),',
    '`--restart` restarts it, `--logs` shows its log, `--counts` says what it holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Appwrite step pack; `--run` runs the suite.',
    `For Appwrite work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the self-hosted edition: never a hosted service or a sign-in to any vendor service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
