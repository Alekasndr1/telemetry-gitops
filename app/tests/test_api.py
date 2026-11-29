import pytest
from fastapi.testclient import TestClient

from telemetry.main import app


@pytest.fixture()
def client():
    with TestClient(app) as test_client:
        yield test_client


def test_probes(client):
    assert client.get("/health/live").json() == {"status": "alive"}
    assert client.get("/health/ready").status_code == 200


def test_info_contains_variant(client):
    body = client.get("/").json()
    assert body["service"] == "telemetry"
    assert body["student"] == "230237-v06"
    assert body["version"]


def test_default_port_matches_variant(client):
    assert client.get("/config").json()["port"] == 8086


@pytest.mark.parametrize(
    ("sensor", "value", "alert"),
    [
        ("temperature", 30.0, False),
        ("temperature", 30.1, True),
        ("humidity", 95.0, False),
    ],
)
def test_alert_threshold(client, sensor, value, alert):
    response = client.post("/readings", json={"device_id": "thermo-01", "sensor": sensor, "value": value})
    assert response.status_code == 200
    assert response.json()["alert"] is alert


@pytest.mark.parametrize(
    ("value", "level"),
    [(25.0, "normal"), (30.0, "normal"), (35.0, "warning"), (40.0, "warning"), (40.1, "critical")],
)
def test_severity_levels(client, value, level):
    response = client.post("/readings", json={"device_id": "thermo-01", "value": value})
    assert response.json()["severity"] == level


def test_invalid_reading_rejected(client):
    assert client.post("/readings", json={"device_id": "", "value": 1}).status_code == 422
