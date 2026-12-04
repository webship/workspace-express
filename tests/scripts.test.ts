import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-express.sh');
const STAND_INS = path.join(PKG, 'tests', 'fixtures', 'stand-ins.sh');
const read = (f: string) => fs.readFileSync(path.join(PKG, f), 'utf8');
const tmp = (name: string) => fs.mkdtempSync(path.join(os.tmpdir(), `express-${name}-`));
const NODE = 'docker.io/library/node@sha256:f3690d9da7fcdea20facb2f14f08cbd0f6e442164d8b4bae44f11e850597b48f';

// The cucumber.js webship-js 2.0.19 scaffolds (bin/init-webship.js), as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    timeout: 30000,
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
      selectors: {
        css: {},
      },
    },
  },
};
`;

/** Run bash with the stand-ins and the plugin's functions sourced; every call of a stand-in is written to LOG. */
function bash(script: string, env: Record<string, string> = {}) {
  const dir = tmp('run');
  const log = path.join(dir, 'calls.log');
  const r = spawnSync('bash', ['-c', `source ${STAND_INS}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', cwd: env.CWD || dir, env: { ...process.env, LOG: log, ...env } });
  const calls = fs.existsSync(log) ? fs.readFileSync(log, 'utf8') : '';
  return { status: r.status, stdout: r.stdout, stderr: r.stderr, calls, dir };
}

/** A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. */
function project(kind: 'demo' | 'own' | 'drupal', scaffold = SCAFFOLD) {
  const root = tmp('plugin');
  const dir = path.join(root, 'dev', 'app1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: app1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind !== 'drupal') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.express.yaml'), '# An Express app in this project.\n');
    fs.mkdirSync(path.join(dir, '.webship-express'));
    fs.writeFileSync(path.join(dir, '.webship-express', 'start'), kind === 'demo' ? 'node app.js\n' : 'node server.js\n');
    fs.mkdirSync(path.join(dir, 'app'));
    fs.writeFileSync(path.join(dir, 'app', 'package.json'), JSON.stringify({ name: kind === 'demo' ? 'webship-express-demo' : 'own-app' }));
    if (kind === 'demo') fs.writeFileSync(path.join(dir, 'app', 'app.js'), '// the demo\n');
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), scaffold);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'app1', devDependencies: { 'webship-js': '^2.0.20' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plug = path.join(scripts, 'plugins', 'express');
  fs.mkdirSync(plug, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing', 'site.feature'), path.join(plug, 'site.feature'));
  fs.copyFileSync(path.join(PKG, 'scripts', 'docker-compose.express.yaml'), path.join(plug, 'docker-compose.express.yaml'));
  fs.copyFileSync(path.join(PKG, 'demo', 'app.js'), path.join(plug, 'app.js'));
  fs.copyFileSync(path.join(PKG, 'demo', 'public', 'app.css'), path.join(plug, 'app.css'));
  return { root, dir, scripts };
}

function loadConfig(file: string, env: Record<string, string> = {}) {
  const r = spawnSync(process.execPath, ['-e', 'process.stdout.write(JSON.stringify(require(process.argv[1])))', file], { encoding: 'utf8', env: { ...process.env, ...env } });
  assert.strictEqual(r.status, 0, r.stderr);
  return JSON.parse(r.stdout);
}

test('the default accounts: two, registered through the demo\'s own form, with the workspace\'s password', () => {
  const r = bash('set_express_users ; echo "${users[*]}|${user_tester_name}|${user_other_name}"');
  assert.strictEqual(r.stdout.trim(), 'tester other|webship-tester|webship-other');
});

test('the testing hook adds the step pack, the accounts, the demo\'s cookie, its two refusals by address, the address and a first feature, once', () => {
  const { dir, scripts } = project('demo');
  const r = bash(`testing_configure_express ${dir}`, { WORKSPACE_SCRIPTS: scripts, PROJECT_NAME: 'app1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.strictEqual(JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8')).devDependencies['@webship-js/express-steps'], '^2.0.0');
  const config = loadConfig(path.join(dir, 'cucumber.js')).default;
  assert.ok(config.require.includes('node_modules/@webship-js/express-steps/tests/step-definitions/*.js'));
  assert.deepStrictEqual(Object.keys(config.worldParameters.users), ['tester', 'other']);
  assert.strictEqual(config.worldParameters.express.sessionCookie, 'webship.sid');
  assert.strictEqual(config.worldParameters.launchUrl, 'https://app1.ddev.site');
  const re = new RegExp(config.worldParameters.javascript.ignore);
  assert.ok(re.test('Failed to load resource: the server responded with a status of 404 (Not Found) @ https://app1.ddev.site/webship-no-such-page'));
  assert.ok(re.test('Failed to load resource: the server responded with a status of 500 (Internal Server Error) @ https://app1.ddev.site/boom'));
  assert.ok(!re.test('Failed to load resource: the server responded with a status of 500 (Internal Server Error) @ https://app1.ddev.site/other'));
  assert.ok(fs.existsSync(path.join(dir, 'tests', 'features', 'site.feature')));
  const again = bash(`testing_configure_express ${dir}`, { WORKSPACE_SCRIPTS: scripts, PROJECT_NAME: 'app1' });
  assert.doesNotMatch(again.stdout, /cucumber\.js:|package\.json:|site\.feature/, 'a second run adds nothing');
});

