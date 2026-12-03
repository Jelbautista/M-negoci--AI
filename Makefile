# Atajos del monorepo. Requiere uv (API), PostgreSQL 16+ para pruebas de BD y Docker para `up`.
API := services/api
TEST_DATABASE_URL ?= postgresql+psycopg://postgres:postgres@localhost:5432/postgres

.PHONY: setup lint test check-docs check-schema check-diagrams check up down

setup:            ## Instala dependencias de la API
	cd $(API) && uv sync

lint:             ## Estilo, tipos y límites de arquitectura
	cd $(API) && uv run ruff check . && uv run ruff format --check . && uv run mypy && uv run lint-imports

test:             ## Pruebas de la API (incluye BD si TEST_DATABASE_URL apunta a un PostgreSQL)
	cd $(API) && TEST_DATABASE_URL=$(TEST_DATABASE_URL) uv run pytest

check-docs:       ## Documentos obligatorios y enlaces internos
	tools/check_docs.sh

check-schema:     ## Esquema borrador de Fase 0 (especificación) contra PostgreSQL
	tools/check_schema.sh

check-diagrams:   ## Renderiza los diagramas Mermaid (Node + Chromium)
	tools/check_diagrams.sh

check: lint test check-docs check-schema   ## Lo mismo que la CI, salvo diagramas

up:               ## Levanta postgres + migraciones + API en http://localhost:8000
	docker compose -f infra/docker-compose.yml up --build

down:
	docker compose -f infra/docker-compose.yml down
