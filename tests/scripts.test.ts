import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-appwrite.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. A site
 * of this plugin has the builder's .ddev/config.appwrite.yaml; `installed` says whether it was built with --install.
 */
function project(kind: 'appwrite' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'appwrite-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'appwrite') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.appwrite.yaml'), `web_environment:\n  - APPWRITE_SERVICE=http://appwrite\n  - APPWRITE_VERSION=2.8.1\n  - APPWRITE_URL=https://site1.ddev.site\n  - APPWRITE_INSTALLED=${installed}\n`);
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.20' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'appwrite');
  fs.mkdirSync(plugin, { recursive: true });
  for (const f of ['testing/site.feature', 'scripts/app/appwrite-site.py', 'scripts/app/appwrite-compose.py', 'scripts/app/nginx-site.conf']) {
    fs.copyFileSync(path.join(PKG, f), path.join(plugin, path.basename(f)));
  }
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines; what a command
 * gets on its standard input is recorded apart (DDEV_STDIN), the health check answers.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  case "$*" in',
    '    *appwrite-site.py*) cat >> "${DDEV_STDIN:-/dev/null}" ; echo "Accounts: administrator (Owner), developer (Developer)" ;;',
    '    *v1/health/version*) echo \'{"version":"2.8.1"}\' ;;',
    '    *) if [ ! -t 0 ] ; then cat > /dev/null ; fi ;;',
    '  esac',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: an administrator and a developer, each with its role, at example addresses', () => {
  const r = bash('set_appwrite_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; echo "${!n}|${!m}|${!p}|${!g}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'developer']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['Owner', 'Developer']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 10 && /\d/.test(password) && /[A-Za-z]/.test(password) && /[^A-Za-z0-9]/.test(password), 'a password the default password rules accept');
  }
});

test('the accounts are made by the site script in the web container, the password on its standard input and never on a command line', () => {
  const p = project('appwrite');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_appwrite_users ; add_appwrite_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DDEV_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.ok(fs.existsSync(path.join(p.dir, '.ddev', 'appwrite-site.py')), 'the site script is in the project, where the web container reads it');
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec python3 \/var\/www\/html\/\.ddev\/appwrite-site\.py accounts https:\/\/site1\.ddev\.site/, 'the site script talks to the site at its own address');
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'no password on a command line');
  const given = fs.readFileSync(stdin, 'utf8').split('\n').filter(Boolean);
  assert.ok(given.length >= 1 && given.every((l) => l === 'dD.123123ddd'), 'the password on the standard input of each run of the site script');
});

test('cancelling the default accounts runs the site script with cancel, and keeps the administrator', () => {
  const p = project('appwrite');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_appwrite_users ; cancel_appwrite_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /appwrite-site\.py cancel https:\/\/site1\.ddev\.site/);
  assert.doesNotMatch(r.stdout, /User name: administrator/, 'the first account stays');
});

test('a site built without --install has no default accounts: the tools say so and change nothing', () => {
  const p = project('appwrite', false);
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_appwrite_users ; add_appwrite_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /built without --install/);
  assert.ok(!fs.existsSync(log) || !/appwrite-site\.py/.test(fs.readFileSync(log, 'utf8')));
});