test('an app of your own gets the step pack and the accounts, no first feature, no demo cookie and no allowed error', () => {
  const { dir, scripts } = project('own');
  const r = bash(`testing_configure_express ${dir}`, { WORKSPACE_SCRIPTS: scripts, PROJECT_NAME: 'app1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.ok(!fs.existsSync(path.join(dir, 'tests', 'features', 'site.feature')));
  const text = fs.readFileSync(path.join(dir, 'cucumber.js'), 'utf8');
  assert.doesNotMatch(text, /webship\.sid|webship-no-such-page/);
});

test('the testing hook waits for the testing stack, and leaves any other project alone', () => {
  const { dir, scripts } = project('drupal');
  const r = bash(`testing_configure_express ${dir}`, { WORKSPACE_SCRIPTS: scripts });
  assert.strictEqual(r.status, 0);
  assert.strictEqual(r.stdout, '');
});

test('a new demo app on DDEV: the pack\'s demo, its packages pinned to the line, a session secret of its own, Node by digest, started, its accounts registered', () => {
  const { root, scripts } = project('drupal');
  const r = bash('express_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app2', INSTALL: 'yes', ADD_USERS: 'yes', LINE: '4.22.3' });
  assert.strictEqual(r.status, 0, r.stdout + r.stderr);
  const dir = path.join(root, 'dev', 'app2');
  const pkg = JSON.parse(fs.readFileSync(path.join(dir, 'app', 'package.json'), 'utf8'));
  assert.deepStrictEqual(pkg.dependencies, { express: '4.22.3', 'express-session': '1.19.0' });
  assert.ok(fs.existsSync(path.join(dir, 'app', 'app.js')) && fs.existsSync(path.join(dir, 'app', 'public', 'app.css')));
  const own = path.join(dir, '.webship-express');
  assert.strictEqual(fs.statSync(own).mode & 0o777, 0o700);
  assert.strictEqual(fs.statSync(path.join(own, 'session-secret')).mode & 0o777, 0o600);
  assert.match(fs.readFileSync(path.join(own, 'session-secret'), 'utf8'), /^[0-9a-f]{64}\n$/);
  assert.ok(!r.stdout.includes(fs.readFileSync(path.join(own, 'session-secret'), 'utf8').trim()), 'the secret is never shown');
  assert.strictEqual(fs.readFileSync(path.join(own, 'start'), 'utf8').trim(), 'node app.js');
  assert.strictEqual(fs.readFileSync(path.join(dir, '.ddev', '.env'), 'utf8'), `EXPRESS_NODE_IMAGE=${NODE}\n`);
  assert.match(r.calls, /ddev config --project-type=generic --webserver-type=generic --docroot= --project-name=app2 --omit-containers=db --auto/);
  assert.match(r.calls, /ddev start -y/);
  assert.match(r.stdout, /webship-tester[\s\S]*made\./);
  // Every DDEV start of the demo says how to register its accounts again (they are kept in memory).
  const mark = fs.readFileSync(path.join(dir, '.ddev', 'config.express.yaml'), 'utf8');
  assert.match(mark, /^hooks:\n  post-start:\n    - exec-host: 'echo "The demo app starts with no accounts \(they are kept in memory\): run cmd-tools-add-users\.sh app2 express, or build with --add-users, to register them again\."'$/m);
  // The mark is a DDEV config file: it must stay YAML a parser reads.
  // (Where Python has a YAML parser: CI's runners and the workspace's machines do.)
  if (spawnSync('python3', ['-c', 'import yaml']).status === 0) {
    const yaml = spawnSync('python3', ['-c', 'import sys, yaml; d = yaml.safe_load(open(sys.argv[1])); print(d["hooks"]["post-start"][0]["exec-host"])', path.join(dir, '.ddev', 'config.express.yaml')], { encoding: 'utf8' });
    assert.match(yaml.stdout, /^echo "The demo app starts with no accounts/, yaml.stderr);
  }
});

test('an app of your own: its repository, --start required, a plain command only', () => {
  const { root, scripts } = project('drupal');
  let r = bash('express_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app3', SOURCE: 'https://example.org/app.git' });
  assert.strictEqual(r.status, 1);
  assert.match(r.stdout, /--start/);
  r = bash('express_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app3', SOURCE: 'https://example.org/app.git', START: 'node server.js; rm -rf /' });
  assert.strictEqual(r.status, 1);
  assert.doesNotMatch(r.calls, /git clone/);
  r = bash('express_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app3', SOURCE: 'https://example.org/app.git', START: 'node server.js' });
  assert.strictEqual(r.status, 0, r.stdout + r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(root, 'dev', 'app3', '.webship-express', 'start'), 'utf8').trim(), 'node server.js');
  assert.doesNotMatch(fs.readFileSync(path.join(root, 'dev', 'app3', '.ddev', 'config.express.yaml'), 'utf8'), /hooks:/, 'an app of its own keeps its accounts its own way');
  assert.ok(!fs.existsSync(path.join(root, 'dev', 'app3', 'app', '.git')));
});

