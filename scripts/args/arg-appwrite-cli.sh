#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Appwrite project in this workspace.')
parser.add_argument('-c', '--appwrite-cli',
                    default="_none_",
                    help='A task of the back end\'s own CLI and its options, run in its API container (doctor, version, vars, maintenance ...). A value that starts with a dash is joined to the flag with =. Example: --appwrite-cli doctor')
parser.add_argument('--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project and wait for the site.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the API\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the members with their roles, the projects, the users, the tables and their rows, the buckets and their files), through its API.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run may leave: the rows, users, tables, buckets and databases named "Webship test ...", and the files of a bucket the build did not make.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Invite the default account developer (the role Developer) through the site\'s API, and put the project Shop and its test data back.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default account developer from the organization through the site\'s API (the administrator stays).')
ARGEOF
