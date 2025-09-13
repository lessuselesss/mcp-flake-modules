# MCP Flake-Modules Testing Framework

Comprehensive Nix-native evaluation testing system for MCP server flake-modules, inspired by nixos-dendrix patterns with MCP-specific validations.

## Overview

This testing framework provides multi-layered validation specifically designed for MCP (Model Context Protocol) server modules built with flake-parts architecture. It combines proven patterns from the nixos-dendrix project with specialized testing for MCP-specific validation.

## Architecture

### Testing Components

```
tests/
├── eval-tests.nix          # Core evaluation tests with MCP-specific schemas
├── README.md              # Testing framework overview
└── validate-modules.bats   # Shell script tests

scripts/
├── run-eval-tests.sh      # Enhanced test execution with reporting
└── validate-modules.sh    # Module structure validation
```

## Core Testing Utilities

### Safe Evaluation (`testingUtils.safeEval`)

Provides error-safe evaluation of Nix expressions with comprehensive error handling:

```nix
# Usage
let result = testingUtils.safeEval someExpression; in
if result.success then
  result.result
else
  throw "Evaluation failed: ${result.error}"
```

**Properties:**
- `success`: Boolean indicating if evaluation succeeded
- `result`: The evaluated result (null if failed)
- `error`: Error message (null if successful)

### Schema Validation (`testingUtils.matchesSchema`)

Validates attribute sets against predefined schemas:

```nix
# Example schema
serverSchema = {
  package = { required = true; type = "package"; };
  command = { required = false; type = "list"; };
  environment = { required = false; type = "attrs"; };
};

# Validation
isValid = testingUtils.matchesSchema serverConfig serverSchema;
```

**Schema Definition:**
- `required`: Boolean - whether field must be present
- `type`: String - expected type ("package", "string", "list", "attrs", "bool")
- `default`: Optional default value

### Dependency Cycle Detection (`testingUtils.findCycles`)

Detects circular dependencies in group configurations:

```nix
dependencies = {
  groupA = [ "groupB" ];
  groupB = [ "groupC" ];
  groupC = [ "groupA" ];  # Creates cycle
};

cycles = testingUtils.findCycles dependencies;
# Result: [ "groupA" "groupB" "groupC" ]
```

**Algorithm:**
- Depth-First Search (DFS) with recursion stack tracking
- Returns list of nodes forming cycles
- Handles multiple disconnected cycles

### Configuration Merging (`testingUtils.deepMerge`)

Recursively merges attribute sets with conflict resolution:

```nix
base = { servers = { git = { port = 8080; }; }; };
override = { servers = { git = { timeout = 30; }; }; };

merged = testingUtils.deepMerge base override;
# Result: { servers = { git = { port = 8080; timeout = 30; }; }; }
```

## MCP-Specific Schemas

### Server Configuration Schema

```nix
serverSchema = {
  package = { required = true; type = "package"; };
  groups = { required = false; type = "list"; default = []; };
  config = { required = false; type = "attrs"; default = {}; };
  autoStart = { required = false; type = "bool"; default = true; };
  port = { required = false; type = "int"; };
  command = { required = false; type = "list"; };
  args = { required = false; type = "list"; default = []; };
  environment = { required = false; type = "attrs"; default = {}; };
  workingDirectory = { required = false; type = "string"; };
  user = { required = false; type = "string"; };
  description = { required = false; type = "string"; };
  dependencies = { required = false; type = "list"; default = []; };
  healthCheck = { required = false; type = "attrs"; };
};
```

### Group Configuration Schema

```nix
groupSchema = {
  servers = { required = true; type = "list"; };
  description = { required = false; type = "string"; };
  autoStart = { required = false; type = "bool"; default = true; };
  dependencies = { required = false; type = "list"; default = []; };
  environment = { required = false; type = "attrs"; default = {}; };
  healthCheck = { required = false; type = "attrs"; };
};
```

### Launcher Configuration Schema

```nix
launcherSchema = {
  name = { required = true; type = "string"; };
  program = { required = true; type = "string"; };
  args = { required = false; type = "list"; default = []; };
  environment = { required = false; type = "attrs"; default = {}; };
  workingDirectory = { required = false; type = "string"; };
  description = { required = false; type = "string"; };
};
```

## Test Functions

### MCP Server Testing (`testMcpServerConfig`)

Comprehensive validation of MCP server configurations:

```nix
serverTest = testMcpServerConfig "git-server" {
  package = pkgs.git;
  command = [ "git" "--help" ];
  groups = [ "development" ];
  autoStart = true;
  port = 9418;
};
```

**Validation Checks:**
- Schema compliance against `serverSchema`
- Package derivation validity
- Command list structure
- Port range validation (1024-65535)
- Group reference validation

### MCP Group Testing (`testMcpGroupConfig`)

Validates group configurations and server references:

```nix
groupTest = testMcpGroupConfig "dev-group" {
  servers = [ "git" "filesystem" ];
  description = "Development tools group";
  dependencies = [ "core-group" ];
};
```

**Validation Checks:**
- Schema compliance against `groupSchema`
- Server reference validation
- Dependency cycle detection
- Auto-start configuration consistency

