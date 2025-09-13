#!/usr/bin/env bash
# run-eval-tests.sh - Run Nix evaluation tests for MCP flake-modules
# Comprehensive evaluation testing framework inspired by flake-parts and nixos-dendrix

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TESTS_DIR="$PROJECT_ROOT/tests"
EXIT_CODE=0

# Configuration
OUTPUT_FORMAT="human"  # human, json, or both
VERBOSE=false
SHOW_DETAILS=false

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Logging functions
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

log_debug() {
    [[ "$VERBOSE" == "true" ]] && echo -e "${PURPLE}🔍${NC} $1"
}

echo "🧪 Running MCP Flake-Modules comprehensive evaluation tests..."

# Enhanced test runner with better error handling
run_test() {
    local test_name="$1"
    local test_expr="$2"
    local show_output="${3:-false}"

    log_debug "Running test: $test_name"

    local output
    local exit_code
    if output=$(nix-instantiate --eval --strict --expr "$test_expr" 2>&1); then
        exit_code=0
        log_success "$test_name: PASSED"
        [[ "$show_output" == "true" ]] && echo "     Result: $output"
    else
        exit_code=1
        log_error "$test_name: FAILED"
        if [[ "$VERBOSE" == "true" ]]; then
            echo "     Error details:"
            echo "$output" | sed 's/^/     /'
        fi
    fi

    return $exit_code
}

# Run test with JSON output capture
run_test_json() {
    local test_name="$1"
    local test_expr="$2"

    local output
    local exit_code
    local start_time=$(date +%s.%N)

    if output=$(nix-instantiate --eval --strict --json --expr "$test_expr" 2>&1); then
        exit_code=0
        status="PASS"
    else
        exit_code=1
        status="FAIL"
    fi

    local end_time=$(date +%s.%N)
    local duration=$(echo "$end_time - $start_time" | bc -l 2>/dev/null || echo "0")

    cat <<EOF
{
  "name": "$test_name",
  "status": "$status",
  "duration": $duration,
  "output": $(echo "$output" | jq -R -s '.' 2>/dev/null || echo '"<invalid json>"'),
  "exitCode": $exit_code
}
EOF

    return $exit_code
}

# Comprehensive evaluation test suite
run_all_eval_tests() {
    local test_file="$TESTS_DIR/eval-tests.nix"

    if [[ ! -f "$test_file" ]]; then
        log_error "Test file not found: $test_file"
        return 1
    fi

    log_info "Running comprehensive MCP evaluation tests..."

    # Core structure tests
    log_info "🏗️  Testing core module structure..."
    if ! run_test "Core Module Functionality" "(import $test_file {}).coreModuleTest"; then
        EXIT_CODE=1
    fi

    if ! run_test "Flake-Parts Integration" "(import $test_file {}).flakePartsTest"; then
        EXIT_CODE=1
    fi

    # Module import tests
    log_info "📦 Testing module imports and structure..."
    if ! run_test "Module Structure Tests" "builtins.length (builtins.attrNames (import $test_file {}).moduleTests) > 0"; then
        EXIT_CODE=1
    fi

    # MCP-specific tests
    log_info "🔧 Testing MCP server configurations..."
    if ! run_test "Server Modules Count" "builtins.length (builtins.attrNames (import $test_file {}).serverModulesTest) > 0"; then
        EXIT_CODE=1
    fi

    if ! run_test "Server Config Validation" "let servers = (import $test_file {}).serverModulesTest; in builtins.all (s: servers.\${s}.canEvaluate) (builtins.attrNames servers)"; then
        EXIT_CODE=1
    fi

    log_info "👥 Testing MCP group configurations..."
    if ! run_test "Group Modules Count" "builtins.length (builtins.attrNames (import $test_file {}).groupModulesTest) > 0"; then
        EXIT_CODE=1
    fi

    if ! run_test "Group Config Validation" "let groups = (import $test_file {}).groupModulesTest; in builtins.all (g: groups.\${g}.canEvaluate) (builtins.attrNames groups)"; then
        EXIT_CODE=1
    fi

    # Dependency analysis
    log_info "🔗 Testing dependency analysis..."
    if ! run_test "Dependency Cycle Detection" "(import $test_file {}).dependencyAnalysis.isValid"; then
        log_warning "Dependency issues detected - check for cycles"
        EXIT_CODE=1
    fi

    # Comprehensive summary test
    log_info "🎯 Running comprehensive validation..."
    if ! run_test "All Tests Summary" "(import $test_file {}).allTestsPass" true; then
        EXIT_CODE=1
    fi

    # Generate detailed test report
    generate_detailed_report "$test_file"
}

