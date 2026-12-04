/**
 * Express for Webship Workspace: a plugin for Express apps.
 *
 * What the package carries is placed by the installer from the manifest: the builder in the sites folders, its
 * functions, argparse and machine files (the project's compose service on DDEV, the step pack's demo app, a first
 * feature) under core/scripts/plugins/express/, its AI items (ai/) in the AI folders. The builder makes an Express app
 * (the step pack's demo app at a line of Express, or an app from its repository) and serves it with Node.js in Node's
 * own image, in production mode. The step pack (@webship-js/express-steps) goes into the testing setup of such an app
 * with the core's `cmd-tools-testing.sh <project>`. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name, which its functions are named after. */
export const PLATFORM = 'express';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-express-project.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['express-builder', 'express-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['express-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['express-test'];

/** The prompts the installer places in the AI Prompts folder: whole launch commands for a new session. */
export const PROMPTS = ['express-build-and-test', 'express-scenarios-for-a-project'];

/** What the assistant is told about Express in this workspace. */
export function assistantContext(): string {
  return [
    'Express (a plugin, @webship.co/workspace-express): its builder makes an Express app and serves it with Node.js in Node 24\'s own image,',
    'with `bash cmd-express-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos), at https://<name>.ddev.site:',
    'the step pack\'s demo app (accounts, Express\'s own refusal pages, static files, a session) at Express 5.3.0, or `--line 4.22.3`, or an app of',
    'your own with --source, --ref, --path and --start (its start command; it listens on PORT, 3000). Its packages are installed in the app\'s folder',
    'at the first start; Node.js runs in the app\'s container, never on the machine, in production mode. Express has no database of its own: the',
    'row\'s Backup keeps the files. --add-users registers webship-tester and webship-other through the demo\'s form (kept in memory while it runs).',
    '`--runtime docker`, `podman` or `kubernetes` builds it on Docker Compose, Podman or a Kubernetes cluster instead.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the step pack @webship-js/express-steps on such an app: its steps sign in through',
    'the app\'s forms, read its flash messages, Express\'s own answers (404, 500 with no stack trace, the body parsers\' 400 and 413, 406),',
    'redirects, static files\' caching and 304, headers, and the session cookie\'s flags.',
    `For building or fixing an Express app, hand over to the agent \`${AGENTS[0]}\`; for testing one, to \`${AGENTS[1]}\`.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <project>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never run node, npm or npx on the host for a project.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