test('an unproven line, a bad name or an unproven runtime stop the build before anything is made', () => {
  const { root, scripts } = project('drupal');
  for (const env of [{ LINE: '3.0.0' }, { PROJECT_NAME: 'Bad_Name' }] as Record<string, string>[]) {
    const r = bash('express_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app4', ...env });
    assert.strictEqual(r.status, 1, JSON.stringify(env));
    assert.doesNotMatch(r.calls, /drop_database|ddev config/);
  }
  const r = bash('runtime_of() { echo lando ; } ; express_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app4' });
  assert.match(r.stdout, /not proven for it yet/);
});

for (const rt of ['docker', 'podman']) {
  test(`on ${rt}: Node's image as the stack, the app's server from its folder; never a ddev.site`, () => {
    const { root, scripts } = project('drupal');
    const stubs = `runtime_of() { echo ${rt} ; } ; rt_url() { echo http://127.0.0.1:8600 ; } ; rt_claim() { echo "rt_claim $*" >> "$LOG" ; } ; rt_stack() { echo "rt_stack $*" >> "$LOG" ; } ; rt_serve() { echo "rt_serve $*" >> "$LOG" ; } ;`;
    const r = bash(`${stubs} express_build`, { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app5' });
    assert.strictEqual(r.status, 0, r.stdout + r.stderr);
    assert.match(r.calls, /^rt_claim express$/m);
    assert.match(r.calls, new RegExp(`^rt_stack image ${NODE.replace(/[.]/g, '\\.')}$`, 'm'));
    assert.match(r.calls, /^rt_serve 3000 cd \/var\/www\/html\/app && export .*NODE_ENV=production PORT=3000 SESSION_SECRET_FILE=\/var\/www\/html\/\.webship-express\/session-secret .*exec \$\(cat \.\.\/\.webship-express\/start\)$/m);
    assert.doesNotMatch(r.calls + r.stdout, /ddev\.site/);
  });
}

test('the first feature names no framework in the words of a step', () => {
  const steps = read('testing/site.feature').split('\n').filter((l) => /^\s*(Given|When|Then|And|But) /.test(l));
  assert.ok(steps.length >= 8);
  for (const s of steps) assert.doesNotMatch(s, /express/i, s);
});
