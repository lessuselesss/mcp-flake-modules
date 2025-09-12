# modules/groups/data.nix - Data and Database Server Group

```nix
{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.data = {
      description = "Database and data management tools";

      servers = [ "sqlite" "postgres" "redis" ];

      autoStart = false;

      dependencies = [];  # Independent data services
    };

    # Data-specific applications
    apps = {
      mcp-data-setup = {
        type = "app";
        program = pkgs.writeShellScript "mcp-data-setup" ''
          set -euo pipefail

          echo "Setting up data server environment..."

          # Create data directories
          data_dir="''${XDG_DATA_HOME:-$HOME/.local/share}/mcp-data"
          mkdir -p "$data_dir"/{sqlite,postgres,redis}

          echo "Data directories created at: $data_dir"

          # Check for database availability
          echo "Checking database server availability:"

          if command -v sqlite3 >/dev/null; then
            echo "✓ SQLite available"
          else
            echo "✗ SQLite not available (install sqlite)"
          fi

          if command -v psql >/dev/null; then
            echo "✓ PostgreSQL client available"
          else
            echo "✗ PostgreSQL client not available (install postgresql)"
          fi

          if command -v redis-cli >/dev/null; then
            echo "✓ Redis client available"
          else
            echo "✗ Redis client not available (install redis)"
          fi

          echo
          echo "Database connection configuration:"
          echo "=================================="
          echo "SQLite databases will be stored in: $data_dir/sqlite/"
          echo "PostgreSQL connection: postgresql://user:pass@localhost:5432/dbname"
          echo "Redis connection: redis://localhost:6379"
          echo

          # Create sample SQLite database
          sample_db="$data_dir/sqlite/sample.db"
          if [[ ! -f "$sample_db" ]] && command -v sqlite3 >/dev/null; then
            echo "Creating sample SQLite database..."
            sqlite3 "$sample_db" << 'EOF'
            CREATE TABLE users (
              id INTEGER PRIMARY KEY,
              name TEXT NOT NULL,
              email TEXT UNIQUE,
              created_at DATETIME DEFAULT CURRENT_TIMESTAMP
            );

            INSERT INTO users (name, email) VALUES
              ('Alice', 'alice@example.com'),
              ('Bob', 'bob@example.com'),
              ('Charlie', 'charlie@example.com');
          EOF
            echo "Sample database created: $sample_db"
          fi

          echo "Data server environment setup complete!"
        '';
      };

      mcp-data-test = {
        type = "app";
        program = pkgs.writeShellScript "mcp-data-test" ''
          set -euo pipefail

          echo "Testing data server functionality..."

          # Start data servers
          echo "Starting data servers..."
          ${config.apps.mcp-data.program}

          sleep 3

          # Test each server
          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"

          echo "Data server status:"
          for server in sqlite postgres redis; do
            if [[ -f "$state_dir/$server.pid" ]] && kill -0 "$(cat "$state_dir/$server.pid")" 2>/dev/null; then
              echo "✓ $server MCP server is running"
            else
              echo "✗ $server MCP server is not running"
            fi
          done

          echo
          echo "Testing database connectivity..."

          # Test SQLite
          data_dir="''${XDG_DATA_HOME:-$HOME/.local/share}/mcp-data"
          if [[ -f "$data_dir/sqlite/sample.db" ]] && command -v sqlite3 >/dev/null; then
            echo "✓ SQLite sample database accessible"
            echo "  Tables: $(sqlite3 "$data_dir/sqlite/sample.db" ".tables")"
          fi

          echo "Data server test complete!"
        '';
      };

      mcp-data-backup = {
        type = "app";
        program = pkgs.writeShellScript "mcp-data-backup" ''
          set -euo pipefail

          backup_dir="''${1:-$HOME/mcp-data-backup-$(date +%Y%m%d-%H%M%S)}"
          data_dir="''${XDG_DATA_HOME:-$HOME/.local/share}/mcp-data"

          echo "Creating data backup at: $backup_dir"
          mkdir -p "$backup_dir"

          # Backup SQLite databases
          if [[ -d "$data_dir/sqlite" ]]; then
            echo "Backing up SQLite databases..."
            cp -r "$data_dir/sqlite" "$backup_dir/"
          fi

          # Backup PostgreSQL (would require pg_dump)
          if command -v pg_dump >/dev/null && [[ -n "''${POSTGRES_URL:-}" ]]; then
            echo "Backing up PostgreSQL database..."
            pg_dump "$POSTGRES_URL" > "$backup_dir/postgres-backup.sql"
          fi

          # Backup Redis (would require redis-cli)
          if command -v redis-cli >/dev/null; then
            echo "Backing up Redis data..."
            redis-cli --rdb "$backup_dir/redis-backup.rdb" || true
          fi

          echo "Backup completed: $backup_dir"
        '';
      };
    };

    # Data development environment
    devShells.data-dev = pkgs.mkShell {
      buildInputs = with pkgs; [
        sqlite
        postgresql
        redis
        jq

        # Database tools
        sqlite-web    # Web interface for SQLite
        pgcli         # Better PostgreSQL CLI
        redis-tui     # TUI for Redis

        # Data processing tools
        csvkit        # CSV toolkit
        miller        # Data processing tool

        # MCP server packages (if available)
        # config.mcp.servers.sqlite.package
        # config.mcp.servers.postgres.package
        # config.mcp.servers.redis.package
      ];

      shellHook = ''
        export MCP_GROUP="data"

        # Database configuration
        export SQLITE_DATA_DIR="''${XDG_DATA_HOME:-$HOME/.local/share}/mcp-data/sqlite"
        export POSTGRES_URL="''${POSTGRES_URL:-postgresql://localhost:5432/postgres}"
        export REDIS_URL="''${REDIS_URL:-redis://localhost:6379}"

        echo "Data Development Environment with MCP"
        echo "===================================="
        echo "Available MCP servers: sqlite, postgres, redis"
        echo "Database tools: sqlite, psql, redis-cli, pgcli, redis-tui"
        echo "Data tools: csvkit, miller, jq"
        echo
        echo "Commands:"
        echo "  nix run .#mcp-data          - Start data server group"
        echo "  nix run .#mcp-data-setup    - Setup data environment"
        echo "  nix run .#mcp-data-test     - Test data functionality"
        echo "  nix run .#mcp-data-backup   - Backup data"
        echo "  nix run .#mcp-status        - Check server status"
        echo

        echo "Database Configuration:"
        echo "  SQLite data: $SQLITE_DATA_DIR"
        echo "  PostgreSQL: $POSTGRES_URL"
        echo "  Redis: $REDIS_URL"
        echo

        # Create data directory if it doesn't exist
        mkdir -p "$SQLITE_DATA_DIR"

        echo "Data development environment ready!"
        echo "Run 'nix run .#mcp-data-setup' to initialize databases"
        echo
      '';
    };

    # Data workflow packages
    packages = {
      data-query-helper = pkgs.writeShellScriptBin "mcp-data-query" ''
        set -euo pipefail

        db_type="''${1:-}"
        query="''${2:-}"

        if [[ -z "$db_type" ]] || [[ -z "$query" ]]; then
          echo "Usage: mcp-data-query <db_type> <query>"
          echo "Execute queries through MCP data servers"
          echo
          echo "Database types: sqlite, postgres, redis"
          echo
          echo "Examples:"
          echo "  mcp-data-query sqlite 'SELECT * FROM users;'"
          echo "  mcp-data-query postgres 'SELECT version();'"
          echo "  mcp-data-query redis 'INFO server'"
          exit 1
        fi

        echo "Executing $db_type query: $query"

        case "$db_type" in
          sqlite)
            data_dir="''${XDG_DATA_HOME:-$HOME/.local/share}/mcp-data"
            if [[ -f "$data_dir/sqlite/sample.db" ]]; then
              sqlite3 "$data_dir/sqlite/sample.db" "$query"
            else
              echo "No SQLite database found. Run 'nix run .#mcp-data-setup' first."
            fi
            ;;
          postgres)
            if command -v psql >/dev/null; then
              psql "''${POSTGRES_URL:-postgresql://localhost:5432/postgres}" -c "$query"
            else
              echo "PostgreSQL client not available"
            fi
            ;;
          redis)
            if command -v redis-cli >/dev/null; then
              echo "$query" | redis-cli
            else
              echo "Redis client not available"
            fi
            ;;
          *)
            echo "Unknown database type: $db_type"
            exit 1
            ;;
        esac
      '';

      data-migration-helper = pkgs.writeShellScriptBin "mcp-data-migrate" ''
        set -euo pipefail

        action="''${1:-help}"

        case "$action" in
          init)
            echo "Initializing migration system..."
            migrations_dir="./migrations"
            mkdir -p "$migrations_dir"

            cat > "$migrations_dir/001_initial.sql" << 'EOF'
            -- Initial migration
            CREATE TABLE IF NOT EXISTS schema_migrations (
              version INTEGER PRIMARY KEY,
              applied_at DATETIME DEFAULT CURRENT_TIMESTAMP
            );

            INSERT OR IGNORE INTO schema_migrations (version) VALUES (1);
            EOF

            echo "Migration system initialized in: $migrations_dir"
            ;;
          create)
            name="''${2:-}"
            if [[ -z "$name" ]]; then
              echo "Usage: mcp-data-migrate create <migration_name>"
              exit 1
            fi

            migrations_dir="./migrations"
            mkdir -p "$migrations_dir"

            timestamp=$(date +%Y%m%d%H%M%S)
            filename="$migrations_dir/''${timestamp}_''${name}.sql"

            cat > "$filename" << EOF
            -- Migration: $name
            -- Created: $(date)

            -- Add your migration SQL here

            EOF

            echo "Created migration: $filename"
            ;;
          run)
            echo "Running migrations..."
            migrations_dir="./migrations"

            if [[ ! -d "$migrations_dir" ]]; then
              echo "No migrations directory found. Run 'mcp-data-migrate init' first."
              exit 1
            fi

            # This would run migrations through MCP servers
            echo "Migration execution would be implemented here"
            ;;
          help)
            echo "Data Migration Helper"
            echo "===================="
            echo "Commands:"
            echo "  init             - Initialize migration system"
            echo "  create <name>    - Create new migration"
            echo "  run              - Run pending migrations"
            echo "  help             - Show this help"
            ;;
          *)
            echo "Unknown command: $action"
            echo "Run 'mcp-data-migrate help' for available commands"
            exit 1
            ;;
        esac
      '';

      data-analytics-helper = pkgs.writeShellScriptBin "mcp-data-analytics" ''
        set -euo pipefail

        echo "Data Analytics Helper"
        echo "===================="

        data_dir="''${XDG_DATA_HOME:-$HOME/.local/share}/mcp-data"

        # Basic analytics on SQLite sample data
        if [[ -f "$data_dir/sqlite/sample.db" ]] && command -v sqlite3 >/dev/null; then
          echo "Sample Database Analytics:"
          echo "========================="

          echo "User count: $(sqlite3 "$data_dir/sqlite/sample.db" "SELECT COUNT(*) FROM users;")"
          echo "Recent users:"
          sqlite3 "$data_dir/sqlite/sample.db" "SELECT name, created_at FROM users ORDER BY created_at DESC LIMIT 5;"

          echo
          echo "Table statistics:"
          sqlite3 "$data_dir/sqlite/sample.db" << 'EOF'
            .schema users
            SELECT 'Total rows: ' || COUNT(*) FROM users;
          EOF
        else
          echo "No sample database found. Run 'nix run .#mcp-data-setup' first."
        fi
      '';
    };
  };
}
```

