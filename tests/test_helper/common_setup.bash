# Resolve the repo root relative to this helper file, not the test file.
_helper_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${_helper_dir}/../.." && pwd)"

common_setup() {
  export REPO_ROOT
}
load "$(dirname "${BASH_SOURCE[0]}")/assert"
