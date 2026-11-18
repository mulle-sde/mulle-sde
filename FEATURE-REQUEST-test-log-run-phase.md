# FEATURE REQUEST: `mulle-sde test log` should expose the test-run phase (selected datafiles per test)

## Summary

`mulle-sde test log` is excellent for inspecting **craft/build** steps: it
prints a numbered table of every project/phase/step with sizes, and
`mulle-sde test log <n>` dumps the full output of one step. But it says nothing
about the **run** phase, i.e. what `mulle-test` actually did per test: which
golden/datafile it selected (`.stdout`, `.stderr`, `.errors`,
`.errors.Debug`, `<name>.<kind>.<triplet>.<arch>`), and under which
`TEST_CONFIGURATION`/`TEST_PLATFORM`.

That information is exactly what is needed when a test "passes" or "fails" in a
way that depends on the configuration, and today it is only discoverable by
reading the `mulle-test` shell source.

## Motivation / real case

`.errors.Debug` means "this error is expected *only* in Debug".
`mulle-test` resolves datafiles as `<name>.<kind>.<triplet>`, so `.errors`
applies to all configurations while `.errors.Debug` is chosen only when
`TEST_CONFIGURATION=Debug`.

`mulle-sde test coverage` currently builds the dependency with
`-DNDEBUG -DNS_BLOCK_ASSERTIONS` while `TEST_CONFIGURATION` stays `Debug`.
The runner therefore selects `<name>.errors.Debug`, but the binary behaves
like a Release build and does not abort, producing:

```
TEST FAILED TO CRASH: 0
```

Finding the cause required reading
`mulle-test/src/mulle-test-environment.sh:test::environment::r_get_test_datafile`
to understand the `<name>.<kind>.<triplet>` resolution and the coverage flags.
`mulle-sde test log` gave no clue: the run step, the selected datafile and the
effective `TEST_CONFIGURATION` were invisible.

## Proposed behaviour

Either (both are cheap and complementary):

1. Include the run/test phase in the `mulle-sde test log` table, e.g. one row
   per test with the resolved command, the selected datafiles and the
   configuration, retrievable via `mulle-sde test log <n>`.

2. Add a focused sub-command that prints, per test, what `mulle-test` resolved:

   ```
   $ mulle-sde test log --tests
   test/MulleObjCThreadSafe/tao-check-fail.m
     configuration : Debug
     platform      : linux
     stdout        : -                (none)
     stderr        : -                (none)
     errors        : tao-check-fail.errors.Debug
     ...
   ```

   The datafile list can be produced directly from what
   `test::environment::r_get_test_datafile` already computes, so no new
   logic is needed, just surfacing it.

## Notes

- The datafile resolution already knows the answer
  (`test::environment::r_get_test_datafile` in
  `mulle-test/src/mulle-test-environment.sh`); this is a reporting/plumbing
  task, not new semantics.
- `log_debug "Found \"${RVAL}\""` lines already exist inside that function;
  at minimum, `mulle-sde test log --raw` could surface them so the selected
  datafile per test is greppable.
- Independent of the coverage-flags bug: even once that is fixed, being able
  to see "which `.errors`/golden file was picked for which configuration"
  removes a whole class of confusing test outcomes.
