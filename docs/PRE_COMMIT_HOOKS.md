# MCP Flake-Modules Pre-Commit Hooks Documentation

Comprehensive quality assurance system for MCP server flake-modules, inspired by nixos-dendrix patterns with MCP-specific validations.

## 🎯 Overview

This pre-commit system provides multi-layered validation specifically designed for MCP (Model Context Protocol) server modules built with flake-parts architecture. It combines proven patterns from the nixos-dendrix project with specialized hooks for MCP-specific validation.

## 📋 Hook Categories

### 1. MCP-Specific Validation Hooks

#### `validate-mcp-server-structure`
- **Purpose**: Validates MCP server module structure and configuration
- **Checks**:
  - Flake-parts wrapper (`{ inputs, ... }:`)
  - Package export (`flake.packages`)
  - MCP configuration (command, args, env)
- **Files**: `modules/servers/*.nix`
- **Stage**: commit

#### `validate-mcp-group-configs`
- **Purpose**: Validates MCP server group configurations
- **Checks**:
  - Server definitions
  - NixOS module exports
- **Files**: `modules/groups/*.nix`
- **Stage**: commit

#### `validate-launcher-apps`
- **Purpose**: Validates launcher app configurations
- **Checks**:
  - App exports (`flake.apps`)
  - Program definitions
- **Files**: `modules/launchers/*.nix`
- **Stage**: commit

#### `check-mcp-package-availability` *(manual)*
- **Purpose**: Checks if MCP server packages are available in nixpkgs
- **Checks**: Package references against nixpkgs
- **Files**: `modules/servers/*.nix`
- **Stage**: manual
- **Usage**: `pre-commit run --hook-stage manual check-mcp-package-availability`

### 2. Flake-Parts Structure Validation

#### `validate-flake-parts-structure`
- **Purpose**: Ensures all modules follow flake-parts patterns
- **Checks**:
  - Function signature (`{ inputs, ... }:`)
  - Flake outputs (packages, nixosModules, apps)
  - Input parameter usage
- **Files**: `modules/*.nix`
- **Stage**: commit

#### `check-export-consistency`
- **Purpose**: Validates export pattern consistency
- **Checks**: Export naming conventions and patterns
- **Files**: `modules/*.nix`
- **Stage**: commit

#### `validate-input-parameters`
- **Purpose**: Validates input parameter usage and structure
- **Checks**:
  - Bare NixOS module detection
  - Proper parameter structure
- **Files**: `modules/*.nix`
- **Stage**: commit

#### `check-import-consistency`
- **Purpose**: Ensures all modules are properly imported
- **Checks**: Module references in `default.nix`
- **Files**: `modules/*.nix`
- **Stage**: commit

### 3. Code Quality Hooks

#### Formatting
- **`alejandra-check`**: Check Nix formatting (commit stage)
- **`alejandra-format`**: Auto-format Nix files (manual stage)
- **`nixpkgs-fmt-check`**: Alternative formatter check (manual stage)

#### Analysis
- **`statix-check`**: Anti-pattern detection and suggestions
- **`deadnix-check`**: Dead code detection
- **`nix-syntax-validation`**: Comprehensive syntax validation

### 4. Security and Best Practice Hooks

#### Security Scanning
- **`detect-secrets`**: Hardcoded secret detection with baseline support
- **`ggshield`**: GitGuardian enterprise security scanning
- **`shellcheck`**: Shell script security and quality validation

#### File Validation
- **`check-added-large-files`**: Prevent large files (>1MB)
- **`check-merge-conflict`**: Detect merge conflict markers
- **`check-yaml/json/toml`**: Syntax validation for configuration files

### 5. Integration and Build Hooks

#### Testing
- **`run-evaluation-tests`**: Run comprehensive Nix evaluation tests
- **`flake-structure-validation`**: Validate flake structure and metadata
- **`build-test-without-evaluation`**: Test flake output enumeration (manual)

#### Advanced Testing *(manual stage)*
- **`comprehensive-test-suite`**: Run complete test suite
- **`full-flake-check`**: Complete flake validation
- **`build-verification`**: Verify builds without installation

### 6. Documentation and Structure

#### Documentation
- **`markdownlint`**: Markdown file validation
- **`validate-documentation`**: Check documentation completeness (manual)

#### Structure
- **`ensure-executable-scripts`**: Make shell scripts executable
- **`validate-directory-structure`**: Ensure required directories exist

## 🚀 Usage Guide

### Installation

```bash
# Install pre-commit
nix shell nixpkgs#pre-commit

# Install hooks
pre-commit install

# Verify installation
pre-commit --version
```

### Running Hooks

#### Automatic (on commit)
```bash
git add .
git commit -m "your message"
# Hooks run automatically
```

#### Manual Execution
```bash
# Run all commit-stage hooks
pre-commit run --all-files

# Run specific hook
pre-commit run validate-mcp-server-structure
pre-commit run statix-check

# Run manual-stage hooks
pre-commit run --hook-stage manual check-mcp-package-availability
pre-commit run --hook-stage manual comprehensive-test-suite
```

