@user @import
Feature: Users import api error handling tests
  # Covers UserController#uploadFile (POST /api/users, multipart/form-data, lines 83-109).
  # Fixtures live in src/test/resources/upload/users-import-errors-*. Every user id uses the imp- prefix
  # and every first name a unique *imp* token so assertions never collide with other features.

  Scenario: Should accept an empty csv file and import nothing
    # BUG (UserController.java:84-93): an empty (0 byte) file is not validated; it is accepted with a
    # 200 and an empty array instead of a 4xx client error.
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                                | Content-Type |
      | file | upload/users-import-errors-empty.csv    | text/csv     |
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should import nothing from a header-only csv file
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                                    | Content-Type |
      | file | upload/users-import-errors-header-only.csv  | text/csv     |
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should reject a csv file whose rows use a wrong separator
    # BUG (UserController.java:89,93): rows split with ',' instead of ';' do not match the header column
    # count; the opencsv parse exception is unhandled and surfaces as a 500 instead of a 400.
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                                        | Content-Type |
      | file | upload/users-import-errors-wrong-separator.csv  | text/csv     |
    Then http response code should be 500
    # The multipart step leaves Content-Type: multipart/form-data on the shared headers; reset it,
    # otherwise the follow-up GET fails with 500 (no multipart boundary).
    Given I set Content-Type http header to application/json
    When I GET /api/users?name=Wandaimpsep
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should reject a csv file with a missing column
    # BUG (UserController.java:93): a row with fewer fields than the header is an unhandled parse error (500).
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                                       | Content-Type |
      | file | upload/users-import-errors-missing-column.csv  | text/csv     |
    Then http response code should be 500
    # The multipart step leaves Content-Type: multipart/form-data on the shared headers; reset it,
    # otherwise the follow-up GET fails with 500 (no multipart boundary).
    Given I set Content-Type http header to application/json
    When I GET /api/users?name=Clintimpcol
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should reject a csv file with a non numeric age
    # BUG (UserController.java:93): a type mismatch on the Age column is an unhandled parse error (500).
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                                 | Content-Type |
      | file | upload/users-import-errors-bad-age.csv   | text/csv     |
    Then http response code should be 500
    # The multipart step leaves Content-Type: multipart/form-data on the shared headers; reset it,
    # otherwise the follow-up GET fails with 500 (no multipart boundary).
    Given I set Content-Type http header to application/json
    When I GET /api/users?name=Visionimpage
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should import a csv file even when the file part has a wrong content type
    # BUG (UserController.java:84-86): the part Content-Type is never checked, so a CSV declared as
    # application/json is still parsed and imported.
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                               | Content-Type     |
      | file | upload/users-import-errors-valid.csv   | application/json |
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be imp-ct-1
    And http response body path $.[0].firstName should be Natashaimpct
    And http response body path $.[0].lastName should be Romanoff
    And http response body path $.[0].age should be 35

  Scenario: Should silently import nothing from a non csv file
    # BUG (UserController.java:84-93): a JSON document sent as the file part is not rejected; its single
    # line is read as an unknown header, no rows are mapped and the call answers 200 with an empty array.
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                                  | Content-Type     |
      | file | upload/users-import-errors-not-csv.json   | application/json |
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0
    # The multipart step leaves Content-Type: multipart/form-data on the shared headers; reset it,
    # otherwise the follow-up GET fails with 500 (no multipart boundary).
    Given I set Content-Type http header to application/json
    When I GET /api/users?name=Pietroimpjson
    Then http response code should be 200
    And http response body is typed as array using path $ with length 0

  Scenario: Should reject a multipart request without a file part
    When I send a multipart POST request to /api/users with:
      | Name     | Filepath                               | Content-Type |
      | document | upload/users-import-errors-valid.csv   | text/csv     |
    Then http response code should be 400

  Scenario: Should import a user whose id already exists
    # BUG (UserController.java:106): unlike POST /api/users with a JSON body (lines 69-79, 400 on a
    # duplicate id), the import never checks existing ids and adds a second user with the same id.
    Given I set Content-Type http header to application/json
    And I set http body to {"id":"imp-dup-1","firstName":"Scottimpdup","lastName":"Lang","age":40}
    When I POST /api/users
    Then http response code should be 201
    When I send a multipart POST request to /api/users with:
      | Name | Filepath                                   | Content-Type |
      | file | upload/users-import-errors-duplicate.csv   | text/csv     |
    Then http response code should be 200
    And http response body is typed as array using path $ with length 1
    And http response body path $.[0].id should be imp-dup-1
    # The multipart step leaves Content-Type: multipart/form-data on the shared headers; reset it,
    # otherwise the follow-up GET fails with 500 (no multipart boundary).
    Given I set Content-Type http header to application/json
    When I GET /api/users?name=Scottimpdup
    Then http response code should be 200
    And http response body is typed as array using path $ with length 2
