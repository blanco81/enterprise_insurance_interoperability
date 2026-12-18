.PHONY: up down logs ps test lint format smoke

up:
	./setup.sh

down:
	docker compose down

logs:
	docker compose logs -f --tail=100

ps:
	docker compose ps

test:
	docker compose exec api pytest -q

lint:
	docker compose exec api ruff check app tests

format:
	docker compose exec api ruff format app tests

smoke:
	bash scripts/smoke_stack.sh
