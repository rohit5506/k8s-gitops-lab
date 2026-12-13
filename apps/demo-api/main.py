import socket
from fastapi import FastAPI, HTTPException
from prometheus_fastapi_instrumentator import Instrumentator

app = FastAPI(title="demo-api", version="1.0.0")

Instrumentator().instrument(app).expose(app, endpoint="/metrics")


@app.get("/")
def root():
    return {
        "service": "demo-api",
        "status": "ok",
        "pod": socket.gethostname(),
    }


@app.get("/health")
def health():
    return {"status": "healthy"}


@app.get("/ready")
def ready():
    return {"status": "ready"}


@app.get("/simulate-error")
def simulate_error():
    raise HTTPException(status_code=500, detail="Simulated 500 error for SLO alert testing")
