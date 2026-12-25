# PrototypeGame
A proof of concept and learning experience for Godot game design

## Development

- Open the project with Godot 4.8 (standard version).
- Put tests in `tests/` with the name `test_<subject>.gd`. Each test is a `test_*` method that uses `assert()`.
- Run the tests on Linux: `GODOT=/path/to/godot bash tools/run_tests.sh .`
- GitHub Actions runs all tests on each pull request. A failed test must block the merge.
