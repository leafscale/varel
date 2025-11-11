# Varel Server

Multi-worker picoev server for the Varel web framework.

## Overview

The server module provides a high-performance multi-worker HTTP server architecture:

- **Master Process** - Spawns and monitors worker processes
- **Worker Processes** - Independent OS processes with picoev event loops
- **picoev Integration** - High-performance event-driven I/O using Linux epoll
- **Process Management** - Automatic worker restart, graceful shutdown
- **Database Per Worker** - Each worker maintains one PostgreSQL connection

## Architecture

```
Master Process
├── Spawns N worker processes (N = CPU cores by default)
├── Monitors worker health
├── Handles SIGTERM/SIGINT for graceful shutdown
└── Auto-restarts crashed workers

Worker Process (×N)
├── Separate OS process (memory isolation)
├── picoev event loop (Linux epoll)
├── Binds to same port via SO_REUSEPORT
├── One database connection (lazy init)
└── Handles HTTP requests via router
```

### Why Multi-Worker?

**Performance Benefits:**
- 6-14x faster than single-process servers
- Utilizes all CPU cores (e.g., 16 workers on 16-core CPU)
- Process isolation prevents cascading failures
- Automatic worker restart on crashes

**Connection Management:**
- Each worker = 1 database connection
- Total connections = worker count (typically = CPU count)
- No connection pooling needed
- Simple, predictable resource usage

## Components

### Master Process (`master.v`)

Manages worker processes and handles signals:

```v
pub struct Master {
    router &router.Router
    config MasterConfig
mut:
    workers []WorkerProcess
    running bool
}
```

**Responsibilities:**
- Spawn worker processes with VAREL_PROCESS_TYPE=worker
- Monitor worker health
- Handle SIGTERM/SIGINT for graceful shutdown
- Restart crashed workers

### Worker Process (`worker.v`)

Runs picoev event loop to handle HTTP requests:

```v
pub struct Worker {
    id     int
    router &router.Router
    config WorkerConfig
mut:
    picoev &picoev.Picoev
}
```

**Responsibilities:**
- Bind to listen address via SO_REUSEPORT
- Run picoev event loop (Linux epoll)
- Route HTTP requests via Varel router
- Maintain one database connection

### picoev Adapter (`picoev_adapter.v`)

Bridges picoev and Varel's HTTP types:

```v
pub fn varel_http_callback(data voidptr, req picohttpparser.Request, mut res picohttpparser.Response) {
    // Convert picohttpparser.Request → varel.Context
    // Execute middleware + handler
    // Convert varel.Response → picohttpparser.Response
}
```

## Configuration

### MasterConfig

```v
pub struct MasterConfig {
    addr          string         // Listen address (e.g., ":8080")
    workers       int            // Worker count (0 = auto-detect CPU count)
    worker_config WorkerConfig   // Per-worker configuration

    // Database config (passed to workers via env vars)
    db_host     string
    db_port     int
    db_name     string
    db_user     string
    db_password string
    db_sslmode  string
    has_db      bool
}
```

### WorkerConfig

```v
pub struct WorkerConfig {
    host              string = ''
    port              int    = 8080
    timeout_secs      int    = 30
    max_read          int    = 8192
    max_write         int    = 16384
    enable_cpu_pin    bool   = false  // Disabled - let OS handle scheduling
}
```

## Usage

### Via App Builder (Recommended)

```v
import leafscale.varel.app as varel_app

fn main() {
    mut app := varel_app.new('myapp')

    // Configure server
    app.config.server.addr = ':8080'
    app.config.server.workers = 0  // Auto-detect CPU count
    app.config.server.read_timeout_secs = 30
    app.config.server.write_timeout_secs = 30

    // Register routes
    app.get('/', home_handler)!

    // Start server (spawns workers, blocks forever)
    app.listen(':8080')
}
```

### Direct Master/Worker Creation

```v
import leafscale.varel.server

fn main() {
    mut r := router.new_router()
    r.get('/', home_handler)!

    config := server.MasterConfig{
        addr: ':8080'
        workers: 0  // Auto-detect
        worker_config: server.WorkerConfig{
            timeout_secs: 30
            max_read: 8192
            max_write: 16384
        }
    }

    mut master := server.new_master(r, config)
    master.setup_signal_handlers()
    master.start()!
}
```

## Process Detection

Workers detect their role via environment variable:

```v
pub enum ProcessType {
    master
    worker
}

pub fn detect_process_type() ProcessType {
    process_type := os.getenv('VAREL_PROCESS_TYPE')
    if process_type == 'worker' {
        return .worker
    }
    return .master
}
```

When `app.listen()` is called:
1. Checks VAREL_PROCESS_TYPE environment variable
2. If 'worker' → runs as worker process
3. If empty/master → spawns workers and runs as master

## Signal Handling

Master process handles graceful shutdown:

```v
pub fn (mut m Master) setup_signal_handlers() {
    // Handle SIGTERM and SIGINT
    os.signal_opt(.int, fn [mut m] (_ os.Signal) {
        m.shutdown()
    }) or {}

    os.signal_opt(.term, fn [mut m] (_ os.Signal) {
        m.shutdown()
    }) or {}
}

pub fn (mut m Master) shutdown() {
    m.running = false
    // Kill all worker processes
    for worker in m.workers {
        os.kill(worker.pid, .term)
    }
}
```

## Database Connections

Each worker creates one database connection:

```v
// In your controller
pub fn (c ProductsController) index(mut ctx varel.Context) varel.Response {
    mut db := ctx.db!  // Access worker's database connection
    rows := db.exec('SELECT * FROM products')!
    // ... use rows ...
}
```

**Total Connections:**
- 16-core CPU = 16 workers = 16 database connections
- 8-core CPU = 8 workers = 8 connections
- Well within PostgreSQL default limits (100 connections)

## Performance

Varel vs Veb (200+ routes, 30s duration, 100 connections):

| Metric | Varel | Veb | Advantage |
|--------|-------|-----|-----------|
| Avg Req/sec | 236K | 23K | **9.1x faster** |
| Latency | 0.23ms | 3-6ms | **12-25x lower** |
| Consistency | 1.5% variance | High variance | O(k) routing |

**Key Insight:** Varel maintains ~236K req/sec across ALL route types (deep nested, wildcards, etc.) due to O(k) radix tree routing.

## Implementation Files

- `master.v` - Master process manager
- `worker.v` - Worker process with picoev event loop
- `picoev_adapter.v` - Bridge between picoev and Varel HTTP types
- `process.v` - Process type detection
- `signals.v` - Signal handling (SIGTERM/SIGINT)
- `handler.v` - HTTP request handling logic

## Future Enhancements

- HTTPS/TLS support (when V adds server-side TLS)
- HTTP/2 support
- WebSocket upgrade handling
- Worker health metrics
- Request rate limiting per worker
- Connection metrics and monitoring
