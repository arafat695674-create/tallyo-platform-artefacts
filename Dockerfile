# syntax=docker/dockerfile:1
# Multi-stage build: tests run in the build stage, runtime image stays minimal.
FROM python:3.12-slim AS build
WORKDIR /src
COPY app/ app/
COPY tests/ tests/
RUN python -m unittest discover -s tests -t . 

FROM python:3.12-slim AS runtime
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION} PORT=8080 PYTHONUNBUFFERED=1
RUN useradd --system --uid 10001 --no-create-home appuser
WORKDIR /srv
COPY --from=build /src/app/ app/
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=3s --retries=3 \
  CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:8080/healthz').status==200 else 1)"
CMD ["python", "-m", "app.main"]
