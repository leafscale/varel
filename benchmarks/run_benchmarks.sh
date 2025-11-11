#!/bin/bash
set -e

# Benchmark runner for Varel vs Veb comparison
# Requires: wrk (https://github.com/wg/wrk)

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
DURATION="30s"
THREADS=4
CONNECTIONS=100
WARMUP_DURATION="5s"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Varel vs Veb Performance Benchmark${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo "Configuration:"
echo "  Duration: ${DURATION}"
echo "  Threads: ${THREADS}"
echo "  Connections: ${CONNECTIONS}"
echo "  Warmup: ${WARMUP_DURATION}"
echo ""

# Check if wrk is installed
if ! command -v wrk &> /dev/null; then
    echo -e "${RED}Error: wrk is not installed${NC}"
    echo "Install with: sudo apt-get install wrk"
    echo "Or build from source: https://github.com/wg/wrk"
    exit 1
fi

# Function to build application
build_app() {
    local framework=$1
    local dir=$2

    echo -e "${YELLOW}Building ${framework}...${NC}"
    cd "${dir}"

    if [ "${framework}" = "Varel" ]; then
        env VMODULES=/home/ctusa/.vmodules:/home/ctusa/repos v -prod -o benchmark main.v
    else
        v -prod -o benchmark main.v
    fi

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ ${framework} built successfully${NC}"
    else
        echo -e "${RED}✗ ${framework} build failed${NC}"
        exit 1
    fi
    cd - > /dev/null
}

# Function to start server
start_server() {
    local framework=$1
    local dir=$2
    local port=$3

    echo -e "${YELLOW}Starting ${framework} server on port ${port}...${NC}"
    cd "${dir}"
    ./benchmark &
    local pid=$!
    echo $pid > "${framework}.pid"
    cd - > /dev/null

    # Wait for server to start
    sleep 2

    # Check if server is running
    if curl -s "http://localhost:${port}/" > /dev/null; then
        echo -e "${GREEN}✓ ${framework} server started (PID: ${pid})${NC}"
        return 0
    else
        echo -e "${RED}✗ ${framework} server failed to start${NC}"
        return 1
    fi
}

# Function to stop server
stop_server() {
    local framework=$1
    local dir=$2

    cd "${dir}"
    if [ -f "${framework}.pid" ]; then
        local pid=$(cat "${framework}.pid")
        echo -e "${YELLOW}Stopping ${framework} server (PID: ${pid})...${NC}"
        kill $pid 2>/dev/null || true
        rm "${framework}.pid"
        sleep 1
        echo -e "${GREEN}✓ ${framework} server stopped${NC}"
    fi
    cd - > /dev/null
}

# Function to run benchmark
run_benchmark() {
    local framework=$1
    local url=$2
    local test_name=$3

    echo -e "${BLUE}--- ${framework}: ${test_name} ---${NC}"

    # Warmup
    echo "Warming up..."
    wrk -t${THREADS} -c${CONNECTIONS} -d${WARMUP_DURATION} "${url}" > /dev/null 2>&1

    # Actual benchmark
    wrk -t${THREADS} -c${CONNECTIONS} -d${DURATION} "${url}"
    echo ""
}

# Function to run POST benchmark
run_post_benchmark() {
    local framework=$1
    local url=$2
    local test_name=$3

    echo -e "${BLUE}--- ${framework}: ${test_name} ---${NC}"

    # Warmup
    echo "Warming up..."
    wrk -t${THREADS} -c${CONNECTIONS} -d${WARMUP_DURATION} -s post.lua "${url}" > /dev/null 2>&1

    # Actual benchmark
    wrk -t${THREADS} -c${CONNECTIONS} -d${DURATION} -s post.lua "${url}"
    echo ""
}

# Create POST request script for wrk
cat > post.lua <<'EOF'
wrk.method = "POST"
wrk.body   = "Hello, World!"
wrk.headers["Content-Type"] = "text/plain"
EOF

# Build both applications
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Building Applications${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

build_app "Varel" "varel"
build_app "Veb" "veb"

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test 1: Simple Text Response (/)${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Start Varel
start_server "Varel" "varel" 8081
run_benchmark "Varel" "http://localhost:8081/" "Simple Text Response"
stop_server "Varel" "varel"

echo ""

# Start Veb
start_server "Veb" "veb" 8082
run_benchmark "Veb" "http://localhost:8082/" "Simple Text Response"
stop_server "Veb" "veb"

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test 2: Parameterized Route (/hello/:name)${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Start Varel
start_server "Varel" "varel" 8081
run_benchmark "Varel" "http://localhost:8081/hello/benchmark" "Parameterized Route"
stop_server "Varel" "varel"

echo ""

# Start Veb
start_server "Veb" "veb" 8082
run_benchmark "Veb" "http://localhost:8082/hello/benchmark" "Parameterized Route"
stop_server "Veb" "veb"

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test 3: JSON Response (/json)${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Start Varel
start_server "Varel" "varel" 8081
run_benchmark "Varel" "http://localhost:8081/json" "JSON Response"
stop_server "Varel" "varel"

echo ""

# Start Veb
start_server "Veb" "veb" 8082
run_benchmark "Veb" "http://localhost:8082/json" "JSON Response"
stop_server "Veb" "veb"

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test 4: POST Echo (/echo)${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Start Varel
start_server "Varel" "varel" 8081
run_post_benchmark "Varel" "http://localhost:8081/echo" "POST Echo"
stop_server "Varel" "varel"

echo ""

# Start Veb
start_server "Veb" "veb" 8082
run_post_benchmark "Veb" "http://localhost:8082/echo" "POST Echo"
stop_server "Veb" "veb"

# Cleanup
rm -f post.lua

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Benchmark Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Results saved above. Key metrics to compare:"
echo "  - Requests/sec (higher is better)"
echo "  - Latency avg/max (lower is better)"
echo "  - Transfer/sec (higher is better)"
