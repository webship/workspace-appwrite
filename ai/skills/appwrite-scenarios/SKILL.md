---
name: appwrite-scenarios
description: Write webship-js scenarios for an Appwrite site of the Webship Workspace from phrases that exist — the Appwrite step pack's steps by area (the sign-in and its refusals, the sign-up's refusal, the recovery mail, the organization with its projects and members, a project's menu, tabs and places, a page's list with its rows, cells, columns, search and row actions, the dialogs that create, update and delete with their fields, a file, the confirmation and the messages, and what a role may not do), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the default accounts and the test project. Use when writing or fixing a scenario for an Appwrite site, choosing a step for a page of the console, or turning a manual check of a role, a list or a dialog into a feature.
---

# appwrite-scenarios

Scenarios for a site built with the Appwrite plugin (`bash cmd-appwrite-project.sh <site> --install --add-users`,
the self-hosted edition with the project Shop) in a container-based workspace (DDEV by default), tested with webship-js
and `@webship-js/appwrite-steps` once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase below exists
in the pack or in webship-js; a scenario names no platform.

## Accounts

- `Given I am a logged in user with the "developer" user`: `administrator` (the console's first account, Owner of the
  organization Webship) and `developer` (the role Developer: every project and its resources, no invitations).
  `Given I am not logged in` for a visitor.
- The accounts are made through the site's own API (`cmd-tools-appwrite-cli.sh <site> --add-users`); a suite never
  creates or deletes one, and never writes a password: it logs in by the handle. The sign-up and the invitation are
  tested through their refusals only.

## Phrases by area

| Area | Steps |
| --- | --- |
| Session | `I log in with the "developer" user`, `I log in as "developer@example.com" with the password "…"`, `the login should be refused with "Invalid credentials"`, `I should see the sign-in form`, `I should be logged in as "developer"`, `I should not be logged in`, `I sign out` |
| Sign-up and mail | `I sign up as "Webship test outsider" with the email of the "developer" user`, `the sign-up should be refused with "Sign up to the console is restricted"`, `I ask for a password recovery link for "developer@example.com"`, `a mail "Password Reset" should reach "developer@example.com"` |
| Organization | `I go to the organization`, `the organization should be named "Webship"`, `the organization should list the project "Shop"` (`should not list`), `I go to the members of the organization`, `the member "developer" should have the role "Developer"`, `I invite "newcomer@example.com" to the organization`, `the invitation should be refused with "not allowed to send invitations"` |
| Project | `I open the project "Shop"`, `I open "Databases" in the project menu`, `the page heading should be "Orders"`, `I open the tab "Users"`, `the tab "Rows" should be selected`, `I open the database "Store"`, `I open the table "Orders"`, `I open the bucket "Documents"`, `I open the user "Jane Customer"` |
| List | `the list should show 5 rows`, `the list should show a row with "Beta Foods"` (`should not show`), `the row with "Beta Foods" should show "paid" in the column "status"`, `the column "total" should read "150, 45, 300, 80, 120"`, `I search the list for "Jane"`, `I choose "Update" on the row with "…"` |
| Dialogs | `I open the dialog "Create row"`, `the dialog "Create row" should be open`, `no dialog should be open`, `I fill in the dialog field "customer" with "…"`, `I choose the file "webship-test-note.txt" in the dialog`, `I press "Create row" in the dialog`, `I close the dialog`, `the dialog should ask "Are you sure you want to delete 1 row?"` |
| Messages and roles | `I should see the success message "Row created successfully"` (`error`, or none; `should not see`), `I should see the button "Create row"` (`should not see`) |

Text, links and fields elsewhere are webship-js's own: `I should see "…"`, `I go to "…"`, `I should be on "…"`.

## A scenario, start to end

A developer adds a row, updates it and deletes it again:

```gherkin
Feature: The orders
  Scenario: A row is created, updated and deleted
    Given I am a logged in user with the "developer" user
    When I open the project "Shop"
    And I open "Databases" in the project menu
    And I open the database "Store"
    And I open the table "Orders"
    And I open the dialog "Create row"
    And I fill in the dialog field "customer" with "Webship test Zeta"
    And I fill in the dialog field "status" with "paid"
    And I press "Create row" in the dialog
    Then I should see the success message "Row created successfully"
    When I choose "Update" on the row with "Webship test Zeta"
    And I fill in the dialog field "status" with "shipped"
    And I press "Update" in the dialog
    Then the row with "Webship test Zeta" should show "shipped" in the column "status"
    When I choose "Delete" on the row with "Webship test Zeta"
    And I press "Delete" in the dialog
    Then the list should not show a row with "Webship test Zeta"
```

## Traps found on a real site

- A self-hosted console holds one organization and refuses every sign-up once its first account exists; its roles are
  Owner and Developer, and a developer may not invite.
- A message (a toast) stays a few seconds: the pack notes every message the page shows. Uploading a file shows none:
  assert the list instead.
- A choice column's value is typed in a text field; a value it does not allow is refused when the dialog is sent
  ("Value must be one of …").
- A project's card lays its link under a chart: open a project with the step, never with a pointer on the card.
- Functions and sites cannot be deployed on the workspace's site (their runtimes are left out of it).

## Examples

- [`examples/session.feature`](examples/session.feature): the sign-in, its refusals, the closed sign-up, the recovery mail.
- [`examples/organization.feature`](examples/organization.feature): the organization, its project, its members, a refused invitation, the project's sections.
- [`examples/databases.feature`](examples/databases.feature): a table's rows, a row created, updated and deleted, a refused value.

Copy them into `tests/features/` of a project of a site built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Appwrite.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role
  may do), `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock) and
  `ch06-form-testing-recipes.md` (the fields and buttons of a dialog's form).
