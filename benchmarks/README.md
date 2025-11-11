# Varel vs Veb Performance Benchmarks

This directory contains a comprehensive benchmark suite for comparing the performance of **Varel** and **Veb** web frameworks.

## Overview

The benchmark suite tests four key scenarios:
1. **Simple Text Response** - Basic "Hello, World!" text response
2. **Parameterized Routes** - Routes with URL parameters (`:name`)
3. **JSON Response** - Returning structured JSON data
4. **POST Echo** - Handling POST requests and echoing body

## Prerequisites

### Required Tools

1. **V compiler** (0.4.12+)
   ```bash
   v version
   ```

2. **wrk** - HTTP benchmarking tool
   ```bash
   # Ubuntu/Debian
   sudo apt-get install wrk

   # Or build from source
   git clone https://github.com/wg/wrk
   cd wrk
   make
   sudo cp wrk /usr/local/bin/
   ```

3. **curl** - For server health checks
   ```bash
   sudo apt-get install curl
   ```

### Varel Framework

Ensure Varel is built and available:
```bash
cd /home/ctusa/repos/varel
v -prod varel.v
```

## Directory Structure

```
benchmarks/
├── README.md              # This file
├── run_benchmarks.sh      # Main benchmark runner
├── varel/
│   ├── main.v            # Varel test application
│   └── v.mod             # Varel module definition
└── veb/
    └── main.v            # Veb test application
```

## Running Benchmarks

### Quick Start

```bash
cd /home/ctusa/repos/varel/benchmarks
./run_benchmarks.sh
```

This will:
1. Build both Varel and Veb applications with `-prod` optimization
2. Run 4 benchmark scenarios against each framework
3. Display comparative results
4. Clean up server processes

### Manual Testing

If you want to test the servers manually:

**Varel (port 8081):**
```bash
cd varel
env VMODULES=/home/ctusa/.vmodules:/home/ctusa/repos v -prod -o benchmark main.v
./benchmark &

# Test endpoints
curl http://localhost:8081/
curl http://localhost:8081/hello/world
curl http://localhost:8081/json
curl -X POST -d "test" http://localhost:8081/echo

# Stop
kill %1
```

**Veb (port 8082):**
```bash
cd veb
v -prod -o benchmark main.v
./benchmark &

# Test endpoints
curl http://localhost:8082/
curl http://localhost:8082/hello/world
curl http://localhost:8082/json
curl -X POST -d "test" http://localhost:8082/echo

# Stop
kill %1
```

## Benchmark Configuration

Default settings (can be modified in `run_benchmarks.sh`):

- **Duration:** 30 seconds per test
- **Threads:** 4
- **Connections:** 100 concurrent connections
- **Warmup:** 5 seconds (results discarded)

### Customizing Parameters

Edit `run_benchmarks.sh`:

```bash
# For lighter load
DURATION="10s"
THREADS=2
CONNECTIONS=50

# For heavier load
DURATION="60s"
THREADS=8
CONNECTIONS=500
```

## Understanding Results

### Key Metrics

**Requests/sec** - Throughput (higher is better)
- How many requests the framework can handle per second
- Most important metric for API performance

**Latency** - Response time (lower is better)
- **avg:** Average response time
- **max:** Worst-case response time
- **stdev:** Standard deviation (consistency)
- **+/- stdev:** Percentage of requests within 1 standard deviation

**Transfer/sec** - Network throughput (higher is better)
- Total data transferred per second
- Includes headers + body

### Example Output

```
Running 30s test @ http://localhost:8081/
  4 threads and 100 connections
  Thread Stats   Avg      Stdev     Max   +/- Stdev
    Latency     2.34ms    1.21ms  45.67ms   87.23%
    Req/Sec    10.55k     1.23k   12.34k    71.00%
  1264567 requests in 30.01s, 123.45MB read
Requests/sec:  42152.30
Transfer/sec:      4.11MB
```

This means:
- **42,152 requests/second** - Very high throughput
- **2.34ms average latency** - Fast response times
- **87.23% within 1 stdev** - Consistent performance

## Test Scenarios Explained

### 1. Simple Text Response (`/`)

**What it tests:** Minimal overhead - router lookup + text response

**Varel:**
```v
fn index(mut ctx http.Context) http.Response {
    return ctx.text(200, 'Hello, World!')
}
```

**Veb:**
```v
pub fn (mut app App) index() veb.Result {
    return app.text('Hello, World!')
}
```

**What to expect:**
- Highest req/sec for both frameworks
- Tests router efficiency + response building
- Minimal middleware overhead (only logger + recovery)

### 2. Parameterized Route (`/hello/:name`)

**What it tests:** URL parameter extraction + string interpolation

**Varel:**
```v
fn hello(mut ctx http.Context) http.Response {
    name := ctx.param('name')
    return ctx.text(200, 'Hello, ${name}!')
}
```

**Veb:**
```v
['/hello/:name']
pub fn (mut app App) hello(name string) veb.Result {
    return app.text('Hello, ${name}!')
}
```

**What to expect:**
- Slightly lower req/sec than simple text (parameter extraction overhead)
- Tests router parameter matching
- Shows string interpolation performance

### 3. JSON Response (`/json`)

**What it tests:** JSON encoding performance

**Varel:**
```v
fn json_response(mut ctx http.Context) http.Response {
    data := {
        'message': 'Hello, World!'
        'timestamp': '2025-10-16T00:00:00Z'
        'status': 'ok'
    }
    return ctx.json_response(200, data)
}
```

**Veb:**
```v
['/json']
pub fn (mut app App) json_response() veb.Result {
    data := {
        'message': 'Hello, World!'
        'timestamp': '2025-10-16T00:00:00Z'
        'status': 'ok'
    }
    return app.json(data)
}
```

