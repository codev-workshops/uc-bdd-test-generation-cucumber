@user @search @auth
Feature: Users search and authentication api tests
  # Covers UserController#getAll ?name= filtering (lines 33-40) and HEAD /authenticated (lines 172-183).
  # Every scenario creates its own users (ids prefixed with "sa-", names containing the token "saqoth")
  # and deletes them before finishing, because UserController.users is a static list shared by all features.

  Background:
    Given http baseUri is /api/
    And I set Accept-Language http header to en-US
    And I set http headers to:
      | Accept       | application/json |
      | Content-Type | application/json |

  @search
  Scenario: Search by first name is case-insensitive
    Given I set http body to {"id":"sa-101","firstName":"Saqothan","lastName":"Brightwater","age":31}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=SAQOTHAN
    Then http response code should be 200
    And http response body should be valid json
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-101
    And http response body path $.[0].firstName should be Saqothan
    When I GET /users?name=saqothan
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-101
    When I GET /users?name=sAqOtHaN
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-101
    When I DELETE /users/sa-101
    Then http response code should be 200

  @search
  Scenario: Search by partial first name matches prefix, infix and suffix
    Given I set http body to {"id":"sa-102","firstName":"Saqothelia","lastName":"Brightwater","age":32}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=saqoth
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-102
    When I GET /users?name=QOTHEL
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-102
    When I GET /users?name=othelia
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-102
    When I DELETE /users/sa-102
    Then http response code should be 200

  @search
  Scenario: Search by last name is case-insensitive and partial
    Given I set http body to {"id":"sa-103","firstName":"Penelope","lastName":"McSaqothery","age":33}
    And I POST /users
    And http response code should be 201
    When I set http query parameter name to mcsaqothery
    And I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-103
    And http response body path $.[0].lastName should be McSaqothery
    When I set http query parameter name to SAQOTHER
    And I GET /users
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-103
    When I DELETE /users/sa-103
    Then http response code should be 200

  @search
  Scenario: Search term matching first name of one user and last name of another returns both in insertion order
    Given I set http body to {"id":"sa-104","firstName":"Saqothar","lastName":"Brightwater","age":34}
    And I POST /users
    And http response code should be 201
    And I set http body to {"id":"sa-105","firstName":"Penelope","lastName":"Ansaqoth","age":35}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=SaQoTh
    Then http response code should be 200
    And http response body is typed as array using path $ with length 2
    And http response body path $.[0].id should be sa-104
    And http response body path $.[0].firstName should be Saqothar
    And http response body path $.[1].id should be sa-105
    And http response body path $.[1].lastName should be Ansaqoth
    When I DELETE /users/sa-104
    Then http response code should be 200
    When I DELETE /users/sa-105
    Then http response code should be 200

  @search
  Scenario: A user matching on both first and last name is returned only once
    Given I set http body to {"id":"sa-106","firstName":"Saqothin","lastName":"Saqothson","age":36}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=saqoth
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-106
    When I DELETE /users/sa-106
    Then http response code should be 200

  @search
  Scenario: Search does not match on id or age, only on first and last name
    Given I set http body to {"id":"sa-107-qzvx","firstName":"Saqothus","lastName":"Brightwater","age":98761}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=sa-107-qzvx
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0
    When I GET /users?name=98761
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0
    When I DELETE /users/sa-107-qzvx
    Then http response code should be 200

  @search
  Scenario: Search with no match returns an empty array
    Given I set http body to {"id":"sa-108","firstName":"Saqothina","lastName":"Brightwater","age":37}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=saqothinazz
    Then http response code should be 200
    And http response body should be valid json
    And http response body is typed as array using path $ with length 0
    And http response body path $ should not have content
    When I DELETE /users/sa-108
    Then http response code should be 200

  @search
  Scenario: Empty or whitespace-only search term is ignored and all users are returned
    Given I set http body to {"id":"sa-109","firstName":"Saqothea","lastName":"Brightwater","age":38}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=
    Then http response code should be 200
    And http response body is typed as array for path $
    And http response body should contain "id":"sa-109"
    # "+" is decoded server-side to a space; "%20" cannot be used because the glue re-encodes the URI ("%2520")
    When I GET /users?name=++
    Then http response code should be 200
    And http response body is typed as array for path $
    And http response body should contain "id":"sa-109"
    When I DELETE /users/sa-109
    Then http response code should be 200

  @search
  Scenario: Search fails with 500 when a non-matching user has no last name
    # BUG (UserController lines 35-36): the filter calls u.getLastName().toLowerCase() without a null check.
    # When a stored user has a null lastName and its firstName does not match, the search throws a
    # NullPointerException and the whole GET /users?name= request fails with HTTP 500 instead of
    # skipping that user. Asserting actual behavior; expected would be 200 with the null-named user excluded.
    Given I set http body to {"id":"sa-110","firstName":"Saqothless","age":39}
    And I POST /users
    And http response code should be 201
    When I GET /users?name=saqothless
    # firstName matches, so the || short-circuits and the null lastName is never dereferenced
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be sa-110
    When I GET /users?name=qzvxnomatch
    Then http response code should be 500
    When I DELETE /users/sa-110
    Then http response code should be 200

  @auth
  Scenario: HEAD /authenticated without Authorization header is rejected
    When I HEAD /authenticated
    Then http response code should be 401
    And http response header Authorization should not exist

  @auth
  Scenario: HEAD /authenticated with an empty Authorization header is rejected
    Given I set http headers to:
      | Authorization |  |
    When I HEAD /authenticated
    Then http response code should be 401
    And http response header Authorization should not exist

  @auth
  Scenario: HEAD /authenticated with basic credentials succeeds and echoes the Authorization header
    # Auth is a stub: any login/password is accepted; only header presence is checked (line 176).
    # NOTE (lines 178-179): the raw Authorization request header (credentials) is echoed back in the response.
    Given I authenticate with login/password saqoth-user/any-password
    When I HEAD /authenticated
    Then http response code should be 200
    And http response header Authorization should exist
    And http response header Authorization should be Basic 
    And I store the value of http response header Authorization as saAuthToken in scenario scope

  @auth
  Scenario Outline: HEAD /authenticated accepts any non-blank malformed Authorization header "<value>"
    # BUG (UserController line 176): authentication only checks StringUtils.isNotBlank(authHeader), so
    # malformed values (missing scheme, missing token, unknown scheme, invalid base64) are accepted with
    # HTTP 200 and echoed back. Asserting actual behavior; expected would be 401 for malformed headers.
    Given I set Authorization http header to <value>
    When I HEAD /authenticated
    Then http response code should be 200
    And http response header Authorization should be <value>

    Examples:
      | value                     |
      | Bearer                    |
      | Basic                     |
      | Basic !!!not-base64!!!    |
      | saqoth-garbage-token      |
      | Token saqoth with spaces  |
      | ""                        |

  @auth
  Scenario: Authorization header name is matched case-insensitively
    Given I set authorization http header to saqoth-lowercase-header
    When I HEAD /authenticated
    Then http response code should be 200
    And http response header Authorization should be saqoth-lowercase-header

  @auth
  Scenario: /authenticated only supports HEAD
    Given I set Authorization http header to saqoth-token
    When I GET /authenticated
    Then http response code should be 405
