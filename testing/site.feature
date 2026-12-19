Feature: The site answers, its accounts sign in, and the test project works
  As the owner of the site
  I want the sign-in, each default account and the test project to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-appwrite-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the project Shop with its database, its users and its bucket).

  @critical
  Scenario: The sign-in form answers
    Given I am not logged in
    When I go to the organization
    Then I should see the sign-in form

  Scenario: A developer signs in through the form and out again
    Given I am not logged in
    When I log in with the "developer" user
    Then I should be logged in as "developer"
    When I sign out
    Then I should not be logged in

  Scenario Outline: Each default account signs in
    Given I am a logged in user with the "<user>" user
    Then I should be logged in as "<user>"

    Examples:
      | user          |
      | administrator |
      | developer     |

  Scenario: The members of the organization and their roles
    Given I am a logged in user with the "administrator" user
    When I go to the members of the organization
    Then the member "administrator" should have the role "Owner"
    And the member "developer" should have the role "Developer"

  Scenario: A wrong password is refused
    When I log in as "developer@example.com" with the password "not-the-right-one"
    Then the login should be refused with "Invalid credentials"
    And I should not be logged in

  Scenario: A developer reads the orders of the test project
    Given I am a logged in user with the "developer" user
    When I open the project "Shop"
    And I open "Databases" in the project menu
    And I open the database "Store"
    And I open the table "Orders"
    Then the list should show 5 rows
    And the row with "Beta Foods" should show "paid" in the column "status"
