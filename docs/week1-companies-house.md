# Week 1 task: Companies House importer (you write this)

**Goal:** fill the `companies` table with active East Yorkshire businesses in your four target sectors.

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

## Target SIC codes (suggested; edit if needed)

| Sector label | SIC codes |
|---|---|
| `recruitment` | 78100, 78200, 78300 |
| `accountants` | 69201, 69202, 69203 |
| `solicitors` | 69102, 69109 |
| `food_wholesale` | 46310, 46320, 46330, 46380, 46390 |

## East Yorkshire postcode filter

Keep companies whose postcode starts with **HU**, or with the district **YO15, YO16, YO25, YO42, YO43** or **DN14**.
The `location` param is fuzzy text, so run the search broad and **filter by postcode in your own code**.

## Suggested shape (the design is yours)

1. `search_companies(client, sic_codes, location, start_index) -> dict`: one API page.
2. `iter_companies(...)`: a generator that pages until no more results.
3. `is_east_yorkshire(postcode: str) -> bool`: a **pure function**, so it's easy to test.
4. `to_row(item: dict, sector: str) -> dict`: maps an API item to your table columns. Also pure.
5. `upsert(conn, row)`: `INSERT ... ON CONFLICT (company_number) DO UPDATE ...`, so it's safe to re-run.
6. A `main()` you can run with `uv run python -m ai_sales_engine.companies_house`.

## Tests to write (pytest)

- `is_east_yorkshire`: `"HU1 2AB"` → True, `"hu17 9xx"` → True (case and spacing), `"YO1 7HH"` → False (York), `"YO16 4AA"` → True, `""`/`None` → False
- `to_row`: maps fields correctly, and copes when `registered_office_address` or `postal_code` is missing
- Paging: use `respx` to fake two API pages and check you get every item and stop correctly

## Things to notice (interview material)

- **The registered office is often the accountant's address, not where the business trades.** How will you deal with that? (Hint: Google Places in week 2.)
- Companies House doesn't tell you headcount. What could stand in for "5+ staff"? (Accounts type, website, Places reviews…)
- Why is upsert-by-`company_number` better than insert?
- Why keep `is_east_yorkshire` and `to_row` pure, with no I/O?

## Done when

- [ ] `uv run pytest` passes
- [ ] The import runs end to end and the `companies` table has rows for all four sectors
- [ ] Re-running the import creates no duplicates
- [ ] Every new company has `stage = 'new'` and no TPS/CTPS check yet
- [ ] D-001 in `docs/decisions.md` is written in your own words
