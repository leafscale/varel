# Varel vs Veb Benchmark - Quick Start

## TL;DR

```bash
cd /home/ctusa/repos/varel/benchmarks
./run_benchmarks.sh
```

## Prerequisites Check

```bash
# Check if wrk is installed
which wrk || echo "Install wrk: sudo apt-get install wrk"

# Check V compiler
v version

# Check curl
which curl || echo "Install curl: sudo apt-get install curl"
```

## What Gets Tested

1. **Simple Text Response** (`/`) - "Hello, World!"
2. **Parameterized Routes** (`/hello/:name`) - URL parameter extraction
3. **JSON Response** (`/json`) - JSON encoding performance
4. **POST Echo** (`/echo`) - POST request handling

## Understanding Output

```
Requests/sec:  42152.30    ← Higher is better (throughput)
Latency avg:   2.34ms      ← Lower is better (response time)
Transfer/sec:  4.11MB      ← Higher is better (bandwidth)
```

## Ports Used

- **Varel:** 8081
- **Veb:** 8082

## Manual Testing

**Varel:**
```bash
cd varel
env VMODULES=/home/ctusa/.vmodules:/home/ctusa/repos v -prod -o benchmark main.v
./benchmark &
curl http://localhost:8081/
curl http://localhost:8081/hello/test
curl http://localhost:8081/json
kill %1
```

**Veb:**
```bash
cd veb
v -prod -o benchmark main.v
./benchmark &
curl http://localhost:8082/
curl http://localhost:8082/hello/test
curl http://localhost:8082/json
kill %1
```

## Customizing Tests

Edit `run_benchmarks.sh`:

```bash
DURATION="30s"      # Test duration
THREADS=4           # Number of threads
CONNECTIONS=100     # Concurrent connections
```

## Expected Performance

**Good Results:**
- Varel within 10-20% of Veb = Excellent
- Varel within 20-50% of Veb = Acceptable

**If Varel is >50% slower:**
- Check build flags (`-prod`)
- Profile with `v -profile`
- Check middleware overhead

## Saving Results

```bash
./run_benchmarks.sh | tee results-$(date +%Y%m%d).txt
```

## Troubleshooting

**Port already in use:**
```bash
kill -9 $(lsof -t -i :8081)
kill -9 $(lsof -t -i :8082)
```

**Build errors:**
```bash
export VMODULES=/home/ctusa/.vmodules:/home/ctusa/repos
v up
```

## Next Steps

After running benchmarks:
1. Compare requests/sec across scenarios
2. Analyze latency distribution
3. Identify optimization opportunities
4. Share results with V community

---

**Full documentation:** See [README.md](README.md)
