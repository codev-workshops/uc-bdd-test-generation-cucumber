@user @thirdparty
Feature: Users api - third party character details (GET /api/users/{id})
  GET /api/users/{id} calls the third party character api GET /public/characters/{id}[?format=...]
  (UserDetailService) and merges its body into $.details of the returned user.
  Every scenario creates its own tp-* users and deletes them at the end, because the app stores
  users in a static in-memory list shared by all feature files.

  Background:
    Given http baseUri is /api/
    And I set http headers to:
      | Accept        | application/json  |
      | Content-Type  | application/json  |

  Scenario: Third party character details are merged into the user on success
    Given I set http body to {"id":"tp-1","firstName":"Tpone","lastName":"Thirdparty","age":"31","sessionIds":["tp-s1"]}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-1 with return code 200, content type: application/json and body: {"comicName": "Tp Comic", "city": "Tp City", "mainColors": ["tp-red", "tp-blue"]}
    When I GET /users/tp-1
    Then http response code should be 200
    And http response header Content-Type should be application/json
    And http response body should be valid json
    And http response body path $.id must be tp-1
    And http response body path $.firstName must be Tpone
    And http response body path $.lastName must be Thirdparty
    And http response body path $.age must be 31
    And http response body path $.sessionIds must be ["tp-s1"]
    And http response body path $.details.comicName must be Tp Comic
    And http response body path $.details.city must be Tp City
    And http response body path $.details.mainColors must be ["tp-red", "tp-blue"]
    And http response body is typed as array using path $.details.mainColors with length 2
    When I DELETE /users/tp-1
    Then http response code should be 200

  Scenario: Unknown fields returned by the third party api are ignored
    Given I set http body to {"id":"tp-2","firstName":"Tptwo","lastName":"Thirdparty","age":"32"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-2 with return code 200, content type: application/json and body: {"comicName": "Tp Comic Two", "city": "Tp City Two", "mainColors": ["tp-green"], "publisher": "tp-unknown-field"}
    When I GET /users/tp-2
    Then http response code should be 200
    And http response body path $.details.comicName must be Tp Comic Two
    And http response body path $.details.city must be Tp City Two
    And http response body path $.details.mainColors must be ["tp-green"]
    When I DELETE /users/tp-2
    Then http response code should be 200

  # BUG? UserDetailsDTO maps the colors field as "mainColors", but the payloads used elsewhere in this repo
  # (users.feature mocks, fixtures/bruce_wayne_marvel_api.fixture.json) send "mainColor". That key is silently
  # dropped, so $.details.mainColors is null. Asserting actual behavior.
  Scenario: Third party "mainColor" field is not mapped to details.mainColors
    Given I set http body to {"id":"tp-3","firstName":"Tpthree","lastName":"Thirdparty","age":"33"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-3 with return code 200, content type: application/json and body: {"comicName": "Tp Comic Three", "city": "Tp City Three", "mainColor": ["tp-black"]}
    When I GET /users/tp-3
    Then http response code should be 200
    And http response body path $.details.comicName must be Tp Comic Three
    And http response body path $.details.city must be Tp City Three
    And http response body should contain "mainColors":null
    When I DELETE /users/tp-3
    Then http response code should be 200

  Scenario: Character details fixture file is merged into the user
    Given I set http body to {"id":"tp-4","firstName":"Tpfour","lastName":"Thirdparty","age":"34"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-4 with return code 200, content type: application/json and file: fixtures/tp-character-details.fixture.json
    When I GET /users/tp-4
    Then http response code should be 200
    And http response body path $.id must be tp-4
    And http response body path $.details.comicName must be Tp Fixture Comic
    And http response body path $.details.city must be Tp Fixture City
    And http response body path $.details.mainColors must be ["tp-silver", "tp-gold"]
    When I DELETE /users/tp-4
    Then http response code should be 200

  Scenario: Third party api returns 404 -> GET user returns 400 with empty body
    Given I set http body to {"id":"tp-5","firstName":"Tpfive","lastName":"Thirdparty","age":"35"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-5 with return code 404, content type: application/json and body: {"code": 404, "status": "tp character not found"}
    When I GET /users/tp-5
    Then http response code should be 400
    And http response body path $ should not have content
    When I DELETE /users/tp-5
    Then http response code should be 200

  # BUG? An upstream server error (5xx) is reported to the client as 400 Bad Request (client error) rather
  # than a 5xx such as 502 Bad Gateway: UserController#get maps every non-2xx third party status to 400.
  Scenario: Third party api returns 500 -> GET user returns 400 with empty body
    Given I set http body to {"id":"tp-6","firstName":"Tpsix","lastName":"Thirdparty","age":"36"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-6 with return code 500, content type: application/json and body: {"code": 500, "status": "tp internal error"}
    When I GET /users/tp-6
    Then http response code should be 400
    And http response body path $ should not have content
    When I DELETE /users/tp-6
    Then http response code should be 200

  Scenario Outline: Any non-2xx third party status <status> -> GET user returns 400
    Given I set http body to {"id":"<id>","firstName":"Tpoutline","lastName":"Thirdparty","age":"37"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/<id> with return code <status>, content type: application/json and body: {"code": <status>}
    When I GET /users/<id>
    Then http response code should be 400
    When I DELETE /users/<id>
    Then http response code should be 200

    Examples:
      | id       | status |
      | tp-7-400 | 400    |
      | tp-7-401 | 401    |
      | tp-7-403 | 403    |
      | tp-7-502 | 502    |
      | tp-7-503 | 503    |

  # BUG? With no stub, WireMock answers 404 with a text/plain body; it cannot be converted to UserDetailsDTO,
  # so the API answers 500 instead of the 400 it returns for a JSON 404 (UserController#get lines 52-57 not reached).
  Scenario: No third party mock for the character -> GET user returns 500
    Given I set http body to {"id":"tp-8","firstName":"Tpeight","lastName":"Thirdparty","age":"38"}
    And I POST /users
    And http response code should be 201
    When I GET /users/tp-8
    Then http response code should be 500
    When I DELETE /users/tp-8
    Then http response code should be 200

  Scenario: Unknown user returns 404 even when the third party api knows the character
    Given I mock third party api call GET /public/characters/tp-9-missing with return code 200, content type: application/json and body: {"comicName": "Tp Ghost", "city": "Tp Nowhere", "mainColors": ["tp-white"]}
    When I GET /users/tp-9-missing
    Then http response code should be 404
    And http response body path $ should not have content

  Scenario: The format query parameter is forwarded to the third party api
    Given I set http body to {"id":"tp-10","firstName":"Tpten","lastName":"Thirdparty","age":"40"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-10?format=json with return code 200, content type: application/json and body: {"comicName": "Tp Json Comic", "city": "Tp Json City", "mainColors": ["tp-cyan"]}
    When I GET /users/tp-10?format=json
    Then http response code should be 200
    And http response body path $.details.comicName must be Tp Json Comic
    And http response body path $.details.mainColors must be ["tp-cyan"]
    # The stub only matches ?format=json: a different format (or none) gets WireMock's unmatched text/plain 404,
    # which surfaces as 500 (see the "No third party mock" BUG note above)
    When I GET /users/tp-10?format=xml
    Then http response code should be 500
    When I GET /users/tp-10
    Then http response code should be 500
    When I DELETE /users/tp-10
    Then http response code should be 200

  # BUG? GET /users/{id} writes the third party details into the shared in-memory user (currentUser.setDetails)
  # and never clears them on failure, so a later failed lookup leaves stale details that leak into GET /users.
  Scenario: Details from a successful lookup persist on the stored user after a later third party failure
    Given I set http body to {"id":"tp-11","firstName":"Tpeleven","lastName":"Tpstaledetails","age":"41"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-11 with return code 200, content type: application/json and body: {"comicName": "Tp Stale Comic", "city": "Tp Stale City", "mainColors": ["tp-grey"]}
    When I GET /users/tp-11
    Then http response code should be 200
    And http response body path $.details.comicName must be Tp Stale Comic
    Given I mock third party api call GET /public/characters/tp-11 with return code 500, content type: application/json and body: {"code": 500}
    When I GET /users/tp-11
    Then http response code should be 400
    Given I set http query parameter name to tpstaledetails
    When I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id must be tp-11
    And http response body path $.[0].details.comicName must be Tp Stale Comic
    And http response body path $.[0].details.city must be Tp Stale City
    When I DELETE /users/tp-11
    Then http response code should be 200

  Scenario: Third party 204 No Content clears previously merged details
    Given I set http body to {"id":"tp-12","firstName":"Tptwelve","lastName":"Thirdparty","age":"42"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-12 with return code 200, content type: application/json and body: {"comicName": "Tp Before", "city": "Tp Before City", "mainColors": ["tp-pink"]}
    When I GET /users/tp-12
    Then http response code should be 200
    And http response body path $.details.comicName must be Tp Before
    Given I mock third party api call GET /public/characters/tp-12 with return code 204, content type: application/json and body: {}
    When I GET /users/tp-12
    Then http response code should be 200
    And http response body path $.id must be tp-12
    And http response body should contain "details":null
    When I DELETE /users/tp-12
    Then http response code should be 200

  # BUG? A non-JSON error body from the third party (here text/plain) cannot be converted to UserDetailsDTO;
  # UserDetailService/RestTemplate throws instead of returning the status, so the API answers 500 instead of
  # the 400 it returns for JSON error bodies (UserController#get lines 52-57 are never reached).
  Scenario: Third party 500 with a text/plain body -> GET user returns 500
    Given I set http body to {"id":"tp-13","firstName":"Tpthirteen","lastName":"Thirdparty","age":"43"}
    And I POST /users
    And http response code should be 201
    And I mock third party api call GET /public/characters/tp-13 with return code 500, content type: text/plain and body: tp internal server error
    When I GET /users/tp-13
    Then http response code should be 500
    When I DELETE /users/tp-13
    Then http response code should be 200
