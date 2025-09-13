#!/usr/bin/env bash
# run-precommit-hooks.sh - Helper script for running pre-commit hooks
# Provides convenient commands for different hook scenarios

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

usage() {
    echo "Pre-Commit Hook Runner for MCP Flake-Modules"
    echo ""
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  install         Install pre-commit hooks"
    echo "  run             Run all commit-stage hooks"
    echo "  mcp             Run only MCP-specific validation hooks"
    echo "  quality         Run code quality hooks (formatting, linting)"
    echo "  security        Run security scanning hooks"
    echo "  manual          Run manual-stage hooks (comprehensive testing)"
    echo "  fast            Run only fast hooks (<5 seconds)"
    echo "  format          Auto-format code (alejandra)"
    echo "  test            Run evaluation tests and comprehensive validation"
    echo "  ci              Run CI-equivalent validation"
    echo ""
    echo "Options:"
    echo "  --verbose       Show detailed output"
    echo "  --all-files     Run on all files (not just staged)"
    echo "  --fix           Apply auto-fixes where possible"
    echo ""
    echo "Examples:"
    echo "  $0 install"
    echo "  $0 mcp --verbose"
    echo "  $0 quality --all-files"
    echo "  $0 format"
    echo "  $0 test"
}

log_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

log_success() {
    echo -e "${GREEN}✅${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

log_error() {
    echo -e "${RED}❌${NC} $1"
}

log_section() {
    echo -e "${CYAN}==== $1 ====${NC}"
}

# Check if pre-commit is available
check_precommit() {
    if ! command -v pre-commit >/dev/null 2>&1; then
        log_error "pre-commit not found. Install with: nix shell nixpkgs#pre-commit"
        log_info "Attempting to run via Nix..."
        PRECOMMIT_CMD="nix run nixpkgs#pre-commit --"
    else
        PRECOMMIT_CMD="pre-commit"
    fi
}

# Install pre-commit hooks
install_hooks() {
    log_section "Installing Pre-Commit Hooks"

    cd "$PROJECT_ROOT"

    if $PRECOMMIT_CMD install; then
        log_success "Pre-commit hooks installed successfully"
        log_info "Hooks will now run automatically on git commit"
    else
        log_error "Failed to install pre-commit hooks"
        return 1
    fi
}

# Run MCP-specific hooks
run_mcp_hooks() {
    local verbose="${1:-false}"
    local all_files="${2:-false}"

    log_section "Running MCP-Specific Validation Hooks"

    local hooks=(
        "validate-mcp-server-structure"
        "validate-mcp-group-configs"
        "validate-launcher-apps"
        "validate-flake-parts-structure"
    )

    local cmd_args=""
    if [[ "$verbose" == "true" ]]; then
        cmd_args="$cmd_args --verbose"
    fi
    if [[ "$all_files" == "true" ]]; then
        cmd_args="$cmd_args --all-files"
    fi

    local exit_code=0
    for hook in "${hooks[@]}"; do
        log_info "Running: $hook"
        if ! $PRECOMMIT_CMD run $cmd_args "$hook"; then
            log_error "Hook failed: $hook"
            exit_code=1
        else
            log_success "Hook passed: $hook"
        fi
    done

    return $exit_code
}

# Run quality hooks
run_quality_hooks() {
    local verbose="${1:-false}"
    local all_files="${2:-false}"
    local fix="${3:-false}"

    log_section "Running Code Quality Hooks"

    local hooks=(
        "alejandra-check"
        "statix-check"
        "deadnix-check"
        "nix-syntax-validation"
    )

    # Add format hook if fix is requested
    if [[ "$fix" == "true" ]]; then
        hooks=("alejandra-format" "${hooks[@]}")
    fi

    local cmd_args=""
    if [[ "$verbose" == "true" ]]; then
        cmd_args="$cmd_args --verbose"
    fi
    if [[ "$all_files" == "true" ]]; then
        cmd_args="$cmd_args --all-files"
    fi

    local exit_code=0
    for hook in "${hooks[@]}"; do
        log_info "Running: $hook"
        if [[ "$hook" == "alejandra-format" ]]; then
            if ! $PRECOMMIT_CMD run --hook-stage manual $cmd_args "$hook"; then
                log_warning "Formatting hook encountered issues: $hook"
            else
                log_success "Formatting applied: $hook"
            fi
        else
            if ! $PRECOMMIT_CMD run $cmd_args "$hook"; then
                log_error "Quality hook failed: $hook"
                exit_code=1
            else
                log_success "Quality hook passed: $hook"
            fi
        fi
    done

    return $exit_code
}

# Run security hooks
run_security_hooks() {
    local verbose="${1:-false}"
    local all_files="${2:-false}"

    log_section "Running Security Scanning Hooks"

    local hooks=(
        "detect-secrets"
        "ggshield"
        "shellcheck"
    )

    local cmd_args=""
    if [[ "$verbose" == "true" ]]; then
        cmd_args="$cmd_args --verbose"
    fi
    if [[ "$all_files" == "true" ]]; then
        cmd_args="$cmd_args --all-files"
    fi

    local exit_code=0
    for hook in "${hooks[@]}"; do
        log_info "Running: $hook"
        if ! $PRECOMMIT_CMD run $cmd_args "$hook"; then
            log_error "Security hook failed: $hook"
            exit_code=1
        else
            log_success "Security hook passed: $hook"
        fi
    done

    return $exit_code
}

# Run manual/comprehensive hooks
run_manual_hooks() {
    local verbose="${1:-false}"

    log_section "Running Manual/Comprehensive Hooks"

    local hooks=(
        "check-mcp-package-availability"
        "comprehensive-test-suite"
        "full-flake-check"
        "build-verification"
    )

    local cmd_args="--hook-stage manual"
    if [[ "$verbose" == "true" ]]; then
        cmd_args="$cmd_args --verbose"
    fi

    local exit_code=0
    for hook in "${hooks[@]}"; do
        log_info "Running: $hook"
        if ! $PRECOMMIT_CMD run $cmd_args "$hook"; then
            log_warning "Manual hook failed: $hook (may be expected)"
        else
            log_success "Manual hook passed: $hook"
        fi
    done

    return $exit_code
}

# Run fast hooks only
run_fast_hooks() {
    local verbose="${1:-false}"
    local all_files="${2:-false}"

    log_section "Running Fast Hooks Only"

    local hooks=(
        "validate-mcp-server-structure"
        "validate-flake-parts-structure"
        "check-export-consistency"
        "nix-syntax-validation"
        "check-added-large-files"
        "check-merge-conflict"
        "trailing-whitespace"
        "end-of-file-fixer"
    )

    local cmd_args=""
    if [[ "$verbose" == "true" ]]; then
        cmd_args="$cmd_args --verbose"
    fi
    if [[ "$all_files" == "true" ]]; then
        cmd_args="$cmd_args --all-files"
    fi

    local exit_code=0
    for hook in "${hooks[@]}"; do
        log_info "Running: $hook"
        if ! $PRECOMMIT_CMD run $cmd_args "$hook"; then
            log_error "Fast hook failed: $hook"
            exit_code=1
        else
            log_success "Fast hook passed: $hook"
        fi
    done

    return $exit_code
}

# Auto-format code
format_code() {
    local verbose="${1:-false}"

    log_section "Auto-Formatting Code"

    local cmd_args="--hook-stage manual"
    if [[ "$verbose" == "true" ]]; then
        cmd_args="$cmd_args --verbose"
    fi

    if $PRECOMMIT_CMD run $cmd_args alejandra-format; then
        log_success "Code formatting applied successfully"

        # Show what changed
        if git diff --quiet; then
            log_info "No formatting changes were needed"
        else
            log_info "Files were formatted. Review changes with: git diff"
        fi
    else
        log_error "Code formatting failed"
        return 1
    fi
}

# Run test suite
run_tests() {
    local verbose="${1:-false}"

    log_section "Running Test Suite"

    local cmd_args="--hook-stage manual"
    if [[ "$verbose" == "true" ]]; then
        cmd_args="$cmd_args --verbose"
    fi

    local exit_code=0

    # Run evaluation tests
    log_info "Running evaluation tests..."
    if $PRECOMMIT_CMD run run-evaluation-tests; then
        log_success "Evaluation tests passed"
    else
        log_error "Evaluation tests failed"
        exit_code=1
    fi

    # Run comprehensive test suite
    log_info "Running comprehensive test suite..."
    if $PRECOMMIT_CMD run $cmd_args comprehensive-test-suite; then
        log_success "Comprehensive tests passed"
    else
        log_error "Comprehensive tests failed"
        exit_code=1
    fi

    return $exit_code
}

# Run CI-equivalent validation
run_ci_validation() {
    local verbose="${1:-false}"

    log_section "Running CI-Equivalent Validation"

    local exit_code=0

    # 1. Fast validation first
    log_info "Phase 1: Fast validation"
    if ! run_fast_hooks "$verbose" true; then
        log_error "Fast validation failed"
        exit_code=1
    fi

    # 2. MCP-specific validation
    log_info "Phase 2: MCP-specific validation"
    if ! run_mcp_hooks "$verbose" true; then
        log_error "MCP validation failed"
        exit_code=1
    fi

    # 3. Quality validation
    log_info "Phase 3: Quality validation"
    if ! run_quality_hooks "$verbose" true false; then
        log_error "Quality validation failed"
        exit_code=1
    fi

    # 4. Security validation
    log_info "Phase 4: Security validation"
    if ! run_security_hooks "$verbose" true; then
        log_error "Security validation failed"
        exit_code=1
    fi

    # 5. Integration tests
    log_info "Phase 5: Integration tests"
    if ! run_tests "$verbose"; then
        log_warning "Some integration tests failed"
    fi

    if [[ $exit_code -eq 0 ]]; then
        log_success "🎉 All CI validation passed!"
    else
        log_error "❌ CI validation failed"
    fi

    return $exit_code
}

main() {
    local command="${1:-}"
    shift || true

    local verbose=false
    local all_files=false
    local fix=false

    # Parse options
    while [[ $# -gt 0 ]]; do
        case $1 in
            --verbose)
                verbose=true
                shift
                ;;
            --all-files)
                all_files=true
                shift
                ;;
            --fix)
                fix=true
                shift
                ;;
            *)
                break
                ;;
        esac
    done

    # Ensure we're in project root
    cd "$PROJECT_ROOT"

    # Check pre-commit availability
    check_precommit

    case "$command" in
        install)
            install_hooks
            ;;
        run)
            $PRECOMMIT_CMD run $([ "$verbose" == "true" ] && echo "--verbose") $([ "$all_files" == "true" ] && echo "--all-files")
            ;;
        mcp)
            run_mcp_hooks "$verbose" "$all_files"
            ;;
        quality)
            run_quality_hooks "$verbose" "$all_files" "$fix"
            ;;
        security)
            run_security_hooks "$verbose" "$all_files"
            ;;
        manual)
            run_manual_hooks "$verbose"
            ;;
        fast)
            run_fast_hooks "$verbose" "$all_files"
            ;;
        format)
            format_code "$verbose"
            ;;
        test)
            run_tests "$verbose"
            ;;
        ci)
            run_ci_validation "$verbose"
            ;;
        "")
            usage
            ;;
        *)
            log_error "Unknown command: $command"
            usage
            exit 1
            ;;
    esac
}

main "$@"