test('the claim file, the services from the installer\'s files and the web server: where the API answers, the caps, the volumes, the pass-on', () => {
  const p = project('appwrite');
  // What the back end's installer writes (in short): its compose file with pass-through settings, and its .env.
  const inst = path.join(p.dir, '.ddev', 'appwrite', 'installer');
  fs.mkdirSync(inst, { recursive: true });
  fs.writeFileSync(path.join(inst, 'docker-compose.yml'), [
    'services:',
    '  traefik:',
    '    image: traefik:3.8',
    '  appwrite:',
    '    image: ${_APP_IMAGE:-appwrite/appwrite}:${_APP_VERSION:-latest}',
    '    container_name: appwrite',
    '    networks: [appwrite]',
    '    environment:',
    '    - _APP_DOMAIN',
    '    - _APP_OPENSSL_KEY_V1',
    '    volumes:',
    '    - appwrite-uploads:/storage/uploads:rw',
    '    depends_on:',
    '      traefik:',
    '        condition: service_started',
    '      mariadb:',
    '        condition: service_healthy',
    '  mariadb:',
    '    image: mariadb:10.11',
    '    environment:',
    '    - MYSQL_PASSWORD=${_APP_DB_PASS}',
    '    volumes:',
    '    - appwrite-mariadb:/var/lib/mysql:rw',
    '  clickhouse:',
    '    image: clickhouse/clickhouse-server:26.4.3-alpine',
    '    volumes:',
    '    - ./clickhouse-config.xml:/etc/clickhouse-server/config.d/appwrite.xml:ro',
    'volumes:',
    '  appwrite-uploads:',
    '  appwrite-mariadb:',
    '',
  ].join('\n'));
  fs.writeFileSync(path.join(inst, '.env'), '_APP_IMAGE="appwrite/appwrite"\n_APP_VERSION="2.8.1"\n_APP_DOMAIN="localhost"\n_APP_OPENSSL_KEY_V1="a$secret"\n_APP_DB_PASS="dbpass"\n');
  fs.writeFileSync(path.join(inst, 'clickhouse-config.xml'), '<clickhouse/>\n');
  const r = bash(`appwrite_write_ddev_config "${p.dir}" 2.8.1 https://mysite.ddev.site true`, { WORKSPACE_SCRIPTS: p.scripts });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const claim = fs.readFileSync(path.join(p.dir, '.ddev', 'config.appwrite.yaml'), 'utf8');
  assert.match(claim, /^  - APPWRITE_SERVICE=http:\/\/appwrite$/m);
  assert.match(claim, /^  - APPWRITE_URL=https:\/\/mysite\.ddev\.site$/m);
  assert.match(claim, /^  - APPWRITE_INSTALLED=true$/m);
  const file = path.join(p.dir, '.ddev', 'docker-compose.appwrite.yaml');
  const compose = fs.readFileSync(file, 'utf8');
  assert.strictEqual(fs.statSync(file).mode & 0o077, 0, 'the services\' file holds the secrets of the build: the user\'s only');
  assert.match(compose, /image: appwrite\/appwrite:2\.8\.1/, 'the release the installer wrote');
  assert.doesNotMatch(compose, /traefik/, 'the installer\'s own proxy is left out');
  assert.match(compose, /- _APP_DOMAIN=mysite\.ddev\.site/, 'the site\'s own address');
  assert.match(compose, /- _APP_OPENSSL_KEY_V1=a\$\$secret/, 'a value with a dollar is kept as it is');
  assert.match(compose, /- MYSQL_PASSWORD=dbpass/);
  assert.match(compose, /mem_limit: 1g/);
  assert.match(compose, /mem_limit: 768m/);
  assert.match(compose, /container_name: ddev-\$\{DDEV_SITENAME\}-appwrite/);
  assert.match(compose, /name: ddev-\$\{DDEV_SITENAME\}-appwrite-uploads/, 'the files in a volume of the project, removed with it');
  assert.match(compose, /\.\/appwrite\/clickhouse-config\.xml:/, 'a file of the installer goes with the project');
  assert.doesNotMatch(compose, /dD\.123123ddd/, 'no account password in the project\'s files');
  const nginx = fs.readFileSync(path.join(p.dir, '.ddev', 'nginx_full', 'nginx-site.conf'), 'utf8');
  assert.match(nginx, /proxy_pass http:\/\/\$api:80;/);
  const base = bash(`cd "${p.dir}" && appwrite_base_url .`);
  assert.strictEqual(base.stdout.trim(), 'https://mysite.ddev.site');
});

test('the builder refuses a release that is not a tag, a bad name, and --add-users without --install, before it changes anything', () => {
  const p = project('appwrite');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const tag = bash(`${fn} appwrite_build`, { ...env, PROJECT_NAME: 'site2', APPWRITE_VERSION: 'latest' });
  assert.notStrictEqual(tag.status, 0);
  assert.match(tag.stdout, /takes a release tag of the official image such as 2\.8\.1/);
  const users = bash(`${fn} appwrite_build`, { ...env, PROJECT_NAME: 'site2', ADD_USERS: 'yes', INSTALL: '' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  const name = bash(`${fn} appwrite_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [tag, users, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the testing hook adds the pack, the manager, the browser messages and the users registry, once', () => {
  const p = project('appwrite');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_appwrite "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/appwrite-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/appwrite-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /manager: process\.env\.MANAGER \|\| 'administrator',/);
  assert.doesNotMatch(cucumber, /workspace:/);
  assert.match(cucumber, /ignore: 'status of \(400\|401\|404\|409\|501\)\|Sign \(in\|up\) error'/, 'the browser messages that are not the app\'s fault');
  assert.match(cucumber, /mailUrl: process\.env\.MAIL_URL \|\| 'https:\/\/site1\.ddev\.site:8026',/, 'the mail catcher of the project');
  assert.match(cucumber, /administrator: \{ name: 'administrator', email: process\.env\.CMS_ADMINISTRATOR_EMAIL \|\| 'administrator@example\.com', password: process\.env\.CMS_ADMINISTRATOR_PASSWORD \|\| 'dD\.123123ddd' \},/);
  assert.match(cucumber, /developer: \{ name: 'developer', email: process\.env\.CMS_DEVELOPER_EMAIL \|\| 'developer@example\.com'/);
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the site');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /When I log in with the "developer" user/, 'a first feature');
  assert.match(first.stdout, /the default accounts are in the site \(administrator developer\), with the project Shop/);
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_appwrite "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_appwrite "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
