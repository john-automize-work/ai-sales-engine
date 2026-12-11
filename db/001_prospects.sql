-- 001: prospects, contacts and calls.
-- Run in Supabase → SQL Editor.
-- The documents/chunks tables (pgvector) come in week 3, in 002, once you've
-- chosen an embedding model, because the vector column's size depends on it.

create table if not exists companies (
    id                 bigint generated always as identity primary key,
    company_number     text unique,               -- Companies House number (null if found only via Google)
    name               text not null,
    status             text,                      -- e.g. 'active'
    sic_codes          text[] not null default '{}',
    sector             text,                      -- plain-English description from SIC codes, for call-brief context (not a filter)
    accounts_type      text,                      -- Companies House last_accounts.type, e.g. 'micro-entity', 'small'
    size_signal        text check (size_signal in ('micro','small','larger','unknown')),
                                                  -- our best guess at size; confirmed on the call
    incorporated_on    date,
    address_line       text,
    locality           text,
    postcode           text,
    website            text,
    phone              text,
    google_place_id    text,
    -- compliance (PECR): never dial unless screened in the last 28 days and clean
    tps_ctps_checked_on date,
    tps_ctps_listed    boolean,
    do_not_contact     boolean not null default false,  -- opt-out: honour immediately, forever
    -- pipeline
    stage              text not null default 'new'
                       check (stage in ('new','to_call','called','qualified','session_booked',
                                        'report_sent','won','lost','not_a_fit')),
    source             text not null default 'companies_house',
    created_at         timestamptz not null default now(),
    updated_at         timestamptz not null default now()
);

create index if not exists companies_postcode_idx on companies (postcode);
create index if not exists companies_stage_idx    on companies (stage);
create index if not exists companies_size_idx     on companies (size_signal);

create table if not exists contacts (
    id          bigint generated always as identity primary key,
    company_id  bigint not null references companies(id) on delete cascade,
    name        text,
    role        text,                    -- e.g. 'Director' (Companies House officers are a good source)
    phone       text,
    email       text,
    is_decision_maker boolean,
    created_at  timestamptz not null default now()
);

create table if not exists calls (
    id            bigint generated always as identity primary key,
    company_id    bigint not null references companies(id) on delete cascade,
    contact_id    bigint references contacts(id) on delete set null,
    called_at     timestamptz not null default now(),
    outcome       text not null
                  check (outcome in ('no_answer','gatekeeper','voicemail','conversation',
                                     'callback','not_interested','booked','opt_out')),
    -- the four qualifiers (null = not asked yet)
    q_five_plus_staff     boolean,
    q_decision_maker      boolean,
    q_admin_pain          boolean,
    q_uses_software       boolean,
    pain_notes   text,                   -- in their words
    software     text,                   -- e.g. 'Xero, Excel, Outlook'
    next_action  text,
    next_action_on date,
    notes        text
);

create index if not exists calls_company_idx on calls (company_id);

-- keep updated_at fresh
create or replace function touch_updated_at() returns trigger as $$
begin new.updated_at = now(); return new; end;
$$ language plpgsql;

drop trigger if exists companies_touch on companies;
create trigger companies_touch before update on companies
for each row execute function touch_updated_at();
