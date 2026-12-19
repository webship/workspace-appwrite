#!/usr/bin/env bash

# Appwrite for the Webship Workspace: build a site of the open-source back end (its self-hosted edition, from the
# official images), make its default accounts and its test data through its own API, run its own CLI tasks, and wire
# its step pack into the testing setup.
#
# Placed by `plugins.sh --install appwrite` in core/scripts/plugins/appwrite/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers (DDEV by default), never on the host: the back end's own
# installer (its image, run with --no-start) writes the compose file and the settings of the release, and
# appwrite-compose.py turns them into services of the project, each capped in memory (about 2 GB in all), leaving out
# what a test site does not need (the installer's own proxy, the MQTT gateway, the runtimes of functions and sites, the
# optional AI services). The project's web server passes the requests on. The site's mail goes to the project's mail
# catcher. No public domain, no hosted service, no account of the vendor.
#
# DDEV has no project type for Appwrite, so a site of this plugin is a generic project that the plugin claims with a
# file of its own (.ddev/config.appwrite.yaml, written by the builder: the address of the API for the web container,
# the release, whether it was installed), and four names are the ones the core's tools look for:
#   set_appwrite_users          the default accounts                              (cmd-tools-add-users.sh <project> appwrite)
#   add_appwrite_users          make them through the site's own API              (the same tool, and --add-users of the builder)
#   cancel_appwrite_users       remove them from the organization again           (cmd-tools-cancel-users.sh <project> appwrite)
#   testing_configure_appwrite  the step pack in the testing stack                (cmd-tools-testing.sh <project>)

# The step pack an Appwrite site is tested with, and the release line it is required at.
readonly APPWRITE_STEPS_PACKAGE='@webship-js/appwrite-steps';
readonly APPWRITE_STEPS_VERSION='^2.0.0';

# The release of the official image the builder makes a site at when none is asked for (the current one), where the
# project lives in the web container, and the address of the API for the web container.
readonly APPWRITE_DEFAULT_VERSION='2.8.1';
readonly APPWRITE_ROOT='/var/www/html';
readonly APPWRITE_SERVICE='http://appwrite';

# The default accounts, the ones a scenario logs in as: each signs in with its email address. Accounts are
# configuration: administrator is the console's first account (the owner of the organization "Webship"), developer is
# invited by it with the role Developer. A test suite never creates or deletes one.
function set_appwrite_users() {
  users=(administrator developer);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Owner' ;
  user_developer_role='Developer' ;
}