## Data Group Features

- **Multi-Database Support**: SQLite, PostgreSQL, Redis integration
- **Data Management**: Backup, migration, and analytics tools
- **Development Environment**: Full database toolchain
- **Query Interface**: Unified query execution across databases
- **Migration System**: Database schema versioning and migration

## Included Servers

1. **SQLite Server**: Lightweight file-based database operations
2. **PostgreSQL Server**: Advanced relational database functionality
3. **Redis Server**: In-memory data structure operations

## Use Cases

- **Application Data**: Store and query application data
- **Analytics**: Data analysis and reporting
- **Caching**: Redis-based caching strategies
- **Development**: Local database development and testing
- **Data Migration**: Schema changes and data transformations

## Environment Configuration

```bash
# PostgreSQL connection
export POSTGRES_URL="postgresql://user:password@localhost:5432/database"

# Redis connection
export REDIS_URL="redis://localhost:6379"

# Data directory (optional, uses XDG standard by default)
export XDG_DATA_HOME="$HOME/.local/share"
```

## Database Setup

```bash
# Initialize data environment
nix run .#mcp-data-setup

# Start data servers
nix run .#mcp-data

# Test functionality
nix run .#mcp-data-test

# Query databases
mcp-data-query sqlite "SELECT * FROM users;"
mcp-data-query postgres "SELECT version();"
mcp-data-query redis "INFO server"
```

## Template Integration

```nix
# For data-driven applications
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpDataGroup
];

# Project-specific database configuration
perSystem = { ... }: {
  mcp.servers.postgres.config.maxConnections = 20;
  mcp.servers.redis.config.maxMemory = "256mb";
};
```