**What to expect:**
- Lower req/sec (JSON encoding is CPU-intensive)
- Tests V's JSON encoder performance
- Important for API-heavy applications

### 4. POST Echo (`/echo`)

**What it tests:** Request body parsing + POST handling

**Varel:**
```v
fn echo(mut ctx http.Context) http.Response {
    body := ctx.req.body
    return ctx.text(200, body)
}
```

**Veb:**
```v
['/echo'; post]
pub fn (mut app App) echo() veb.Result {
    body := app.req.data
    return app.text(body)
}
```

**What to expect:**
- Tests POST request handling
- Body parsing overhead
- Write performance (echoing back)

## Interpreting Comparative Results

### Expected Performance Characteristics

**Varel:**
- **Strengths:** Radix tree routing (O(k)), flexible middleware, rich Context API
- **Overhead:** Middleware chain execution, more abstraction layers
- **Best for:** Complex applications with many routes, middleware-heavy apps

**Veb:**
- **Strengths:** Minimal abstraction, compile-time route generation, direct approach
- **Overhead:** Less flexible routing, limited middleware
- **Best for:** Simple APIs, microservices, maximum raw performance

### What "Good" Looks Like

**If Varel is within 10-20% of Veb:** ✅ Excellent
- The abstraction/flexibility is worth the slight overhead
- Routing is still very fast (radix tree working well)
- Middleware overhead is minimal

**If Varel is 20-50% slower:** ⚠️ Acceptable
- Still fast enough for most real-world applications
- Developer experience benefits may outweigh raw speed
- Identify bottlenecks for optimization

**If Varel is >50% slower:** ❌ Investigate
- Potential performance issues
- Review middleware chain
- Check for unnecessary allocations
- Profile with `v -profile`

## Performance Optimization Tips

### For Varel Applications

1. **Minimize Middleware Chain**
   - Only use middleware you need
   - Group-specific middleware is more efficient than global

2. **Use Production Build**
   - Always benchmark with `v -prod`
   - Enables optimizations

3. **Profile Hot Paths**
   ```bash
   v -profile main.v
   ```

4. **Connection Pooling**
   - For database-heavy apps
   - Reuse connections

### For Both Frameworks

1. **OS-Level Tuning**
   ```bash
   # Increase file descriptor limits
   ulimit -n 65535

   # TCP tuning for high-load
   sysctl -w net.core.somaxconn=4096
   ```

2. **Disable Unnecessary Logging**
   - Logger middleware has overhead
   - Use minimal logging in production

3. **Keep Handlers Simple**
   - Move heavy logic to background jobs
   - Cache expensive computations

## Advanced Benchmarking

### Testing with Database

Create separate benchmarks with PostgreSQL queries:

```bash
# Add database scenario
cd varel
# Edit main.v to add database routes
# Add connection pool setup
```

### Testing Middleware Impact

Compare with/without middleware:

```v
// Minimal (no middleware)
mut app := app.new('Benchmark')

// With middleware
web_app.use(middleware.logger_default())
web_app.use(middleware.recovery_default())
web_app.use(middleware.rate_limit_default())
```

### Profiling

Use V's built-in profiler:

```bash
cd varel
v -profile main.v
./main &
wrk -t4 -c100 -d30s http://localhost:8081/
# Check profile output
```

## Troubleshooting

### Server Won't Start

**Check port availability:**
```bash
lsof -i :8081
lsof -i :8082

# Kill if needed
kill -9 $(lsof -t -i :8081)
```

**Check firewall:**
```bash
sudo ufw status
sudo ufw allow 8081
sudo ufw allow 8082
```

### Build Errors

**Varel module not found:**
```bash
# Ensure VMODULES is set
export VMODULES=/home/ctusa/.vmodules:/home/ctusa/repos
cd varel
v main.v
```

**Veb errors:**
```bash
# Update V to latest
v up
cd veb
v main.v
```

### Low Performance

**Check system load:**
```bash
top
htop
```

**Check CPU frequency:**
```bash
cat /proc/cpuinfo | grep MHz
```

**Disable CPU throttling:**
```bash
# Set performance governor
sudo cpupower frequency-set -g performance
```

## Contributing

To add new benchmark scenarios:

1. Add route to both `varel/main.v` and `veb/main.v`
2. Add test section to `run_benchmarks.sh`
3. Document in this README
4. Submit PR with results

## Results Archive

Save your benchmark results:

```bash
./run_benchmarks.sh | tee results-$(date +%Y%m%d-%H%M%S).txt
```

Share results with:
- OS version
- V version
- CPU model
- RAM amount
- Date/time

Example:
```
# Benchmark Results
Date: 2025-10-16
OS: Ubuntu 24.04 LTS
V: 0.4.12
CPU: AMD Ryzen 9 5950X (16 cores)
RAM: 64GB DDR4-3600
```

## Next Steps

After running benchmarks:

1. **Analyze Results**
   - Compare req/sec across scenarios
   - Identify bottlenecks
   - Check consistency (stdev)

2. **Optimize**
   - Profile slow paths
   - Reduce allocations
   - Optimize middleware

3. **Iterate**
   - Re-run benchmarks after changes
   - Track improvements over time
   - Document optimizations

4. **Share**
   - Post results to V community
   - Help improve both frameworks
   - Contribute optimizations

## References

- **wrk documentation:** https://github.com/wg/wrk
- **Varel repository:** https://github.com/leafscale/varel
- **V language:** https://vlang.io
- **Veb documentation:** https://docs.vlang.io/veb.html

---

**Last Updated:** 2025-10-16
**Varel Version:** 0.1.3