# Is this folder an Appwrite site of this plugin? The builder leaves .ddev/config.appwrite.yaml in it.
function appwrite_is_project() {
  [ -f "$1/.ddev/config.appwrite.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function appwrite_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! appwrite_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not an Appwrite site of this plugin (it has no .ddev/config.appwrite.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site of a project installed with the workspace's first account (built with --install)?
function appwrite_is_installed() {
  grep -q '^  - APPWRITE_INSTALLED=true$' "${1:-.}/.ddev/config.appwrite.yaml" 2>/dev/null ;
}

# The back end's own installer, its image run with --no-start: it writes the compose file and the .env of the release
# (new secrets for each build) into <project>/.ddev/appwrite/installer, and starts nothing. DO_NOT_TRACK keeps its
# install report at home. The files it writes as root become the user's, through a container (no sudo).
function appwrite_installer_files() {
  local project_path="$1" version="$2" host="$3" ;
  local dir="${project_path}/.ddev/appwrite/installer" ;
  mkdir -p "${dir}" || return 1 ;
  docker run --rm -e DO_NOT_TRACK=1 -v "${dir}:/usr/src/code/appwrite:rw" --entrypoint=install \
    "appwrite/appwrite:${version}" --interactive=N --no-start=true --database=mariadb --topology=combined \
    --domain="${host}" < /dev/null > /dev/null || return 1 ;
  docker run --rm -v "${dir}:/data" --entrypoint=chown "appwrite/appwrite:${version}" -R "$(id -u):$(id -g)" /data \
    < /dev/null > /dev/null 2>&1 || true ;
  chmod 600 "${dir}/.env" ;
}

# What the container tool is told about the site: the services of the release from the installer's files, capped in
# memory, with their data in volumes of the project; the project's web server passes the requests on (the live
# connection, the API, the console). .ddev/config.appwrite.yaml is also the plugin's claim on the project: it tells the
# web container where the API answers and which release it runs.
function appwrite_write_ddev_config() {
  local project_path="$1" version="$2" base_url="$3" install="$4" ;
  local host="${base_url#https://}" ;
  local plugin="${WORKSPACE_SCRIPTS}/plugins/appwrite" ;
  mkdir -p "${project_path}/.ddev/nginx_full" || return 1 ;
  cat > "${project_path}/.ddev/config.appwrite.yaml" <<YAMLEOF
# Appwrite in this project, and the claim of the workspace's Appwrite plugin on it. Written by the Appwrite builder of
# the workspace; build again rather than editing by hand. The back end's services are in
# .ddev/docker-compose.appwrite.yaml; the web container passes every request on to them
# (.ddev/nginx_full/nginx-site.conf) and reads where the API answers here.
web_environment:
  - APPWRITE_SERVICE=${APPWRITE_SERVICE}
  - APPWRITE_VERSION=${version}
  - APPWRITE_URL=${base_url}
  - APPWRITE_INSTALLED=${install}
YAMLEOF
  python3 "${plugin}/appwrite-compose.py" "${project_path}/.ddev/appwrite/installer" "${project_path}/.ddev" \
    "_APP_DOMAIN=${host}" "_APP_DOMAIN_TARGET=${host}" "_APP_CONSOLE_URL=${base_url}" \
    _APP_WORKER_PER_CORE=1 _APP_OPTIONS_ABUSE=disabled _APP_EMBEDDING=disabled _APP_CONSOLE_SESSION_ALERTS=disabled \
    _APP_SMTP_HOST=web _APP_SMTP_PORT=1025 _APP_SMTP_SECURE= \
    "_APP_SYSTEM_EMAIL_NAME=Webship test site" _APP_SYSTEM_EMAIL_ADDRESS=noreply@example.com \
    _APP_SYSTEM_TEAM_EMAIL=team@example.com _APP_SYSTEM_SECURITY_EMAIL_ADDRESS=certs@example.com > /dev/null || return 1 ;
  cp "${plugin}/nginx-site.conf" "${project_path}/.ddev/nginx_full/nginx-site.conf" ;
}

# The site's own address, as the project's claim says it.
function appwrite_base_url() {
  sed -n 's/^  - APPWRITE_URL=//p' "${1:-.}/.ddev/config.appwrite.yaml" ;
}

# Wait until the API answers its health check and the console its first page, from inside the web container. The first
# start makes the site's databases and takes a minute or two.
function appwrite_wait() {
  local attempt ;
  for attempt in $(seq 1 200) ; do
    if ddev exec "curl -fsS ${APPWRITE_SERVICE}/v1/health/version" < /dev/null 2>/dev/null | grep -q 'version' \
      && ddev exec "curl -fsS -o /dev/null http://appwrite-console:3000/" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 3 ;
  done
  echo "The site did not come up; the end of its log:" ;
  ddev logs -s appwrite --tail 60 < /dev/null 2>/dev/null ;
  return 1 ;
}

# The site's own API, by the site script run in the web container through the project's address (the web container
# answers it itself), with the project's mail catcher beside it: `first`, `accounts`, `cancel`, `counts` or `tidy`. The
# password goes on standard input, never on a command line.
function appwrite_site_api() {
  local command="$1" base_url password ;
  base_url="$(appwrite_base_url .)" ;
  local plugin="${WORKSPACE_SCRIPTS}/plugins/appwrite" ;
  if [ ! -f "${plugin}/appwrite-site.py" ] ; then
    echo "appwrite-site.py is not in ${plugin}: install the plugin (plugins.sh --install appwrite)." ;
    return 1 ;
  fi
  cp "${plugin}/appwrite-site.py" .ddev/ || return 1 ;
  set_appwrite_users ;
  password="user_administrator_password" ;
  printf '%s\n' "${!password}" | ddev exec "python3 ${APPWRITE_ROOT}/.ddev/appwrite-site.py ${command} ${base_url}" ;
}

# The release the site runs, as its API says it.
function appwrite_versions() {
  local version ;
  version="$(ddev exec "curl -fsS ${APPWRITE_SERVICE}/v1/health/version" < /dev/null 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])' 2>/dev/null)" ;
  echo "Appwrite ${version:-$(sed -n 's/^  - APPWRITE_VERSION=//p' .ddev/config.appwrite.yaml)} (self-hosted)" ;
}

# Build an Appwrite site from nothing: the project, the services of the release; with --install the first account
# administrator and the organization "Webship", with --add-users the account developer (invited with the role
# Developer) and the project "Shop" with its test data.
function appwrite_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${APPWRITE_VERSION:-${APPWRITE_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--appwrite-version takes a release tag of the official image such as ${APPWRITE_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts are invited by the workspace's first account." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/public" ;
  cd "${project_path}" || exit 1 ;

  # A generic project whose web server passes every request on: no database container of the container tool's own
  # (the site's databases are services of the project), the Node.js of the workspace rule for a test suite run in the
  # web container.
  ddev config --project-type=generic --webserver-type=nginx-fpm --docroot=public --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  echo "The back end's own installer writes the services of release ${version} (its image appwrite/appwrite, about 0.7 GB, is pulled the first time)." ;
  appwrite_installer_files "${project_path}" "${version}" "${PROJECT_NAME}.ddev.site" || exit 1 ;
  appwrite_write_ddev_config "${project_path}" "${version}" "${base_url}" "${install}" || exit 1 ;

  echo "Starting the project: the images of the services (about 6 GB in all, the console's 2 GB) are pulled the first time." ;
  ddev_up start -y < /dev/null || exit 1 ;
  echo "Waiting for the site: it makes its databases on the first start." ;
  appwrite_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" != 'yes' ] ; then
    echo "Making the first account administrator and the organization through the site's API." ;
    appwrite_site_api first || { echo "The first account could not be made." ; exit 1 ; } ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Making the default accounts and the project Shop through the site's API." ;
    appwrite_site_api accounts || { echo "The default accounts could not be made." ; exit 1 ; } ;
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(appwrite_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator (Owner), developer (Developer), each @example.com with the workspace's shared password; the test project: Shop." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "The first account: administrator with the workspace's shared password; add the others with cmd-tools-appwrite-cli.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The site as it comes (built without --install): its console asks for a first account at ${base_url}/sign-up." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's own API (an account that is a member already keeps its place and gets
# its role back), with the project Shop and its test data.
function add_appwrite_users() {
  appwrite_enter_project || return 1 ;
  if ! appwrite_is_installed ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_password user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  { appwrite_wait > /dev/null && appwrite_site_api accounts ; } || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Remove the default account developer from the organization through the site's API; the first account stays.
function cancel_appwrite_users() {
  appwrite_enter_project || return 1 ;
  if ! appwrite_is_installed ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    [ "${user}" == 'administrator' ] && continue ;
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  appwrite_site_api cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-appwrite-cli.sh does: the first of --appwrite-cli, --restart, --logs, --counts, --tidy, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function appwrite_cli_tool() {
  trim_project_name ;
  appwrite_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${APPWRITE_CLI}" == '_none_' ] ; then
    ddev exec -s appwrite "${APPWRITE_CLI}" < /dev/null ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    ddev restart < /dev/null > /dev/null && appwrite_wait || exit 1 ;
    echo "${PROJECT_NAME} is running again: $(appwrite_versions)." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s appwrite --tail 200 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    appwrite_site_api counts ;
  elif [ "${TIDY}" == 'yes' ] ; then
    appwrite_site_api tidy ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_appwrite_users ;
    add_appwrite_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_appwrite_users ;
    cancel_appwrite_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(appwrite_versions)" ;
    echo "  the console:         $(appwrite_base_url .)" ;
    echo "  the API:             $(appwrite_base_url .)/v1" ;
    echo "  the mail catcher:    $(appwrite_base_url .):8026" ;
    if appwrite_is_installed ; then
      echo "Accounts (each @example.com, the workspace's shared password):" ;
      echo "  administrator (Owner of the organization Webship), developer (Developer)" ;
      echo "  (cmd-tools-appwrite-cli.sh ${PROJECT_NAME} --counts says what the site holds)" ;
    else
      echo "  the site as it comes (built without --install): no accounts; its console asks for a first one" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of an Appwrite site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the manager account of the clean-up, the
# browser messages that are not the app's fault, and the users registry of the default accounts (a handle a scenario
# reads, mapped to an account), and writes a first feature when the project has none of its own. Every part is skipped when it is
# already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_appwrite() {
  local project_path="$1";
  appwrite_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Appwrite: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Appwrite step pack (${APPWRITE_STEPS_PACKAGE} ${APPWRITE_STEPS_VERSION}).";
  set_appwrite_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${APPWRITE_STEPS_PACKAGE}" "${APPWRITE_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that removes what a scenario made (rows, users and files named \"Webship test ...\"), through the site's API.",
        pad + "manager: process.env.MANAGER || 'administrator',",
        pad + "// The mail catcher's API (Mailpit) of the project, for the mails the site sends.",
        pad + "mailUrl: process.env.MAIL_URL || '%s:8026'," % address,
    ]
    print('  cucumber.js: the manager account of the clean-up and the mail catcher')
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Not the app's fault, so left out: a visitor's page asks the site who is signed in and gets 401, every page of a",
        pad + "// self-hosted console asks for its plans and gets 404 (a database page for its migrations), and the refusals a suite",
        pad + "// tests answer 400, 401, 409 or 501 and log \"Sign in error\" or \"Sign up error\".",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of (400|401|404|409|501)|Sign (in|up) error', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-appwrite-cli.sh --add-users). Override one with %s_<HANDLE>_EMAIL and _PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { name: '%s', email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, handle, env, mail, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/appwrite/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the accounts and the test project" ;
  fi

  # The scenarios log in as the default accounts and use the test project: make sure a site with its first account has
  # them, once it answers again (installing the webship-js add-on restarts the project, and the site with it).
  if appwrite_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && appwrite_wait > /dev/null 2>&1 && appwrite_site_api accounts > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]}), with the project Shop" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has no first account (built without --install): the scenarios of tests/features/site.feature do not apply." ;
  fi
}
