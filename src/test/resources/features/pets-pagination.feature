Feature: Pets api pagination tests
  GET /pets returns {"content":[...],"page":0,"size":20,"totalElements":n,"totalPages":n,"first":true,"last":true}.
  page is zero-based. Each scenario creates its own pets in a dedicated category and filters on it,
  so results do not depend on pets created by other scenarios.

  Background:
    Given http baseUri is /api/
    And I set http headers to:
      | Accept        | application/json  |
      | Content-Type  | application/json  |

  Scenario Outline: Navigate pages of 2 pets: page <page>
    Given I set http body to {"name":"Pet 1","status":"available","category":"<category>"}
    And I POST pets
    And http response code should be 201
    And I set http body to {"name":"Pet 2","status":"available","category":"<category>"}
    And I POST pets
    And http response code should be 201
    And I set http body to {"name":"Pet 3","status":"sold","category":"<category>"}
    And I POST pets
    And http response code should be 201
    And I set http body to {"name":"Pet 4","status":"available","category":"<category>"}
    And I POST pets
    And http response code should be 201
    And I set http body to {"name":"Pet 5","status":"sold","category":"<category>"}
    And I POST pets
    And http response code should be 201
    When I set http query parameter category to <category>
    And I set http query parameter size to 2
    And I set http query parameter page to <page>
    And I GET pets
    Then http response code should be 200
    And http response body is typed as array using path $.content with length <length>
    And http response body path $.content[*].name should be <names>
    And http response body path $.page should be <page>
    And http response body path $.size should be 2
    And http response body path $.totalElements should be 5
    And http response body path $.totalPages should be 3
    And http response body path $.first should be <first>
    And http response body path $.last should be <last>

    Examples:
      | category        | page | length | names              | first | last  |
      | pagination-p0   | 0    | 2      | ["Pet 1","Pet 2"]  | true  | false |
      | pagination-p1   | 1    | 2      | ["Pet 3","Pet 4"]  | false | false |
      | pagination-p2   | 2    | 1      | ["Pet 5"]          | false | true  |

  Scenario: Page beyond the last page is empty
    Given I set http body to {"name":"Solo","status":"available","category":"pagination-beyond"}
    And I POST pets
    And http response code should be 201
    When I set http query parameter category to pagination-beyond
    And I set http query parameter size to 2
    And I set http query parameter page to 3
    And I GET pets
    Then http response code should be 200
    And http response body is typed as array using path $.content with length 0
    And http response body path $.totalElements should be 1
    And http response body path $.totalPages should be 1

  Scenario: Default pagination parameters
    Given I set http body to {"name":"Default","status":"available","category":"pagination-default"}
    And I POST pets
    And http response code should be 201
    When I set http query parameter category to pagination-default
    And I GET pets
    Then http response code should be 200
    And http response body path $.page should be 0
    And http response body path $.size should be 20
    And http response body path $.totalElements should be 1
    And http response body path $.first should be true
    And http response body path $.last should be true

  Scenario: Paginate pets filtered by status
    Given I set http body to {"name":"Sold 1","status":"sold","category":"pagination-status"}
    And I POST pets
    And http response code should be 201
    And I set http body to {"name":"Available 1","status":"available","category":"pagination-status"}
    And I POST pets
    And http response code should be 201
    And I set http body to {"name":"Sold 2","status":"sold","category":"pagination-status"}
    And I POST pets
    And http response code should be 201
    When I set http query parameter category to pagination-status
    And I set http query parameter status to sold
    And I set http query parameter size to 1
    And I set http query parameter page to 1
    And I GET pets
    Then http response code should be 200
    And http response body is typed as array using path $.content with length 1
    And http response body path $.content[0].name should be Sold 2
    And http response body path $.totalElements should be 2
    And http response body path $.totalPages should be 2
    And http response body path $.last should be true

  Scenario Outline: Invalid pagination parameter <param>=<value>
    When I set http query parameter <param> to <value>
    And I GET pets
    Then http response code should be 400
    And http response body path $.message should be Invalid pagination parameters
    And http response body path $.fields should be ["<param>"]

    Examples:
      | param | value |
      | size  | 0     |
      | page  | -1    |
