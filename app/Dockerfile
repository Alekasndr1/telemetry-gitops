FROM python:3.12-alpine AS deps
WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM python:3.12-alpine
ARG APP_VERSION=dev
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUTF8=1 \
    APP_VERSION=${APP_VERSION} \
    PORT=8086
WORKDIR /srv
COPY --from=deps /install /usr/local
COPY telemetry/ /srv/telemetry/

LABEL org.bstu.course="RSIOT" \
      org.bstu.variant="06" \
      org.bstu.slug="230237-v06" \
      org.opencontainers.image.source="https://github.com/Alekasndr1/telemetry-gitops" \
      org.opencontainers.image.revision="${APP_VERSION}"

USER 10001:10001
EXPOSE 8086

# Форма exec: uvicorn является PID 1 и получает SIGTERM напрямую.
CMD ["python", "-m", "uvicorn", "telemetry.main:app", "--host", "0.0.0.0", "--port", "8086", "--no-access-log"]
