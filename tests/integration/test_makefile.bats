#!/usr/bin/env bats

# Tests what the targets of the Makefile print.

bats_require_minimum_version 1.11.0

load '../support/test_helper.bash'

@test "make help writes no color into a pipe" {
  # Arrange: an environment that asks neither for color nor against it,
  # without the word of an outer make on its terminal.

  # Act
  run --separate-stderr env -u NO_COLOR -u MAKE_TERMOUT -u MAKE_TERMERR make -C "${COPY_PAST_ROOT}" help

  # Assert
  ((status == 0))
  [[ -n "${output}" && "${output}" != *$'\e'* ]]
}