# Generate comprehensive test report
generate_detailed_report() {
    local test_file="$1"
    local report_cmd="(import $test_file {}).testReport"

    log_info "📊 Generating comprehensive test report..."

    local temp_report="/tmp/mcp-test-report-$(date +%s).json"

    if nix-instantiate --eval --strict --json --expr "$report_cmd" > "$temp_report" 2>/dev/null; then
        # Parse report data
        local overall_status=$(jq -r '.overallStatus' "$temp_report")
        local total_modules=$(jq -r '.modules.total' "$temp_report")
        local passed_modules=$(jq -r '.modules.passed' "$temp_report")
        local failed_modules=$(jq -r '.modules.failed | length' "$temp_report")

        local total_servers=$(jq -r '.servers.total' "$temp_report")
        local valid_server_configs=$(jq -r '.servers.validConfigs' "$temp_report")
        local fully_valid_servers=$(jq -r '.servers.fullyValid' "$temp_report")

        local total_groups=$(jq -r '.groups.total' "$temp_report")
        local valid_group_configs=$(jq -r '.groups.validConfigs' "$temp_report")
        local fully_valid_groups=$(jq -r '.groups.fullyValid' "$temp_report")

        local structure_compliance=$(jq -r '.quality.structureCompliance' "$temp_report")
        local mcp_compliance=$(jq -r '.quality.mcpCompliance' "$temp_report")
        local evaluation_success=$(jq -r '.quality.evaluationSuccess' "$temp_report")

        # Display human-readable report
        if [[ "$OUTPUT_FORMAT" == "human" || "$OUTPUT_FORMAT" == "both" ]]; then
            echo ""
            echo "╔══════════════════════════════════════════════════════════════════╗"
            echo "║                    MCP Test Report Summary                       ║"
            echo "╠══════════════════════════════════════════════════════════════════╣"

            if [[ "$overall_status" == "PASS" ]]; then
                echo -e "║ Overall Status: ${GREEN}PASS${NC}                                             ║"
            else
                echo -e "║ Overall Status: ${RED}FAIL${NC}                                             ║"
            fi

            echo "║                                                                  ║"
            echo "║ Module Statistics:                                               ║"
            echo "║   • Total modules: $total_modules                                        ║"
            echo "║   • Passed modules: $passed_modules                                       ║"
            echo "║   • Failed modules: $failed_modules                                       ║"
            echo "║                                                                  ║"
            echo "║ MCP Server Statistics:                                           ║"
            echo "║   • Total servers: $total_servers                                        ║"
            echo "║   • Valid configurations: $valid_server_configs                                ║"
            echo "║   • Fully valid: $fully_valid_servers                                           ║"
            echo "║                                                                  ║"
            echo "║ MCP Group Statistics:                                            ║"
            echo "║   • Total groups: $total_groups                                         ║"
            echo "║   • Valid configurations: $valid_group_configs                                 ║"
            echo "║   • Fully valid: $fully_valid_groups                                           ║"
            echo "║                                                                  ║"
            echo "║ Quality Metrics:                                                 ║"
            printf "║   • Structure compliance: %.1f%%                               ║\n" "$structure_compliance"
            printf "║   • MCP compliance: %.1f%%                                     ║\n" "$mcp_compliance"
            printf "║   • Evaluation success: %.1f%%                                 ║\n" "$evaluation_success"
            echo "╚══════════════════════════════════════════════════════════════════╝"

            # Show dependency issues if any
            local has_cycles=$(jq -r '.dependencies.hasCycles' "$temp_report")
            if [[ "$has_cycles" == "true" ]]; then
                echo ""
                log_warning "Dependency cycles detected:"
                jq -r '.dependencies.cycles[]' "$temp_report" | sed 's/^/  /'
            fi

            local missing_deps_count=$(jq -r '.dependencies.missingDependencies | length' "$temp_report")
            if [[ "$missing_deps_count" -gt 0 ]]; then
                echo ""
                log_warning "Missing dependencies detected:"
                jq -r '.dependencies.missingDependencies[] | "  Group \(.group) missing: \(.missingDep)"' "$temp_report"
            fi

            # Show failed modules if any
            if [[ "$failed_modules" -gt 0 ]]; then
                echo ""
                log_warning "Failed modules:"
                jq -r '.modules.failed[]' "$temp_report" | sed 's/^/  - /'
            fi
        fi

        # Output JSON if requested
        if [[ "$OUTPUT_FORMAT" == "json" || "$OUTPUT_FORMAT" == "both" ]]; then
            if [[ "$OUTPUT_FORMAT" == "both" ]]; then
                echo ""
                log_info "JSON Report:"
            fi
            cat "$temp_report"
        fi

        # Clean up temp file
        rm -f "$temp_report"
    else
        log_error "Could not generate test report - evaluation failed"
        EXIT_CODE=1
    fi
}

# Function to test individual modules
test_individual_modules() {
    echo ""
    echo "🔍 Testing individual modules..."

    local modules_dir="$PROJECT_ROOT/modules"

    # Find all .nix files except default.nix
    while IFS= read -r -d '' module_file; do
        local module_name=$(basename "$module_file" .nix)

        # Skip default.nix and other meta files
        if [[ "$module_name" == "default" ]]; then
            continue
        fi

        echo "  Testing module: $module_name"

        # Test that the module can be imported without errors
        local import_test="import $module_file { inputs = {}; }"
        if ! nix-instantiate --eval --expr "$import_test" >/dev/null 2>&1; then
            echo "    ❌ Import failed for $module_name"
            EXIT_CODE=1
        else
            echo "    ✅ Import successful for $module_name"
        fi

    done < <(find "$modules_dir" -name "*.nix" -print0)
}