#### Testing and Development
```bash
# Run comprehensive test suite
pre-commit run --hook-stage manual comprehensive-test-suite

# Full flake validation
pre-commit run --hook-stage manual full-flake-check

# Format all Nix files
pre-commit run --hook-stage manual alejandra-format
```

### Common Workflows

#### New MCP Server Development
```bash
# 1. Create server module
vim modules/servers/my-server.nix

# 2. Run MCP-specific validations
pre-commit run validate-mcp-server-structure
pre-commit run validate-flake-parts-structure

# 3. Check package availability
pre-commit run --hook-stage manual check-mcp-package-availability

# 4. Full validation
pre-commit run --all-files
```

#### Code Quality Review
```bash
# Format code
pre-commit run --hook-stage manual alejandra-format

# Run quality checks
pre-commit run statix-check
pre-commit run deadnix-check

# Security scan
pre-commit run detect-secrets
pre-commit run ggshield
```

#### CI/Release Preparation
```bash
# Complete validation suite
pre-commit run --hook-stage manual comprehensive-test-suite

# Verify builds
pre-commit run --hook-stage manual build-verification

# Final checks
pre-commit run --all-files
```

## 📊 Hook Performance

### Fast Hooks (< 2 seconds)
- `validate-mcp-server-structure`
- `validate-flake-parts-structure`
- `check-export-consistency`
- `nix-syntax-validation`
- File validation hooks

### Medium Hooks (2-10 seconds)
- `statix-check`
- `deadnix-check`
- `alejandra-check`
- `run-evaluation-tests`

### Slow Hooks (> 10 seconds, manual stage)
- `check-mcp-package-availability`
- `comprehensive-test-suite`
- `build-verification`

## 🔧 Configuration

### Customizing Hooks

Edit `.pre-commit-config.yaml`:

```yaml
# Disable specific hooks
repos:
  - repo: local
    hooks:
      - id: statix-check
        # ... configuration
        skip: true  # Disable this hook

# Modify file patterns
      - id: validate-mcp-server-structure
        files: '^modules/servers/.*\.nix$'  # Custom pattern

# Add arguments
      - id: alejandra-check
        args: ['--check', '--diff']
```

### Environment Variables

```bash
# Skip specific hooks for one commit
SKIP=statix-check git commit -m "message"

# Skip multiple hooks
SKIP=statix-check,deadnix-check git commit -m "message"

# Force run manual hooks
pre-commit run --hook-stage manual --all-files
```

### Baseline Management

```bash
# Update secrets baseline
detect-secrets scan --update .secrets.baseline

# Scan for new secrets
detect-secrets scan --baseline .secrets.baseline
```

## 🎯 Best Practices

### Development Workflow
1. **Start with structure validation** - Fix flake-parts issues first
2. **Run MCP-specific checks** - Ensure proper MCP module structure
3. **Apply code quality** - Format and lint before committing
4. **Security scan** - Always check for secrets before pushing
5. **Integration test** - Use manual hooks for comprehensive validation

### Performance Optimization
- Use `fail_fast: false` to see all issues at once
- Run expensive hooks in manual stage
- Leverage parallel execution for independent checks
- Cache results where possible

### CI Integration
- All commit hooks run in CI automatically
- Manual hooks available for advanced CI stages
- Pre-commit.ci integration for automatic fixes
- Artifact collection for test reports

## 🐛 Troubleshooting

### Common Issues

#### "Command not found" errors
```bash
# Install missing tools via Nix
nix shell nixpkgs#statix nixpkgs#deadnix nixpkgs#alejandra

# Or let hooks use nix run (fallback behavior)
# Hooks automatically use 'nix run nixpkgs#tool' as fallback
```

#### Hook fails with exit code 1
```bash
# Run specific hook with verbose output
pre-commit run validate-mcp-server-structure --verbose

# Check hook configuration
pre-commit run --hook-stage manual --all-files --verbose
```

#### Performance issues
```bash
# Run only fast hooks
pre-commit run --hook-stage commit

# Skip slow hooks temporarily
SKIP=check-mcp-package-availability,comprehensive-test-suite git commit -m "message"
```

### Debugging Hooks

```bash
# Test single file
pre-commit run validate-mcp-server-structure --files modules/servers/test.nix

# Show hook configuration
pre-commit run --list

# Validate configuration
pre-commit validate-config
```

## 📈 Integration with Development Tools

### Editor Integration
- **VS Code**: Pre-commit extension available
- **Vim/Neovim**: Run hooks on save
- **Emacs**: Magit integration

### CI/CD Integration
- **GitHub Actions**: pre-commit.ci integration
- **GitLab CI**: pre-commit Docker containers
- **Local CI**: Hooks in development scripts

### Quality Metrics
- **Coverage**: Track validation coverage
- **Performance**: Monitor hook execution time
- **Success Rate**: Track hook pass/fail rates

---

This comprehensive pre-commit system ensures high-quality, secure, and well-structured MCP flake-modules with automated validation at every step of the development process.