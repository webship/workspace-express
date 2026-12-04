#!/usr/bin/env bash

# Express for the Webship Workspace: make an Express app (the step pack's own demo app at a line of Express, or an app
# from its repository), serve it with Node.js in a container of its own, and wire the Express step pack into the
# testing setup of that app.
#
# Placed by `plugins.sh --install express` in core/scripts/plugins/express/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers, never on the host: Node.js is the app's language, and the
# app runs in Node 24's official image (by its digest), its packages installed in the app's folder (app/node_modules)
# at the first start and kept after, in production mode, node as the container's main process under an init, so a stop
# reaches it (the demo closes its server on SIGTERM).
#
# The runtimes:
#   - DDEV (the default): a generic project; the app is a service of the project (.ddev/docker-compose.express.yaml),
#     and the router sends the project's address to it.
#   - Docker Compose, Podman and Kubernetes (--runtime docker, podman, kubernetes): the core's runtime layer
#     (webship/workspace#841): Node's image as the stack (rt_stack image), the app's server as the web container's own
#     (rt_serve).
# Lando and Docksal are not proven for it yet: asked for one, the builder says so and changes nothing.
#
# The project's folder: app/ (the app) and .webship-express/ (0700): the app's start command, the line, and for the
# demo its session secret (0600, made here, never in the code).
#
# Express has no database of its own: the plugin declares no database hook, and the row's Backup keeps the files. The
# demo keeps its accounts in memory while it runs: a restart forgets them, and the step pack registers them again.
#
# A project of this builder is recognised by its mark (.ddev/config.express.yaml on DDEV, `platform: express` in
# compose.yaml elsewhere), and these names are the ones the core's tools look for:
#   set_express_users          the default accounts                         (cmd-tools-add-users.sh <project> express)
#   add_express_users          register them through the demo's own form    (the same tool, and --add-users)
#   cancel_express_users       the demo has no way to stop an account: says so
#   testing_configure_express  the step pack in the testing stack           (cmd-tools-testing.sh <project>)

readonly EXPRESS_STEPS_PACKAGE='@webship-js/express-steps';
readonly EXPRESS_STEPS_VERSION='^2.0.0';

# The lines of Express the builder is proven with (the demo's exact packages, as the step pack pins them).
readonly EXPRESS_LINES='5.3.0 4.22.3';
readonly EXPRESS_DEFAULT_LINE='5.3.0';
readonly EXPRESS_SESSION_VERSION='1.19.0';

# Node 24's official image, pinned by digest (docker.io/library/node:24-bookworm-slim, Node 24.23.0).
readonly EXPRESS_NODE_IMAGE='docker.io/library/node@sha256:f3690d9da7fcdea20facb2f14f08cbd0f6e442164d8b4bae44f11e850597b48f';

# The port the app listens on, the app's folder, the builder's own folder.
readonly EXPRESS_PORT='3000';
readonly EXPRESS_APP='app';
readonly EXPRESS_OWN='.webship-express';
readonly EXPRESS_DEMO_START='node app.js';
readonly EXPRESS_RUNTIMES='ddev docker podman kubernetes';

# The default accounts, the ones a scenario signs in as: registered through the demo's own form.
function set_express_users() {
  users=(tester other);
  user_tester_name='webship-tester' ; user_tester_mail='tester@example.com' ; user_tester_password='dD.123123ddd' ;
  user_tester_fullname='' ; user_tester_role='user' ;
  user_other_name='webship-other' ; user_other_mail='other@example.com' ; user_other_password='dD.123123ddd' ;
  user_other_fullname='' ; user_other_role='user' ;
}

function express_runtime() {
  if declare -f runtime_of > /dev/null ; then runtime_of ; else echo 'ddev' ; fi
}

function express_url() {
  if declare -f rt_url > /dev/null ; then rt_url ; else echo "https://${PROJECT_NAME}.ddev.site" ; fi
}

function express_is_project() {
  local project_path="$1";
  [ -f "${project_path}/.ddev/config.express.yaml" ] && return 0 ;
  declare -f rt_is_platform > /dev/null && rt_is_platform "${project_path}" express ;
}

