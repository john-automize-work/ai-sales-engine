# Week 1 task: Companies House importer (you write this)

**Goal:** fill the `companies` table with active, trading East Yorkshire businesses that are likely to have about **5–50 staff**, in any industry.

**You write:** `src/ai_sales_engine/companies_house.py` and `tests/test_companies_house.py`.
**Claude's role:** explain, answer questions, review your code. Ask "review my importer" when you have a first version.

---

## The API facts you need

- Sign up and create an **API key (REST)** at <https://developer.company-information.service.gov.uk/>. It's free.
- **Auth:** HTTP Basic, with the API key as the *username* and an empty password.
  With httpx: `httpx.Client(auth=(api_key, ""))`
- **Endpoint:** `GET https://api.company-information.service.gov.uk/advanced-search/companies`
- **Useful query params:** `sic_codes` (comma-separated), `company_status=active`, `location` (free text, e.g. `Hull`), `size` (page size), `start_index` (paging offset)
- **Rate limit:** about 600 requests per 5 minutes. That's plenty, but handle HTTP 429 anyway.
- **Each result item** includes `company_name`, `company_number`, `company_status`, `sic_codes`, `date_of_creation` and `registered_office_address` (`address_line_1`, `locality`, `postal_code`).

Check the details yourself in the API docs and with one manual request before you write code. Reading API docs is a skill interviewers test.

## Targeting by size, not industry

We're **not filtering by SIC code** (industry). The target is any business of roughly **5–50 staff**. That's harder than it sounds, and working out *how* is the real learning in this task.

**The problem:** Companies House doesn't record headcount. Searching every active company in Hull also brings back thousands of businesses you'll never call: dormant companies, one-person property companies, holding companies and residents' management companies.

**The approach is in three stages:**

1. **Search broadly.** Use `location` + `company_status=active` and **no** `sic_codes` filter.
2. **Exclude non-trading companies in your code** (a negative filter). These SIC codes are good candidates to drop:
   | SIC | Usually means |
   |---|---|
   | 99999 | Dormant company |
   | 74990 | Non-trading company |
   | 64209, 64205 | Holding companies |
   | 98000 | Residents' property management |
   | 68100, 68209, 68320 | Property buying, letting or managing (often one-person landlord companies) |

   Keep this list in **one place in your code**, so you can tune it after seeing real results.
3. **Estimate size** from the company's last accounts. Call `GET /company/{company_number}` (the company profile) and read `accounts.last_accounts.type`:
   | Accounts type | What it tells you | Keep? |
   |---|---|---|
   | `dormant` | Not trading | ❌ Drop |
   | `micro-entity` | Very small (legally at most ~10 staff). Could be 1 person or 9. | ⚠️ Keep, but check further (week 2) |
   | `small`, `total-exemption-full`, `unaudited-abridged` | Small company (legally up to ~50 staff) | ✅ Keep |
   | `medium`, `full`, `group` | Probably bigger than your target | ⚠️ Keep, but mark it as larger |

   Store the result in a new column such as `size_signal` (`micro` / `small` / `larger` / `unknown`).
   Confirm the current list of accounts types in the API docs. It's an enum, and your code should handle values it doesn't recognise.

**Size is a guess until the call.** Week 2's Google Places data (website, number of reviews) firms it up, and qualifying question 1 ("how many in the team?") confirms it. That's why the system tracks a *signal* rather than a fact.

⚠️ **This costs one extra API call per company.** If the search returns 3,000 companies, the profile lookups are 3,000 more requests, so the rate limit matters now. Think about this before you code: should you look up every company, or only those that pass the SIC exclusions first? (Hint: filter cheaply first, then do the costly lookups.)

## East Yorkshire postcode filter

Keep companies whose postcode starts with **HU**, or with the district **YO15, YO16, YO25, YO42, YO43** or **DN14**.
The `location` param is fuzzy text, so run the search broad and **filter by postcode in your own code**.

Check in the docs whether the search caps how many results it returns in total. If it does, you may need to search town by town (Hull, Beverley, Bridlington, Driffield, Goole and so on).

## Suggested shape (the design is yours)

1. `search_companies(client, location, start_index) -> dict`: one API page.
2. `iter_companies(...)`: a generator that pages until no more results.
3. `is_east_yorkshire(postcode: str) -> bool`: a **pure function**, so it's easy to test.
4. `is_excluded(sic_codes: list[str]) -> bool`: pure. True if the company only has excluded SIC codes.
5. `size_signal(accounts_type: str | None) -> str`: pure. Maps an accounts type to `micro` / `small` / `larger` / `unknown`, or returns `None` for dormant.
6. `get_profile(client, company_number) -> dict`: the extra lookup.
7. `to_row(item: dict, size: str) -> dict`: maps an API item to your table columns. Also pure.
8. `upsert(conn, row)`: `INSERT ... ON CONFLICT (company_number) DO UPDATE ...`, so it's safe to re-run.
9. A `main()` you can run with `uv run python -m ai_sales_engine.companies_house`.

## Tests to write (pytest)

- `is_east_yorkshire`: `"HU1 2AB"` → True, `"hu17 9xx"` → True (case and spacing), `"YO1 7HH"` → False (York), `"YO16 4AA"` → True, `""`/`None` → False
- `is_excluded`: `["99999"]` → True; `["68209"]` → True; `["68209", "43210"]` → **False** (it also does building work, so keep it); `[]` → decide, and write down why
- `size_signal`: every row of the table above, plus an unknown value like `"something-new"` → `unknown`, plus `None`
- `to_row`: maps fields correctly, and copes when `registered_office_address` or `postal_code` is missing
- Paging: use `respx` to fake two API pages and check you get every item and stop correctly

## Things to notice (interview material)

- **The registered office is often the accountant's address, not where the business trades.** How will you deal with that? (Hint: Google Places in week 2.)
- Companies House doesn't tell you headcount, so you **infer** size from proxies. What are the weaknesses of each proxy? (This is the same thinking as "how do you handle uncertain data in an AI system?")
- Why filter cheaply (postcode, SIC) **before** the costly per-company lookup?
- Why is upsert-by-`company_number` better than insert?
- Why keep `is_east_yorkshire` and `to_row` pure, with no I/O?

## Done when

- [ ] `uv run pytest` passes
- [ ] The import runs end to end, and the `companies` table has East Yorkshire companies, each with a `size_signal`
- [ ] You've looked at a sample of 20 and noted how many look like real 5–50-person businesses. That's your first data-quality measure.
- [ ] Re-running the import creates no duplicates
- [ ] Every new company has `stage = 'new'` and no TPS/CTPS check yet
- [ ] D-001 in `docs/decisions.md` is written in your own words
