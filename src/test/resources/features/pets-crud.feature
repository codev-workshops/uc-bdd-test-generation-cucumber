Feature: Pets api CRUD tests
  Every scenario creates its own pet: scenarios do not depend on each other.

  Background:
    Given http baseUri is /api/
    And I set http headers to:
      | Accept        | application/json  |
      | Content-Type  | application/json  |

  Scenario: Create a pet
    Given I set http body to {"name":"Garfield","status":"available","category":"cat","tags":["lazy","orange"]}
    When I POST pets
    Then http response code should be 201
    And http response header Content-Type should be application/json
    And http response body path $.id should exists
    And http response body path $.name should be Garfield
    And http response body path $.status should be available
    And http response body path $.category should be cat
    And http response body path $.tags should be ["lazy","orange"]
    And I store the value of http body path $.id as petId in scenario scope
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.name" should be "Garfield"

  Scenario: Create a pet from a fixture file
    Given I set http body with file fixtures/pet-rex.json
    When I POST pets
    Then http response code should be 201
    And http response body path $.name should be Rex
    And http response body path $.category should be dog
    And http response body is typed as array using path $.tags with length 2

  Scenario: Get a pet by id
    Given I set http body to {"name":"Nemo","status":"pending","category":"fish"}
    And I POST pets
    And http response code should be 201
    And I store the value of http body path $.id as petId in scenario scope
    When I GET pets/`$petId`
    Then http response code should be 200
    And http response body path $.id should be `$petId`
    And http response body path $.name should be Nemo
    And http response body path $.status should be pending
    And http response body path $.category should be fish

  Scenario: Update a pet with PUT
    Given I set http body to {"name":"Tweety","status":"available","category":"bird"}
    And I POST pets
    And http response code should be 201
    And I store the value of http body path $.id as petId in scenario scope
    When I set http body to {"name":"Tweety Bird","status":"sold","category":"canary","tags":["yellow"]}
    And I PUT pets/`$petId`
    Then http response code should be 200
    And http response body path $.id should be `$petId`
    And http response body path $.name should be Tweety Bird
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.name" should be "Tweety Bird"
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.status" should be "sold"
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.category" should be "canary"
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.tags[0]" should be "yellow"

  Scenario: Partially update a pet with PATCH
    Given I set http body to {"name":"Hammy","status":"available","category":"hamster","tags":["small"]}
    And I POST pets
    And http response code should be 201
    And I store the value of http body path $.id as petId in scenario scope
    When I set http body to {"status":"sold","category":"","tags":[]}
    And I PATCH pets/`$petId`
    Then http response code should be 200
    And http response body path $.status should be sold
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.status" should be "sold"
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.name" should be "Hammy"
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.category" should be ""
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$.tags" should be "[]"
    And I verify that GET "pets/`$petId`" returns http code 200 and body path "$" should be '{"id":`$petId`,"name":"Hammy","status":"sold","category":"","tags":[]}'

  Scenario: Delete a pet
    Given I set http body to {"name":"Bubbles","status":"available","category":"fish"}
    And I POST pets
    And http response code should be 201
    And I store the value of http body path $.id as petId in scenario scope
    When I DELETE pets/`$petId`
    Then http response code should be 204
    And I verify that GET "pets/`$petId`" returns http code 404

  Scenario: List pets
    Given I set http body to {"name":"Snowball","status":"available","category":"crud-list-rabbit"}
    And I POST pets
    And http response code should be 201
    And I set http body to {"name":"Thumper","status":"pending","category":"crud-list-rabbit"}
    And I POST pets
    And http response code should be 201
    When I set http query parameter category to crud-list-rabbit
    And I GET pets
    Then http response code should be 200
    And http response body is typed as array using path $.content with length 2
    And http response body path $.totalElements should be 2
    And http response body path $.content[*].name should be ["Snowball","Thumper"]
