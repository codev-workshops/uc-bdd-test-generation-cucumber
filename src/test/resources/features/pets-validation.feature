Feature: Pets api validation and not-found tests
  Every scenario creates its own pet when it needs one: scenarios do not depend on each other.

  Background:
    Given http baseUri is /api/
    And I set http headers to:
      | Accept        | application/json  |
      | Content-Type  | application/json  |

  Scenario Outline: Create a pet with invalid fields: <case>
    Given I set http body to <body>
    When I POST pets
    Then http response code should be 400
    And http response body path $.status should be 400
    And http response body path $.error should be Bad Request
    And http response body path $.message should be Invalid pet
    And http response body path $.fields should be <fields>
    And http response body path $.id should not exist

    Examples:
      | case                | body                                       | fields              |
      | missing name        | {"status":"available","category":"dog"}    | ["name"]            |
      | blank name          | {"name":" ","status":"available"}          | ["name"]            |
      | missing status      | {"name":"Rex","category":"dog"}            | ["status"]          |
      | unknown status      | {"name":"Rex","status":"adopted"}          | ["status"]          |
      | missing all fields  | {"category":"dog"}                         | ["name","status"]   |

  Scenario: Update a pet with missing required fields
    Given I set http body to {"name":"Lassie","status":"available","category":"dog"}
    And I POST pets
    And http response code should be 201
    And I store the value of http body path $.id as petId in scenario scope
    When I set http body to {"category":"collie"}
    And I PUT pets/`$petId`
    Then http response code should be 400
    And http response body path $.fields should be ["name","status"]
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.category" should be "dog"

  Scenario: Patch a pet with an unknown status
    Given I set http body to {"name":"Odie","status":"available","category":"dog"}
    And I POST pets
    And http response code should be 201
    And I store the value of http body path $.id as petId in scenario scope
    When I set http body to {"status":"adopted"}
    And I PATCH pets/`$petId`
    Then http response code should be 400
    And http response body path $.fields should be ["status"]
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.status" should be "available"

  Scenario: Get an unknown pet
    When I GET pets/987654321
    Then http response code should be 404
    And http response body path $ should not have content

  Scenario: Update an unknown pet
    Given I set http body to {"name":"Ghost","status":"available"}
    When I PUT pets/987654321
    Then http response code should be 404
    And I verify that GET "pets/987654321" returns http code 404

  Scenario: Patch an unknown pet
    Given I set http body to {"status":"sold"}
    When I PATCH pets/987654321
    Then http response code should be 404

  Scenario: Delete an unknown pet
    When I DELETE pets/987654321
    Then http response code should be 404
    And http response body path $ should not have content
