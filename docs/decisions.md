# Design decisions

One entry per decision: what you chose, what you rejected, and why. This is your interview crib sheet, so write it in your own words.

## Template

### D-00X: <title>
- **Date:**
- **Decision:**
- **Options considered:**
- **Why:**
- **How I'd know it was wrong:**

---

### D-001: Postgres + pgvector (Supabase) as the single database
- **Date:** 2026-12-08
- **Decision:** Prospects, calls and (from week 3) embeddings all live in one Postgres database.
- **Options considered:** Pinecone, Chroma, Qdrant, separate CRM (Pipedrive/Grist)
- **Why:** _John to write in his own words._
- **How I'd know it was wrong:** _John to write._

### D-002: Chunk size and overlap (week 3)
### D-003: Embedding model and dimensions (week 3)
### D-004: Index type, HNSW vs IVFFlat (week 4)
### D-005: MCP transport and auth (week 5)