function express_app_service() {
  if [ "$(express_runtime)" = 'ddev' ] ; then echo 'express' ; else echo 'web' ; fi
}

# The command the app's container runs, from the project's root in it (/var/www/html): into app/, its packages when it
# has none (npm ci with a lock file, npm install without), then the app's start command, as the main process.
function express_serve_line() {
  echo "cd /var/www/html/${EXPRESS_APP} && export HOME=/tmp npm_config_cache=/tmp/.npm npm_config_update_notifier=false NODE_ENV=production PORT=${EXPRESS_PORT} SESSION_SECRET_FILE=/var/www/html/${EXPRESS_OWN}/session-secret && { [ -d node_modules ] || { if [ -f package-lock.json ] ; then npm ci --omit=dev --no-audit --no-fund ; else npm install --omit=dev --no-audit --no-fund ; fi ; } ; } && exec \$(cat ../${EXPRESS_OWN}/start)" ;
}

# The demo app in app/: the step pack's own (placed with the plugin), its package.json pinned to the line.
function express_get_demo() {
  local project_path="$1" line="$2" from="${WORKSPACE_SCRIPTS}/plugins/express" app ;
  app="${project_path}/${EXPRESS_APP}" ;
  for f in app.js app.css ; do
    [ -f "${from}/${f}" ] || { echo "${f} is not in ${from}: install the plugin (plugins.sh --install express)." ; return 1 ; } ;
  done
  mkdir -p "${app}/public" && cp "${from}/app.js" "${app}/app.js" && cp "${from}/app.css" "${app}/public/app.css" || return 1 ;
  printf '{\n  "name": "webship-express-demo",\n  "private": true,\n  "license": "MIT",\n  "dependencies": {\n    "express": "%s",\n    "express-session": "%s"\n  }\n}\n' \
    "${line}" "${EXPRESS_SESSION_VERSION}" > "${app}/package.json" ;
}

# The app from its repository, its folder in app/.
function express_get_source() {
  local project_path="$1" source="$2" ref="$3" app_path="$4" tmp app="${project_path}/${EXPRESS_APP}" ;
  echo "Getting the app: ${source}${ref:+ at ${ref}}${app_path:+, its folder ${app_path}/}" ;
  tmp="$(mktemp -d)" ;
  git clone --quiet --depth 1 ${ref:+--branch "${ref}"} "${source}" "${tmp}/source" < /dev/null \
    || { rm -rf "${tmp}" ; echo "The app could not be cloned from ${source}${ref:+ at ${ref}}." ; return 1 ; } ;
  mkdir -p "${app}" && cp -a "${tmp}/source/${app_path:+${app_path}/}." "${app}/" ;
  rm -rf "${tmp}" "${app:?}/.git" ;
  [ -f "${app}/package.json" ] || { echo "The app has no package.json in ${app_path:-its root}: name its folder with --path." ; return 1 ; } ;
}

# The builder's own files: the start command, the line, and the demo's session secret (made once, kept on later builds).
function express_write_own() {
  local project_path="$1" line="$2" start="$3" own ;
  own="${project_path}/${EXPRESS_OWN}" ;
  mkdir -p -m 700 "${own}" || return 1 ;
  ( umask 077
    [ -s "${own}/session-secret" ] || python3 -c 'import secrets; print(secrets.token_hex(32))' > "${own}/session-secret" ;
    printf '%s\n' "${start}" > "${own}/start" ;
    printf '%s\n' "${line}" > "${own}/line" ;
  ) ;
}