### Flake-Parts Integration Testing (`testFlakePartsIntegration`)

Validates flake-parts module structure compliance:

```nix
integrationTest = testFlakePartsIntegration modulePath;
```

**Validation Checks:**
- Proper flake-parts function signature
- perSystem configuration structure
- flakeModules export validation
- Input parameter usage

## Test Execution

### Command Line Interface

```bash
# Run all tests with human-readable output
./scripts/run-eval-tests.sh

# Run with verbose output
./scripts/run-eval-tests.sh --verbose

# Generate JSON report for CI
./scripts/run-eval-tests.sh --json

# Run specific test category
./scripts/run-eval-tests.sh eval        # Evaluation tests only
./scripts/run-eval-tests.sh modules     # Individual modules only
./scripts/run-eval-tests.sh flake       # Flake validation only
./scripts/run-eval-tests.sh report      # Generate report only

# Combine options
./scripts/run-eval-tests.sh --both --verbose eval
```

### Output Formats

#### Human-Readable Output
```
🧪 Running MCP Flake-Modules comprehensive evaluation tests...
🔬 Running comprehensive evaluation tests...
  ✅ All Tests Summary: PASSED
  ✅ Module Structure Tests: PASSED
  ✅ Server Modules Count: PASSED
  ✅ Server Config Validation: PASSED

📊 Generating comprehensive test report...
╔══════════════════════════════════════════════════════════════════╗
║                    MCP Test Report Summary                       ║
╠══════════════════════════════════════════════════════════════════╣
║ Overall Status: PASS                                             ║
║ Module Statistics:                                               ║
║   • Total modules: 15                                           ║
║   • Passed modules: 15                                          ║
║   • Failed modules: 0                                           ║
╚══════════════════════════════════════════════════════════════════╝
```

#### JSON Output
```json
{
  "timestamp": "2025-01-15T10:30:45Z",
  "overallStatus": "PASS",
  "modules": {
    "total": 15,
    "passed": 15,
    "failed": []
  },
  "servers": {
    "total": 8,
    "validConfigs": 8,
    "fullyValid": 8
  },
  "quality": {
    "structureCompliance": 100.0,
    "mcpCompliance": 98.5,
    "evaluationSuccess": 100.0
  }
}
```

## Quality Metrics

### Structure Compliance
- Measures adherence to flake-parts patterns
- Validates module export structure
- Checks import consistency

### MCP Compliance
- Server configuration schema validation
- Group dependency analysis
- Launcher app structure compliance

### Evaluation Success Rate
- Percentage of modules that evaluate successfully
- Error categorization and reporting
- Dependency resolution success

## Integration with CI/CD

### GitHub Actions Example

```yaml
- name: Run MCP Evaluation Tests
  run: |
    scripts/run-eval-tests.sh --json > test-results.json

- name: Upload Test Results
  uses: actions/upload-artifact@v3
  with:
    name: mcp-test-results
    path: test-results.json
```

### Pre-commit Integration

```yaml
# .pre-commit-config.yaml
- repo: local
  hooks:
    - id: mcp-eval-tests
      name: MCP Evaluation Tests
      entry: scripts/run-eval-tests.sh
      language: system
      files: '^(modules|tests)/.*\.nix$'
      pass_filenames: false
```

## Debugging Test Failures

### Common Issues and Solutions

#### Schema Validation Failures
```bash
❌ Server 'git': Schema validation failed
     Missing required field: package
```
**Solution:** Ensure all required schema fields are present in configuration.

#### Dependency Cycles
```bash
⚠ Dependency cycles detected:
  Group dev-group missing: base-group
```
**Solution:** Review group dependencies and eliminate circular references.

#### Module Structure Issues
```bash
❌ Module structure tests: FAILED
     Error details:
     Module does not follow flake-parts pattern
```
**Solution:** Verify module follows `{ inputs, ... }: { perSystem = ...; }` pattern.

### Verbose Debugging

```bash
# Enable detailed error reporting
./scripts/run-eval-tests.sh --verbose eval

# Check individual module
nix-instantiate --eval --strict tests/eval-tests.nix -A moduleTests.MODULE_NAME
```

## Performance Characteristics

- **Evaluation Tests**: ~5-10 seconds for complete suite
- **Individual Module Tests**: ~1-2 seconds per module
- **Schema Validation**: <1 second per configuration
- **Dependency Analysis**: ~2-3 seconds for full dependency graph
- **JSON Report Generation**: ~1-2 seconds

## Best Practices

### Writing Tests
1. **Use safe evaluation** for all user-provided expressions
2. **Validate schemas** before detailed testing
3. **Check dependencies** early in test pipeline
4. **Provide clear error messages** with actionable suggestions

### Module Development
1. **Follow flake-parts patterns** consistently
2. **Validate configurations** against MCP schemas
3. **Test dependency relationships** thoroughly
4. **Document module purposes** and dependencies

### CI Integration
1. **Use JSON output** for machine parsing
2. **Store test artifacts** for debugging
3. **Set appropriate timeouts** for evaluation tests
4. **Monitor quality metrics** over time

This testing framework ensures comprehensive validation of MCP flake-modules while maintaining fast execution times and clear error reporting for effective development workflows.