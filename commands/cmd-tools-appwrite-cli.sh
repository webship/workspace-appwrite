#!/usr/bin/env bash

# Installed by the Appwrite plugin (plugins.sh --install appwrite); __WORKSPACE__ is the workspace it was installed into.
#
# The back end's own CLI tasks and the run of one Appwrite site of this workspace, in its containers: say what the site
# is, run a task of its CLI (doctor, version, vars ...), restart it, show its log, say what it holds, remove what a
# stopped test run left, add or cancel the default accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="appwrite";

ARGPARSE_DESCRIPTION="Run the back end's own CLI for an Appwrite site of __WORKSPACE__: status, a CLI command, a restart, its log, what it holds, a tidy-up, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/appwrite/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/appwrite/args/arg-appwrite-cli.sh || exit 1 ;

shift $#;

appwrite_cli_tool ;
