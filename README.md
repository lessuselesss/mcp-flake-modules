# MCP Flake-Modules

A flake-parts based system for dynamic MCP (Model Context Protocol) server management that integrates seamlessly with Nix development templates.

## 🚀 Quick Start

```bash
# Add to your flake inputs
inputs.mcp-modules.url = "github:lessuselesss/mcp-flake-modules";

# Import in your flake
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpDevGroup
];

# Start development servers
nix run .#mcp-dev
```

## 📖 Overview

**Problem**: MCP servers running continuously waste tokens and resources. Managing multiple servers manually is complex and error-prone.

**Solution**: A modular, on-demand MCP server management system that enables:
- 🎯 **Dynamic launching** - Servers start only when needed
- 🔧 **Group-based management** - Logical server collections for different contexts
- 🧩 **Modular composition** - Import only what your project needs
- 🔄 **Template integration** - Clean integration with existing dev templates
- 💾 **Zero code duplication** - Shared modules across projects

## 🏗️ Architecture

```
mcp-flake-modules/
├── flake.nix                    # Main flake with flakeModules outputs
├── modules/
│   ├── core.nix                 # Base MCP infrastructure
│   ├── servers/                 # Individual server modules
│   │   ├── git.nix              # Git operations
│   │   ├── filesystem.nix       # File system access
│   │   ├── github.nix           # GitHub integration
│   │   ├── context7.nix         # Documentation/library access
│   │   └── fetch.nix            # Web content fetching
│   ├── groups/                  # Predefined server groups
│   │   ├── dev.nix              # Development tools
│   │   ├── web.nix              # Web development
│   │   ├── ai.nix               # AI/LLM services
│   │   └── data.nix             # Database/data tools
│   └── launcher/                # Runtime management
└── examples/                    # Usage examples
    ├── basic-usage/
    └── template-integration/
```

## 🎯 Features

### Dynamic Server Management
- **On-demand launching**: Servers start only when needed
- **PID management**: Robust process tracking and cleanup
- **Health monitoring**: Automatic startup verification
- **Graceful shutdown**: Clean termination with fallback force-kill

### Group-Based Operations
- **Logical collections**: Related servers grouped together (dev, web, ai, data)
- **Dependency management**: Groups can depend on other groups
- **Custom groups**: Create project-specific server collections
- **Selective starting**: Choose which groups to activate

### Modular Composition
- **Flake-parts integration**: Clean module separation and composition
- **Selective imports**: Import only needed functionality
- **Configuration overrides**: Template-specific customizations
- **No code duplication**: Shared modules across projects

### Development Integration
- **Rich CLI tools**: Comprehensive management commands
- **Environment setup**: Automatic directory and configuration creation
- **Status monitoring**: Real-time server status and resource usage
- **Log management**: Centralized logging with per-server log files

## 📦 Available Modules

### Core Module (`mcpCore`)
**Always required** - Provides base infrastructure, launcher apps, and configuration system.

### Server Modules
| Module | Description | Groups |
|--------|-------------|--------|
| `mcpGit` | Git operations and repository management | dev, vcs |
| `mcpFilesystem` | File system access and manipulation | dev, core |
| `mcpGithub` | GitHub API integration | dev, vcs, web |
| `mcpContext7` | Library documentation and code examples | ai, docs, dev |
| `mcpFetch` | Web content fetching and API calls | web, api, dev |
| `mcpPuppeteer` | Browser automation and testing | web |
| `mcpSqlite` | SQLite database operations | data |
| `mcpPostgres` | PostgreSQL database operations | data |
| `mcpRedis` | Redis operations and caching | data |

### Group Modules
| Module | Servers | Use Case |
|--------|---------|----------|
| `mcpDevGroup` | git, filesystem, github | Core development workflow |
| `mcpWebGroup` | fetch, puppeteer, brave-search | Web development and testing |
| `mcpAiGroup` | context7, openai, anthropic | AI-assisted development |
| `mcpDataGroup` | sqlite, postgres, redis | Database and data operations |

## 🛠️ Usage

### Basic Usage

```nix
{
  inputs.mcp-modules.url = "github:lessuselesss/mcp-flake-modules";

  outputs = inputs@{ flake-parts, mcp-modules, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        mcp-modules.flakeModules.mcpCore
        mcp-modules.flakeModules.mcpDevGroup
      ];
    };
}
```

