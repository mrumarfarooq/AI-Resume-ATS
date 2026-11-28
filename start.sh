#!/usr/bin/env bash

set -e

# Navigate to the project directory
cd "$(dirname "$0")"

# Check virtual environment
if [ ! -f .venv/bin/activate ]; then
    echo "Error: Virtual environment not found."
    exit 1
fi

source .venv/bin/activate

# Start FastAPI backend
echo "Starting ResumeATS backend..."
python -m uvicorn backend.main:app --host 127.0.0.1 --port 8000 &
BACKEND_PID=$!

# Stop backend when the script exits
cleanup() {
    echo "Stopping ResumeATS..."
    kill "$BACKEND_PID" 2>/dev/null || true
    wait "$BACKEND_PID" 2>/dev/null || true
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Wait for backend readiness
echo "Waiting for backend..."
READY=0

for ((i=1; i<=120; i++)); do
    if curl -fsS http://127.0.0.1:8000/api/v1/health >/dev/null 2>&1; then
        READY=1
        break
    fi

    if ! kill -0 "$BACKEND_PID" 2>/dev/null; then
        echo "Error: Backend failed to start."
        exit 1
    fi

    sleep 1
done

if [ "$READY" -ne 1 ]; then
    echo "Error: Backend startup timed out."
    exit 1
fi

# Start Streamlit frontend
echo "Starting ResumeATS frontend..."
echo "Open: http://localhost:8501"
python -m streamlit run frontend/streamlit_app.py \
    --server.address 127.0.0.1 \
    --server.port 8501
