"""HTTP-сервис телеметрии «СмартДом».

Сервис не хранит состояние между запросами, поэтому любой под обслуживает любой запрос.
Версия сервиса равна SHA коммита, из которого собран образ (аргумент сборки APP_VERSION).
Параметры оценки показаний поступают из ConfigMap, созданного OpenTofu.
"""
import logging
import os
import socket
from contextlib import asynccontextmanager

from fastapi import FastAPI, Response
from pydantic import BaseModel, Field

SERVICE_NAME = os.getenv("SERVICE_NAME", "telemetry")
APP_VERSION = os.getenv("APP_VERSION", "dev")
STU_ID = os.getenv("STU_ID", "230237")
STU_VARIANT = os.getenv("STU_VARIANT", "06")
PORT = int(os.getenv("PORT", "8086"))
POD_NAME = os.getenv("POD_NAME", socket.gethostname())
ALERT_THRESHOLD_C = float(os.getenv("ALERT_THRESHOLD_C", "30.0"))
CRITICAL_DELTA_C = 10.0

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(name)s %(message)s",
    datefmt="%Y-%m-%dT%H:%M:%S",
)
log = logging.getLogger("telemetry")

state = {"ready": False}


@asynccontextmanager
async def lifespan(_: FastAPI):
    log.info(
        "start service=%s version=%s STU_ID=%s STU_VARIANT=%s port=%d pod=%s threshold_c=%s",
        SERVICE_NAME, APP_VERSION, STU_ID, STU_VARIANT, PORT, POD_NAME, ALERT_THRESHOLD_C,
    )
    state["ready"] = True
    yield
    state["ready"] = False
    log.info("stop service=%s pod=%s, graceful shutdown complete", SERVICE_NAME, POD_NAME)


app = FastAPI(title="SmartHome telemetry", version=APP_VERSION, lifespan=lifespan)


class Reading(BaseModel):
    device_id: str = Field(min_length=1, max_length=64)
    value: float
    sensor: str = "temperature"


def severity(sensor: str, value: float) -> str:
    """Уровень отклонения: critical начинается с превышения порога более чем на 10 градусов."""
    if sensor != "temperature" or value <= ALERT_THRESHOLD_C:
        return "normal"
    return "critical" if value > ALERT_THRESHOLD_C + CRITICAL_DELTA_C else "warning"


@app.get("/health/live")
def live():
    return {"status": "alive"}


@app.get("/health/ready")
def ready(response: Response):
    if not state["ready"]:
        response.status_code = 503
        return {"status": "not ready"}
    return {"status": "ready"}


@app.get("/")
def info():
    return {
        "service": SERVICE_NAME,
        "version": APP_VERSION,
        "pod": POD_NAME,
        "student": f"{STU_ID}-v{STU_VARIANT}",
    }


@app.get("/config")
def config():
    return {"alert_threshold_c": ALERT_THRESHOLD_C, "port": PORT}


@app.post("/readings")
def evaluate_reading(reading: Reading):
    """Оценка показания датчика по порогу из ConfigMap; результат не сохраняется."""
    alert = reading.sensor == "temperature" and reading.value > ALERT_THRESHOLD_C
    log.info("POST /readings device=%s sensor=%s value=%s alert=%s",
             reading.device_id, reading.sensor, reading.value, alert)
    return {
        "device_id": reading.device_id,
        "sensor": reading.sensor,
        "value": reading.value,
        "threshold_c": ALERT_THRESHOLD_C,
        "alert": alert,
        "severity": severity(reading.sensor, reading.value),
        "version": APP_VERSION,
    }
