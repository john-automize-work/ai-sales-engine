# ai-sales-engine

> An AI sales system built by [automize.work](https://automize.work): it finds prospects, writes call briefs with RAG, and runs a sales day through a hand-written MCP server.

**Status:** Week 1, foundations. 🚧

## What it does (target)

1. **Finds prospects**: Companies House + Google Places, screened against TPS/CTPS.
2. **Briefs every call**: scrapes the prospect's site and retrieves the most relevant case study (RAG over Postgres + pgvector).
3. **Logs and follows up**: call outcomes, qualification answers, drafted follow-up emails.
4. **Writes Opportunity Reports**: analysis-session transcript + RAG → priced recommendations.
5. **Exposes it all over MCP**: a Python (FastMCP) server, then a TypeScript one, so the whole workflow runs from Claude.

## Stack

Python · Postgres/pgvector (Supabase) · Anthropic SDK · FastMCP · TypeScript MCP SDK (later)

## Architecture

_Diagram coming in week 6._

## Design decisions

See [docs/decisions.md](docs/decisions.md): chunking, embeddings, index type, transport and auth, with the reasoning behind each.

## Setup

```bash
uv sync
cp .env.example .env   # fill in your own keys
uv run pytest
```