### Template Integration

```nix
{
  # Existing template inputs...
  inputs.mcp-modules.url = "github:lessuselesss/mcp-flake-modules";

  outputs = inputs@{ flake-parts, mcp-modules, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        # Existing template modules...
        mcp-modules.flakeModules.mcpCore
        mcp-modules.flakeModules.mcpDevGroup
        mcp-modules.flakeModules.mcpAiGroup
      ];

      # Template-specific overrides
      perSystem.mcp.groups.dev.autoStart = false;
    };
}
```

### Server Management

```bash
# Start server groups
nix run .#mcp-dev      # Development servers
nix run .#mcp-web      # Web development servers
nix run .#mcp-ai       # AI assistance servers
nix run .#mcp-data     # Database servers

# Monitor and control
nix run .#mcp-status   # Check server status
nix run .#mcp-stop     # Stop all servers

# Development tools
mcp-dev help           # Show all commands
mcp-dev logs git       # View server logs
mcp-dev status         # Detailed status
```

## ⚙️ Configuration

### Server Configuration

```nix
perSystem.mcp.servers.git.config = {
  repositoryPath = "./";
  allowPush = true;
  enableHooks = true;
};
```

### Group Configuration

```nix
perSystem.mcp.groups.dev = {
  servers = [ "git" "filesystem" "github" ];
  autoStart = false;
  dependencies = [];
};
```

### Environment Variables

```bash
# Required for specific servers
export GITHUB_TOKEN="your_github_token"
export CONTEXT7_TOKEN="your_context7_token"
export OPENAI_API_KEY="your_openai_key"
export ANTHROPIC_API_KEY="your_anthropic_key"
```

## 🎯 Use Cases

### Web Development
```nix
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpWebGroup
  mcp-modules.flakeModules.mcpDevGroup
];
```
- Fetch server for API testing and content retrieval
- Puppeteer for browser automation and testing
- Git and GitHub for version control
- Filesystem for project file management

### AI-Assisted Development
```nix
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpAiGroup
  mcp-modules.flakeModules.mcpDevGroup
];
```
- Context7 for up-to-date library documentation
- OpenAI/Anthropic for code generation and analysis
- Git for code management
- GitHub for collaboration

### Data-Driven Applications
```nix
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpDataGroup
  mcp-modules.flakeModules.mcpDevGroup
];
```
- SQLite/PostgreSQL for database operations
- Redis for caching and session management
- Git for schema versioning
- Filesystem for data file management

### Full-Stack Development
```nix
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpWebGroup
  mcp-modules.flakeModules.mcpDataGroup
  mcp-modules.flakeModules.mcpAiGroup
  mcp-modules.flakeModules.mcpDevGroup
];
```
- Complete development environment
- Web + database + AI capabilities
- Comprehensive toolchain access

## 🔧 Development

### Requirements
- Nix with flakes enabled
- flake-parts
- mcp-servers-nix (automatically included)

### Development Environment

```bash
git clone https://github.com/lessuselesss/mcp-flake-modules
cd mcp-flake-modules
nix develop

# Run checks
nix flake check

# Format code
nixfmt *.nix modules/**/*.nix
```

### Adding New Servers

1. Create server module in `modules/servers/new-server.nix`
2. Add to `flake.nix` flakeModules
3. Include in appropriate group modules
4. Update documentation

### Testing

```bash
# Test basic functionality
cd examples/basic-usage
nix run .#demo

# Test template integration
cd examples/template-integration
nix run .#template-init
nix run .#dev-start
```

## 📚 Examples

- **[Basic Usage](examples/basic-usage/)** - Simple MCP setup and usage
- **[Template Integration](examples/template-integration/)** - Integration with development templates

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-server`
3. Make changes and test with examples
4. Submit a pull request

## 📄 License

MIT License - see [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [mcp-servers-nix](https://github.com/natsukium/mcp-servers-nix) - Provides the underlying MCP server packages
- [flake-parts](https://github.com/hercules-ci/flake-parts) - Enables modular flake composition
- [Model Context Protocol](https://modelcontextprotocol.io/) - The protocol enabling AI model integration

---

**Start building with dynamic MCP server management today!** 🚀