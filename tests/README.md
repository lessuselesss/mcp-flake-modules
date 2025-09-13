# MCP Flake-Modules - Testing Framework

Comprehensive testing infrastructure for dynamic MCP server management using flake-parts architecture.

## Overview

This testing framework combines static analysis with runtime Nix evaluation tests, inspired by the [flake-parts](https://github.com/hercules-ci/flake-parts) repository and nixos-dendrix testing patterns.

## Test Architecture

### Multi-Layer Validation Stack

```
🏗️ Validation Hierarchy
├── 📝 Static Analysis (Pre-commit Hooks)
│   ├── Flake-parts structure validation
│   ├── MCP server configuration checks
│   └── Nix syntax and format validation
├── 🧪 Nix Evaluation Tests (Runtime)
│   ├── Module structure validation
│   ├── Import/export testing
│   └── Flake compilation testing
├── 🔗 Pre-commit Hooks (Quality Gates)
│   ├── Code formatting (nixpkgs-fmt)
│   ├── Security scanning (detect-secrets)
│   └── Both static + eval tests
└── 🚀 CI Pipeline (Full Automation)
    ├── 8 parallel validation jobs
    ├── Auto-fix with Claude Code Action + Context7
    └── Comprehensive reporting
```

## Test Files

### `eval-tests.nix`
**Nix-native evaluation tests inspired by flake-parts upstream**

Tests module structure and compliance through Nix evaluation:

- **Module Structure Validation**: Uses `lib.evalModules` to test flake-parts compliance
- **Flake-Parts Integration**: Validates proper `{ inputs, ... }:` signatures
- **MCP Server Structure**: Tests server configuration format
- **Function Signature Validation**: Ensures proper module wrapper functions
- **Import Testing**: Verifies all modules can be imported without errors

**Key Test Functions:**
- `testFlakePartsStructure`: Validates flake-parts module wrapper
- `testMcpServerConfig`: Validates MCP server structure
- `testAllModulesImport`: Tests all modules can be imported
- `testFlakePartsIntegration`: Validates complete flake structure

### `run-eval-tests.sh`
**Comprehensive test execution with detailed reporting**

Features:
- 🧪 **Comprehensive Test Suite**: Runs all evaluation tests
- 📊 **Detailed Reporting**: JSON-based test reports with pass/fail metrics
- 🔍 **Individual Module Testing**: Tests each module independently
- 🚀 **Flake Evaluation**: Validates `nix flake check` and module exports

Usage:
```bash
# Run all evaluation tests
./scripts/run-eval-tests.sh

# Tests will output:
# ✅ Pass indicators for successful tests
# ❌ Fail indicators with error details
# 📊 Summary report with module counts
```

## Running Tests

### Manual Testing

```bash
# Run comprehensive evaluation tests
./scripts/run-eval-tests.sh

# Run pre-commit hooks
pre-commit run --all-files

# Run individual test categories
nix-instantiate --eval --strict --expr "(import tests/eval-tests.nix {}).allTestsPass"
nix-instantiate --eval --strict --json --expr "(import tests/eval-tests.nix {}).testReport"
```

### Pre-commit Integration

Tests run automatically via pre-commit hooks:

```bash
# Install hooks
pre-commit install

# Run manually
pre-commit run --all-files

# Run specific tests
pre-commit run validate-flake-modules
pre-commit run run-eval-tests
```

### CI Integration

Tests run automatically in GitHub Actions via `.github/workflows/ci.yml`:

- **validate-structure** job: Static analysis + evaluation tests
- **quality-audit** job: Code quality and syntax
- **flake-validation** job: `nix flake check` and module evaluation
- **evaluation-tests** job: Comprehensive test suite execution

## Test Requirements

### Module Structure Requirements

All modules MUST follow this exact flake-parts pattern:

```nix
# ✅ CORRECT - Flake-parts module
{ inputs, ... }:
{
  flake.flakeModules.MODULE-NAME = { inputs, ... }: {
    # Module content here
  };
}
```

### MCP Server Requirements

MCP server modules MUST include:

```nix
{ inputs, ... }:
{
  flake.flakeModules.mcpServerName = { inputs, ... }: {
    perSystem = { pkgs, ... }: {
      mcp = {
        servers.serverName = {
          package = pkgs.somePackage;
          config = {
            # Server-specific configuration
          };
        };
      };
    };
  };
}
```

## Common Test Failures

### 1. Missing Flake-Parts Wrapper
```nix
# ❌ WRONG - Missing flake-parts structure
perSystem = { pkgs, ... }: {
  packages.something = pkgs.hello;
};
```
**Fix**: Wrap in flake-parts structure with `{ inputs, ... }:` and `flake.flakeModules.X`

### 2. Missing Flake Export
```nix
# ❌ WRONG - No flake output
{ inputs, ... }:
{
  # Missing flake.flakeModules.X export
  something = "value";
}
```
**Fix**: Export via `flake.flakeModules.MODULE-NAME`

### 3. Invalid MCP Server Structure
```nix
# ❌ WRONG - Missing required fields
servers.git = {
  # Missing package and config
};
```
**Fix**: Include both `package` and `config` attributes

## Integration with Claude Code Action

The testing framework integrates with Claude Code Action for automatic CI failure fixing:

- **Trigger**: When CI fails, Claude analyzes test results
- **Context**: Claude receives test failures and Context7 MCP documentation access
- **Action**: Creates PR with fixes for structural violations
- **Validation**: Fixed code must pass all tests before merge

## Test Development

### Adding New Tests

1. Add test functions to `eval-tests.nix`
2. Update `run-eval-tests.sh` to execute new tests
3. Add validation to pre-commit hooks if needed
4. Update this README with test descriptions

### Test Debugging

```bash
# Debug specific test failure
nix-instantiate --eval --strict --expr "(import tests/eval-tests.nix {}).testName"

# Show test report details
nix-instantiate --eval --strict --json --expr "(import tests/eval-tests.nix {}).testReport"

# Test individual module
nix-instantiate --eval --expr "import modules/MODULE-NAME.nix { inputs = {}; }"
```

## Comparison with Upstream

Our testing approach is **more comprehensive** than basic flake-parts patterns:

| Feature | Basic Flake-Parts | Our Implementation |
|---------|------------------|--------------------|
| Nix Evaluation Tests | ✅ | ✅ |
| Static Analysis | ❌ | ✅ |
| MCP-specific Rules | ❌ | ✅ |
| Pre-commit Integration | Basic | Comprehensive |
| CI Auto-fix | ❌ | ✅ (Claude integration) |
| Documentation Access | ❌ | ✅ (Context7 MCP) |
| Quality Checks | Basic | Comprehensive |

## Performance

- **Static validation**: ~2-5 seconds for full check
- **Evaluation tests**: ~5-10 seconds for complete suite
- **Individual module test**: ~1-2 seconds per module
- **Full test suite**: ~15-20 seconds total
- **CI pipeline**: ~3-5 minutes for complete validation

## Maintenance

Tests automatically validate:
- New modules follow flake-parts structure
- MCP server configurations are properly structured
- No syntax or evaluation errors are introduced
- Flake compilation continues to work
- Module exports are properly structured

The testing framework ensures long-term maintainability and prevents technical debt accumulation in the dynamic MCP server management system.