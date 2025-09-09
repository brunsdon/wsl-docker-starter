SHELL := /bin/bash

up:
	cd compose && docker compose up -d

down:
	cd compose && docker compose down -v

logs:
	cd compose && docker compose logs -f

ps:
	cd compose && docker compose ps

rebuild:
	cd compose && docker compose build --no-cache

clean:
	docker system prune -af

.PHONY: up down logs ps rebuild clean
