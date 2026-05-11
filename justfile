# justfile — task runner for the Rust + Quickshell + Python project
# Run tasks with:  just <recipe>
# List all tasks:  just --list

# Default: show help
default:
    @just --list

# ── Rust ──────────────────────────────────────────────────────────────────────

# Build debug binary
build:
    cargo build

# Build optimised release binary
build-release:
    cargo build --release

# Run clippy (linter) with all features and pedantic lints
lint:
    cargo clippy --all-targets --all-features -- -D warnings

# Format Rust code
fmt:
    cargo fmt --all

# Run Rust tests
test:
    cargo test --all

# Check without building (fast CI check)
check:
    cargo check --all-targets

# Generate / open rustdoc
doc:
    cargo doc --open --no-deps

# ── PyO3 / Maturin ────────────────────────────────────────────────────────────

# Build and install the Rust extension module into the active Python env
maturin-dev:
    maturin develop --release

# Build a distributable wheel
maturin-build:
    maturin build --release

# ── Python ────────────────────────────────────────────────────────────────────

# Run Python tests
pytest:
    pytest -v

# Lint Python code with ruff
ruff:
    ruff check .

# Format Python code with black
black:
    black .

# Type-check Python with mypy
mypy:
    mypy .

# ── QML / Quickshell ──────────────────────────────────────────────────────────

# Lint all QML files
qmllint:
    qmllint qml/*.qml

# Format all QML files in-place
qmlfmt:
    qmlformat -i qml/*.qml

# Launch Quickshell with the project config
qs:
    quickshell -c qml/shell.qml

# ── Nix ───────────────────────────────────────────────────────────────────────

# Update all flake inputs (re-lock)
update:
    nix flake update

# Format Nix files
fmt-nix:
    nixpkgs-fmt flake.nix

# Run nix flake checks
nix-check:
    nix flake check

# ── All-in-one ────────────────────────────────────────────────────────────────

# Run all lints and tests
ci: check lint test ruff mypy qmllint
    @echo "✅ All checks passed"