function express_write_ddev_config() {
  local project_path="$1" made="$2" demo="${3:-no}" from="${WORKSPACE_SCRIPTS}/plugins/express" ;
  if [ ! -f "${from}/docker-compose.express.yaml" ] ; then
    echo "docker-compose.express.yaml is not in ${from}: install the plugin (plugins.sh --install express)." ;
    return 1 ;
  fi
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cp "${from}/docker-compose.express.yaml" "${project_path}/.ddev/docker-compose.express.yaml" || return 1 ;
  printf 'EXPRESS_NODE_IMAGE=%s\n' "${EXPRESS_NODE_IMAGE}" > "${project_path}/.ddev/.env" || return 1 ;
  printf '%s\n' "# An Express app in this project: its service (docker-compose.express.yaml), Node's image in .env, the app in" \
    "# ../${EXPRESS_APP}/, the builder's files in ../${EXPRESS_OWN}/. Written by the Express builder of the workspace; build again" \
    "# rather than editing by hand." "# app: ${made}" > "${project_path}/.ddev/config.express.yaml" ;
  # The demo keeps its accounts in memory: every start begins with none, so every start says how to make them again.
  if [ "${demo}" = yes ] ; then
    printf '%s\n' 'hooks:' '  post-start:' \
      "    - exec-host: 'echo \"The demo app starts with no accounts (they are kept in memory): run cmd-tools-add-users.sh $(basename "${project_path}") express, or build with --add-users, to register them again.\"'" \
      >> "${project_path}/.ddev/config.express.yaml" ;
  fi
}

function express_runtime_config() {
  rt_claim express || return 1 ;
  rt_stack image "${EXPRESS_NODE_IMAGE}" || return 1 ;
  rt_serve "${EXPRESS_PORT}" "$(express_serve_line)" ;
}

# Wait until the app answers its front page (from inside its container), up to 4 minutes for a first start.
function express_wait() {
  local attempt ;
  for attempt in $(seq 1 120) ; do
    if ddev exec -s "$(express_app_service)" -d / "node -e \"fetch('http://127.0.0.1:${EXPRESS_PORT}/').then((r) => process.exit(r.status < 500 ? 0 : 1), () => process.exit(1))\"" < /dev/null > /dev/null 2>&1 ; then return 0 ; fi
    sleep 2 ;
  done
  echo "The app does not answer at its front page." ;
  return 1 ;
}

