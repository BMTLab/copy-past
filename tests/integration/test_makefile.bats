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

# Regression: a make on a terminal handed its word on the terminal to a nested one in a pipe.
@test "a make that another make starts in a pipe writes no color" {
  # Arrange: an outer make whose variable says that it has a terminal.
  local -r outer="${BATS_TEST_TMPDIR}/outer.mk"

  printf 'include Makefile\nnested:\n\t@$(MAKE) help\n' >"${outer}"

  # Act
  run --separate-stderr env -u NO_COLOR MAKE_TERMOUT=true make -C "${COPY_PAST_ROOT}" -f "${outer}" nested

  # Assert
  ((status == 0))
  [[ -n "${output}" && "${output}" != *$'\e'* ]]
}

# Regression: a make before 4.3, as on macOS, took the number sign of the search for a comment.
@test "make version prints the version of the programs" {
  # Arrange
  local expected
  expected="$(sed -n 's/^# Version: //p' "${COPY_PAST_ROOT}/copy.sh")"

  # Act
  run --separate-stderr make --no-print-directory -C "${COPY_PAST_ROOT}" version

  # Assert
  ((status == 0))
  [[ -n "${expected}" && "${output}" == "${expected}" ]]
}
