@user @errors
Feature: Users api error handling tests
  # Expected behavior inferred from UserController (no requirements spec).
  # Every scenario creates and deletes its own users (ids prefixed err-) because
  # UserController.users is a static in-memory list shared by all features.

  Background:
    Given http baseUri is /api/
    And I set http headers to:
      | Accept        | application/json  |
      | Content-Type  | application/json  |

  Scenario: Should reject a POST with an already existing user id
    Given I set http body to {"id":"err-1","firstName":"Errone","lastName":"Original","age":"30"}
    When I POST /users
    Then http response code should be 201
    And http response body path $.id should be err-1
    Given I set http body to {"id":"err-1","firstName":"Errone","lastName":"Duplicate","age":"99"}
    When I POST /users
    Then http response code should be 400
    And http response body path $ should not have content
    # The rejected payload must not overwrite or duplicate the original user
    Given I set http query parameter name to errone
    When I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be err-1
    And http response body path $.[0].lastName should be Original
    And http response body path $.[0].age should be 30
    When I DELETE /users/err-1
    Then http response code should be 200

  Scenario: Should reject a duplicate POST even when the payload is identical
    Given I set http body to {"id":"err-2","firstName":"Errtwo","lastName":"Same","age":"20"}
    When I POST /users
    Then http response code should be 201
    When I POST /users
    Then http response code should be 400
    Given I set http query parameter name to errtwo
    When I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    When I DELETE /users/err-2
    Then http response code should be 200

  Scenario: Should return 404 when updating a nonexistent user
    Given I set http body to {"id":"err-3","firstName":"Errthree","lastName":"Ghost","age":"33"}
    When I PUT /users/err-3
    Then http response code should be 404
    And http response body path $ should not have content
    # PUT must not create (upsert) the user
    Given I set http query parameter name to errthree
    When I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should return 404 when patching a nonexistent user
    Given I set http body to {"lastName":"Errfour"}
    When I PATCH /users/err-4
    Then http response code should be 404
    And http response body path $ should not have content
    Given I set http query parameter name to errfour
    When I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should return 404 when updating or patching a deleted user
    Given I set http body to {"id":"err-5","firstName":"Errfive","lastName":"Deleted","age":"55"}
    When I POST /users
    Then http response code should be 201
    When I DELETE /users/err-5
    Then http response code should be 200
    Given I set http body to {"id":"err-5","firstName":"Errfive","lastName":"Revived","age":"56"}
    When I PUT /users/err-5
    Then http response code should be 404
    Given I set http body to {"lastName":"Revived"}
    When I PATCH /users/err-5
    Then http response code should be 404
    Given I set http query parameter name to errfive
    When I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should match user ids case-sensitively on PUT and PATCH
    Given I set http body to {"id":"err-6","firstName":"Errsix","lastName":"Lower","age":"66"}
    When I POST /users
    Then http response code should be 201
    Given I set http body to {"id":"ERR-6","firstName":"Errsix","lastName":"Upper","age":"66"}
    When I PUT /users/ERR-6
    Then http response code should be 404
    Given I set http body to {"lastName":"Upper"}
    When I PATCH /users/ERR-6
    Then http response code should be 404
    When I DELETE /users/err-6
    Then http response code should be 200

  Scenario: PUT with a body id different from the path id is not rejected
    # POSSIBLE BUG (UserController.java:111-130): updateUser never validates that the
    # body id matches the path id. Expected 400; actual 200, and the response echoes the
    # request body (id err-7b) although the stored user keeps id err-7.
    Given I set http body to {"id":"err-7","firstName":"Errseven","lastName":"Path","age":"70"}
    When I POST /users
    Then http response code should be 201
    Given I set http body to {"id":"err-7b","firstName":"Errseven","lastName":"Body","age":"71"}
    When I PUT /users/err-7
    Then http response code should be 200
    And http response body path $.id should be err-7b
    Given I set http query parameter name to errseven
    When I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be err-7
    And http response body path $.[0].lastName should be Body
    When I DELETE /users/err-7b
    Then http response code should be 404
    When I DELETE /users/err-7
    Then http response code should be 200
