# MCP Flake-Modules Pre-Commit System

Comprehensive quality assurance and validation system for MCP (Model Context Protocol) server flake-modules, inspired by nixos-dendrix patterns with MCP-specific validations.

## 🚀 Quick Start

### Installation
```bash
# Install pre-commit hooks
./scripts/run-precommit-hooks.sh install

# Run all commit-stage hooks
./scripts/run-precommit-hooks.sh run

# Run MCP-specific validations
./scripts/run-precommit-hooks.sh mcp --verbose
```

### Development Workflow
```bash
# Before committing: format and validate
./scripts/run-precommit-hooks.sh format
./scripts/run-precommit-hooks.sh quality --all-files

# Quick validation
./scripts/run-precommit-hooks.sh fast

# Full test suite
./scripts/run-precommit-hooks.sh test

# CI-equivalent validation
./scripts/run-precommit-hooks.sh ci
```

## 📋 Hook Categories

### 🔧 MCP-Specific Validation
- **Server module structure** - Validates flake-parts wrapper, package exports, MCP config
- **Group configurations** - Validates server groupings and nixosModules exports
- **Launcher apps** - Validates app exports and program definitions
- **Package availability** - Checks nixpkgs package availability (manual stage)

### 🏗️ Flake-Parts Structure
- **Module structure** - Ensures `{ inputs, ... }:` pattern and flake outputs
- **Export consistency** - Validates export naming patterns
- **Input parameters** - Detects bare NixOS modules, validates structure
- **Import consistency** - Ensures modules are properly imported

### 🎨 Code Quality
- **alejandra** - Nix code formatting (check/auto-format)
- **statix** - Anti-pattern detection and suggestions
- **deadnix** - Dead code detection
- **nix-syntax** - Comprehensive syntax validation

### 🔒 Security & Best Practices
- **detect-secrets** - Hardcoded secret detection with baseline
- **ggshield** - GitGuardian enterprise security scanning
- **shellcheck** - Shell script quality and security validation

### 🧪 Integration & Testing
- **Evaluation tests** - Comprehensive Nix evaluation testing
- **Flake validation** - Structure and metadata validation
- **Build testing** - Verify outputs can be enumerated/built

## 🛠️ Manual Operations

### Run comprehensive tests
```bash
./scripts/run-precommit-hooks.sh manual --verbose
```

### Auto-format all code
```bash
./scripts/run-precommit-hooks.sh format
```

### Security-focused validation
```bash
./scripts/run-precommit-hooks.sh security --all-files
```

## 📊 Performance Characteristics

- **Fast hooks** (<2s): Structure validation, syntax checks
- **Medium hooks** (2-10s): Quality analysis (statix, deadnix)
- **Slow hooks** (>10s): Comprehensive testing, package availability (manual stage)

## 🎯 Integration Points

### Git Workflow
- **Automatic**: Hooks run on `git commit`
- **Manual**: Run specific hook categories as needed
- **CI/CD**: Full validation pipeline for automated testing

### Development Tools
- **Editor integration**: Run hooks on file save
- **CI integration**: pre-commit.ci for automated fixes
- **Quality metrics**: Track hook performance and success rates

## 📚 Documentation

- **[Complete Hook Documentation](docs/PRE_COMMIT_HOOKS.md)** - Detailed hook descriptions and usage
- **Configuration**: `.pre-commit-config.yaml` - Full hook configuration
- **Secrets Management**: `.secrets.baseline` - Baseline for secret detection

## 🔧 Customization

### Skip hooks temporarily
```bash
SKIP=statix-check,deadnix-check git commit -m "message"
```

### Run specific hooks
```bash
pre-commit run validate-mcp-server-structure --verbose
pre-commit run --hook-stage manual comprehensive-test-suite
```

### Update configuration
Edit `.pre-commit-config.yaml` to:
- Modify hook arguments
- Change file patterns
- Add/remove hooks
- Adjust performance settings

## 🎪 Example Workflows

### New MCP Server Development
```bash
# 1. Create server module
vim modules/servers/my-server.nix

# 2. Validate structure
./scripts/run-precommit-hooks.sh mcp

# 3. Check quality
./scripts/run-precommit-hooks.sh quality --fix

# 4. Final validation
./scripts/run-precommit-hooks.sh run --all-files
```

### Release Preparation
```bash
# 1. Format all code
./scripts/run-precommit-hooks.sh format

# 2. Run comprehensive validation
./scripts/run-precommit-hooks.sh ci

# 3. Run manual test suite
./scripts/run-precommit-hooks.sh manual
```

### Daily Development
```bash
# Quick checks before commit
./scripts/run-precommit-hooks.sh fast

# Quality review
./scripts/run-precommit-hooks.sh quality --verbose

# Security scan
./scripts/run-precommit-hooks.sh security
```

---

**Built with inspiration from nixos-dendrix patterns, enhanced for MCP-specific validation requirements.**