# Function to test flake evaluation
test_flake_evaluation() {
    echo ""
    echo "🚀 Testing flake evaluation..."

    cd "$PROJECT_ROOT"

    # Test that nix flake check passes
    if nix flake check 2>/dev/null; then
        echo "  ✅ Flake check passed"
    else
        echo "  ❌ Flake check failed"
        echo "     Details:"
        nix flake check 2>&1 | sed 's/^/     /' || true
        EXIT_CODE=1
    fi

    # Test that we can evaluate the flake outputs
    if nix eval .#flakeModules.mcpCore >/dev/null 2>&1; then
        echo "  ✅ Can evaluate flakeModules.mcpCore"
    else
        echo "  ❌ Cannot evaluate flakeModules.mcpCore"
        EXIT_CODE=1
    fi
}

# Function to run nix-unit tests (legacy compatibility)
test_nix_unit() {
    echo ""
    echo "🔧 Running nix-unit tests..."

    if [[ -f "$TESTS_DIR/test.nix" ]]; then
        cd "$PROJECT_ROOT"

        if nix run nixpkgs#nix-unit -- --flake .#tests.unit 2>/dev/null; then
            echo "  ✅ nix-unit tests passed"
        else
            echo "  ❌ nix-unit tests failed"
            echo "     Details:"
            nix run nixpkgs#nix-unit -- --flake .#tests.unit 2>&1 | sed 's/^/     /' || true
            EXIT_CODE=1
        fi
    else
        echo "  ℹ️ No nix-unit tests found, skipping"
    fi
}

# Usage information
usage() {
    cat <<EOF
MCP Flake-Modules Evaluation Test Runner

USAGE:
    $0 [OPTIONS] [COMMAND]

COMMANDS:
    all             Run all tests (default)
    eval            Run evaluation tests only
    modules         Test individual modules only
    flake           Test flake evaluation only
    report          Generate test report only

OPTIONS:
    -v, --verbose       Show verbose output and debug information
    -j, --json          Output results in JSON format
    -b, --both          Output both human-readable and JSON formats
    -d, --details       Show detailed error information
    -h, --help          Show this help message

EXAMPLES:
    $0                  # Run all tests with human output
    $0 --json           # Run all tests with JSON output
    $0 -v eval          # Run evaluation tests with verbose output
    $0 --both report    # Generate report in both formats

The test suite validates:
  • Flake-parts module structure compliance
  • MCP server configuration schemas
  • Group dependency resolution and cycle detection
  • Cross-module integration testing
  • Nix evaluation correctness
EOF
}

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -j|--json)
                OUTPUT_FORMAT="json"
                shift
                ;;
            -b|--both)
                OUTPUT_FORMAT="both"
                shift
                ;;
            -d|--details)
                SHOW_DETAILS=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            all|eval|modules|flake|report)
                COMMAND="$1"
                shift
                ;;
            *)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done
}

# Main execution
main() {
    local COMMAND="all"

    # Parse command line arguments
    parse_args "$@"

    if [[ "$OUTPUT_FORMAT" != "json" ]]; then
        log_info "🎯 Comprehensive MCP Flake-Modules Testing"
        log_info "Project: Dynamic MCP Server Management with Flake-Parts"
        echo ""
    fi

    # Ensure we're in the right directory
    cd "$PROJECT_ROOT"

    # Run requested command
    case "$COMMAND" in
        all)
            run_all_eval_tests
            test_individual_modules
            test_flake_evaluation
            ;;
        eval)
            run_all_eval_tests
            ;;
        modules)
            test_individual_modules
            ;;
        flake)
            test_flake_evaluation
            ;;
        report)
            generate_detailed_report "$TESTS_DIR/eval-tests.nix"
            ;;
    esac

    # Summary output (only for human-readable format)
    if [[ "$OUTPUT_FORMAT" != "json" ]]; then
        echo ""
        if [[ $EXIT_CODE -eq 0 ]]; then
            log_success "🎉 All evaluation tests passed!"
            echo ""
            echo "✅ Test Summary:"
            echo "  • MCP server configuration validation"
            echo "  • Group dependency cycle detection"
            echo "  • Flake-parts structure compliance"
            echo "  • Individual module import validation"
            echo "  • Cross-module integration testing"
            echo "  • Nix evaluation correctness"
        else
            log_error "❌ Some evaluation tests failed!"
            echo ""
            echo "🔧 Common issues to check:"
            echo "  • Module structure or flake-parts exports"
            echo "  • MCP server/group configuration schemas"
            echo "  • Dependency cycles in group definitions"
            echo "  • Nix evaluation or syntax errors"
            echo "  • Import or function signature issues"
            echo ""
            echo "💡 Run with --verbose for detailed error information"
            echo "💡 Run with --json for machine-readable output"
        fi
    fi

    return $EXIT_CODE
}

# Run main function
main "$@"