function express_build() {
  trim_project_name ;
  local base_url runtime line="${LINE:-${EXPRESS_DEFAULT_LINE}}" ;
  runtime="$(express_runtime)" ;
  case " ${EXPRESS_LINES} " in
    *" ${line} "*) ;;
    *) echo "Express ${line} is not a line this builder is proven with: ${EXPRESS_LINES}. Nothing was changed." ; exit 1 ;;
  esac
  if [ "${RUNTIME:-_none_}" != '_none_' ] && [ "${RUNTIME}" != "${runtime}" ] ; then
    echo "--runtime ${RUNTIME} needs a Webship Workspace with the container runtimes (webship/workspace#694): update the workspace, or build on DDEV." ;
    exit 1 ;
  fi
  case " ${EXPRESS_RUNTIMES} " in
    *" ${runtime} "*) ;;
    *) echo "An Express app builds on DDEV, Docker Compose, Podman and Kubernetes for now (--runtime ddev, docker, podman or kubernetes), not on ${runtime}: that runtime is not proven for it yet. Nothing was changed." ; exit 1 ;;
  esac
  local source="${SOURCE:-}" ref="${REF:-}" app_path="${APP_PATH:-}" start="${START:-}" ;
  if [ -n "${app_path}" ] && [ -z "${source}" ] ; then
    echo "--path names a folder of the repository given with --source: give --source too. Nothing was changed." ;
    exit 1 ;
  fi
  if [ -n "${source}" ] && [ -z "${start}" ] ; then
    echo "An app of your own needs its start command named with --start (for example: --start 'node server.js'). Nothing was changed." ;
    exit 1 ;
  fi
  if [[ "${app_path}" == /* ]] || [[ "/${app_path}/" == */../* ]] || [[ "${app_path}${source}${ref}${start}" == *"'"* ]] || [[ "${start}" =~ [\;\&\|\`\$\<\>] ]] ; then
    echo "--source, --ref, --path and --start take a repository, a branch or tag, a folder inside it, and a plain command. Nothing was changed." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  local demo=no made ;
  [ -z "${source}" ] && { demo=yes ; start="${EXPRESS_DEMO_START}" ; } ;
  if [ "${demo}" = yes ] ; then made="the step pack's demo app on Express ${line}" ; else made="${source}${ref:+ (${ref})}${app_path:+, ${app_path}/}" ; fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;
  drop_database ;
  rm -rf "${PROJECT_NAME:?}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  if [ "${demo}" = yes ] ; then express_get_demo "${project_path}" "${line}" || exit 1 ;
  else express_get_source "${project_path}" "${source}" "${ref}" "${app_path}" || exit 1 ; fi
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --auto < /dev/null || exit 1 ;
  base_url="$(express_url)" ;
  express_write_own "${project_path}" "${line}" "${start}" || exit 1 ;
  if [ "${runtime}" == 'ddev' ] ; then
    express_write_ddev_config "${project_path}" "${made}" "${demo}" || exit 1 ;
  else
    express_runtime_config || { echo "The app's stack could not be written through the runtime layer." ; exit 1 ; } ;
  fi

  if [ "${INSTALL}" == 'yes' ] || [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Starting the project: ${made}${runtime:+ on ${runtime}}, its packages installed at the first start." ;
    ddev_up start -y < /dev/null || exit 1 ;
    express_wait || exit 1 ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_express_users ;
      add_express_users || exit 1 ;
    fi
    echo "${doc_name} ${PROJECT_NAME} is served: ${made}, by Node.js." ;
    echo "Go to ${base_url}" ;
  else
    echo "${doc_name} ${PROJECT_NAME} is ready: ${made}." ;
    if [ "${runtime}" = 'ddev' ] ; then echo "Serve it with: cd ${PROJECT_NAME} && ddev start   (or build with --install)" ;
    else echo "Serve it with Start in its row of the dashboard (or build with --install)" ; fi
  fi
  [ "${LAUNCH}" == 'yes' ] && ddev launch ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

function express_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  if ! express_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a project of the Express builder." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Register the default accounts through the demo's own register form, from inside the app's container (the name and
# password on its input, never on a command line). The demo keeps them in memory while it runs: a restart forgets them.
function add_express_users() {
  express_enter_project || return 1 ;
  local user user_name user_password answer status=0 ;
  if [ "$(cat "${EXPRESS_OWN}/start" 2> /dev/null)" != "${EXPRESS_DEMO_START}" ] || [ ! -f "${EXPRESS_APP}/app.js" ] || ! grep -q 'webship-express-demo' "${EXPRESS_APP}/package.json" 2> /dev/null ; then
    echo "  The app is not the step pack's demo app: register its accounts its own way." ;
    cd ${WORKSPACE_ROOT}/${doc_name} ; return 0 ;
  fi
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_password="user_${user}_password";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "  User password: ${!user_password}";
    echo " ================================================================= ";
    answer="$(printf '%s\n%s\n' "${!user_name}" "${!user_password}" | ddev exec -s "$(express_app_service)" -d / "node -e \"
let input = ''; process.stdin.on('data', (d) => { input += d; }).on('end', async () => {
  const [username, password] = input.split('\\n');
  const r = await fetch('http://127.0.0.1:${EXPRESS_PORT}/register', { method: 'POST', redirect: 'manual', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ username, password }) });
  console.log(r.headers.get('location') === '/login' ? 'made' : 'there already');
});\"" 2> /dev/null | tail -1)" ;
    case "${answer}" in
      made|'there already') echo "  ${answer}." ;;
      *) echo "  not made." ; status=1 ;;
    esac
  done
  echo "  The demo keeps its accounts in memory while it runs: a restart forgets them, and the step pack registers them again." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

function cancel_express_users() {
  echo "  The demo app has no way to stop an account from signing in (a restart forgets them all): nothing was changed." ;
}

# ---------------------------------------------------------------------------------------------------------------------
# The step pack in the testing stack
# ---------------------------------------------------------------------------------------------------------------------

# The step pack in the testing stack of an app of this builder: the pack in package.json, its step definitions in
# cucumber.js after webship-js's own, the app's address where the scaffold has its placeholder, the accounts the
# scenarios name (worldParameters.users: tester and other, their passwords from the environment, the workspace's by
# default), and for the demo app its session cookie's name, the 404 and 500 its first feature asks for (by their
# address) and a first feature. Every part is skipped when it is already done.
function testing_configure_express() {
  local project_path="$1";
  express_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Express: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi
  local demo=no address ;
  [ "$(cat "${project_path}/${EXPRESS_OWN}/start" 2> /dev/null)" = "${EXPRESS_DEMO_START}" ] && grep -q 'webship-express-demo' "${project_path}/${EXPRESS_APP}/package.json" 2> /dev/null && demo=yes ;
  address="$(cd "${project_path}" && PROJECT_NAME="${PROJECT_NAME:-$(basename "${project_path}")}" express_url)" ;
  echo "Adding the Express step pack (${EXPRESS_STEPS_PACKAGE} ${EXPRESS_STEPS_VERSION}).";
  python3 - "${project_path}" "${EXPRESS_STEPS_PACKAGE}" "${EXPRESS_STEPS_VERSION}" "${demo}" "${address}" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, demo, address = sys.argv[1:6]

pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    entry = "'node_modules/%s/tests/step-definitions/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + entry + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + entry + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + entry)
    print('  cucumber.js: the step definitions of %s' % pack)

wp = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if wp and not re.search(r"^\s*users:\s*\{", src, re.M):
    indent = wp.group(1) + '  '
    users = ["users: {",
             "  tester: { username: process.env.EXPRESS_TESTER_USERNAME || 'webship-tester', password: process.env.EXPRESS_TESTER_PASSWORD || 'dD.123123ddd' },",
             "  other: { username: process.env.EXPRESS_OTHER_USERNAME || 'webship-other', password: process.env.EXPRESS_OTHER_PASSWORD || 'dD.123123ddd' },",
             "},"]
    src = src[:wp.end()] + '\n' + '\n'.join(indent + l for l in users) + src[wp.end():]
    print('  cucumber.js: the accounts tester and other (EXPRESS_TESTER_PASSWORD, EXPRESS_OTHER_PASSWORD)')
    wp = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)

if demo == 'yes' and wp and not re.search(r"^\s*express:\s*\{", src, re.M):
    indent = wp.group(1) + '  '
    src = src[:wp.end()] + '\n' + indent + "// The demo app's session cookie." + '\n' + indent + "express: { sessionCookie: 'webship.sid' }," + src[wp.end():]
    print("  cucumber.js: the demo's session cookie (webship.sid)")
    wp = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)

if demo == 'yes' and wp and 'webship-no-such-page' not in src:
    pattern = json.dumps('^Failed to load resource: the server responded with a status of (?:404 \\([^)]*\\) @ [^ ]+/webship-no-such-page|500 \\([^)]*\\) @ [^ ]+/boom)$')
    empty = re.search(r"(\bignore:\s*)(''|\"\"|null)", src)
    block = re.search(r"^([ \t]*)javascript:[ \t]*\{[ \t]*$", src, re.M)
    if empty:
        src = src[:empty.start(2)] + pattern + src[empty.end(2):]
    elif block:
        src = src[:block.end()] + '\n' + block.group(1) + '  ignore: ' + pattern + ',' + src[block.end():]
    else:
        indent = wp.group(1) + '  '
        src = src[:wp.end()] + '\n' + indent + "// The first feature loads a page the app does not have, and the demo's page that fails: their 404 and 500, by address." + '\n' + indent + 'javascript: { ignore: ' + pattern + ' },' + src[wp.end():]
    print('  cucumber.js: the 404 and the 500 the first feature asks for, let through by their address')

placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if address and placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the app (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF
  local feature="${WORKSPACE_SCRIPTS}/plugins/express/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    if [ "${demo}" = yes ] ; then
      mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" && echo "  tests/features/site.feature: a first feature for the demo app" ;
    else
      echo "  Express: the app is not the demo app, so no first feature is written: write one from what its pages show." ;
    fi
  fi
}
