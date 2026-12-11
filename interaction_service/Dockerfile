FROM python:3.12-slim AS base
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Unit fixtures import all six services with mocked storage constructors.
FROM base AS tests
COPY common ./common
COPY users_service ./users_service
COPY content_service ./content_service
COPY interaction_service ./interaction_service
COPY community_service ./community_service
COPY messenger_service ./messenger_service
COPY moderation_service ./moderation_service
COPY tests/unit ./tests/unit
ENV PYTHONPATH=/app
CMD ["python", "-m", "pytest", "-c", "tests/unit/pytest.ini", "--confcutdir=tests/unit", "tests/unit", "-v"]

# The last stage is the default production image; no tests or other services.
FROM base AS runtime
COPY interaction_service ./interaction_service
COPY common ./common
CMD ["sh", "-c", "exec uvicorn interaction_service.app:app --host 0.0.0.0 --port \"${PORT:-8000}\" --no-access-log"]
