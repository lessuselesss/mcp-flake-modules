# MCP Flake-Modules Project - AI Assistant Instructions

Project-specific guidance for AI assistants working on this MCP (Model Context Protocol) flake-modules system.

## 🎯 Project Overview

This is an **MCP server management system** using flake-parts architecture that provides:
- **Modular MCP server configurations** via flake-parts modules
- **Group-based server collections** (dev, web, ai, data)
- **Comprehensive testing infrastructure** with pre-commit validation
- **Development environment** with quality assurance tools

## 📐 Architecture

### Core Components
- **Core Infrastructure**: Base MCP functionality (`modules/core.nix`)
- **Server Modules**: Individual MCP server configurations (`modules/servers/`)
- **Group Modules**: Curated server collections (`modules/groups/`)
- **Testing Harness**: Comprehensive validation and CI/CD system

### Flake-Parts Structure
All modules follow the flake-parts pattern:
```nix
{ inputs, ... }:
{
  flake.flakeModules.MODULE-NAME = {
    # Module configuration here
  };
}
```

## 🔧 Development Standards

### Module Organization
- **Core modules**: Essential MCP infrastructure
- **Server modules**: Individual MCP server configurations
- **Group modules**: Pre-configured server collections for common use cases

### Quality Assurance
- **Pre-commit hooks**: Comprehensive validation pipeline
- **Testing framework**: Multi-layer validation system
- **Documentation standards**: Clear, concise project documentation

### Validation Requirements
- All modules must pass flake-parts structure validation
- Pre-commit hooks must pass before commits
- Documentation must be kept current with code changes

## 🛠️ Key Commands

### Development
```bash
# Enter development environment
nix develop

# Format code
nixfmt *.nix

# Validate flake
nix flake check

# Run comprehensive tests
nix build .#checks
```

### Testing
```bash
# Run evaluation tests
./scripts/run-eval-tests.sh

# Test module imports
nix-unit tests/

# Validate structure
nix flake check --no-build
```

## 📊 Project Goals

This system aims to:
1. **Simplify MCP server management** through modular flake-parts architecture
2. **Provide curated server groups** for common development workflows
3. **Ensure quality** through comprehensive testing and validation
4. **Enable easy extension** with new servers and configurations

## 🚀 Usage Patterns

Users can:
- Import individual server modules: `inputs.mcp-flake-modules.flakeModules.mcpGit`
- Use pre-configured groups: `inputs.mcp-flake-modules.flakeModules.mcpDevGroup`
- Extend with custom configurations while maintaining validation standards

## 📝 Documentation Philosophy

- **Concise but complete**: Essential information without verbosity
- **Usage-focused**: Practical examples and clear commands
- **Quality-driven**: Testing and validation as first-class concerns
- **Modular**: Each component clearly documented and self-contained