-- Mipripity Mobile consolidated database schema

create extension if not exists "pgcrypto";

create table if not exists public.asset_valuation_market_baselines (
  id uuid primary key default gen_random_uuid(),
  state text not null default 'Lagos',
  area text not null,
  asset_type text not null,
  bedrooms integer,
  transaction_type text not null default 'sale',
  baseline_value numeric(16, 2) not null check (baseline_value >= 0),
  confidence text not null default 'low' check (confidence in ('low', 'medium', 'high')),
  source_name text not null,
  source_url text,
  source_observed_at date not null,
  valid_until date not null,
  sample_count integer,
  methodology_note text,
  trend_route text not null default '/market-trends',
  is_active boolean not null default true,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique (state, area, asset_type, bedrooms, transaction_type, source_observed_at)
);

create index if not exists idx_asset_valuation_baseline_lookup
  on public.asset_valuation_market_baselines(state, area, asset_type, transaction_type, is_active);

-- Published, consumer-facing trend snapshots. Keep this separate from the
create table if not exists public.market_trend_snapshots (
  id uuid primary key default gen_random_uuid(),
  state text not null,
  city text,
  area text not null,
  asset_type text not null,
  bedrooms integer,
  transaction_type text not null default 'sale',
  observed_at date not null,
  median_value numeric(16, 2) not null check (median_value >= 0),
  lower_band_value numeric(16, 2),
  upper_band_value numeric(16, 2),
  listing_count integer,
  month_on_month_change numeric(8, 4),
  quarter_on_quarter_change numeric(8, 4),
  trend_direction text not null default 'stable' check (trend_direction in ('up', 'down', 'stable', 'insufficient_data')),
  confidence text not null default 'low' check (confidence in ('low', 'medium', 'high')),
  narrative text,
  trend_route text not null default '/market-trends',
  source_snapshot jsonb not null default '[]'::jsonb,
  data_version text not null default 'lagos-seed-v1',
  is_published boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique (state, area, asset_type, bedrooms, transaction_type, observed_at)
);

create index if not exists idx_market_trend_snapshots_display
  on public.market_trend_snapshots(state, area, asset_type, transaction_type, observed_at desc)
  where is_published = true;

-- Audit each import or approved refresh. A backend worker or scheduled job
-- writes one row here before publishing the associated snapshots.
create table if not exists public.market_trend_update_runs (
  id uuid primary key default gen_random_uuid(),
  state text,
  source_name text not null,
  source_url text,
  started_at timestamptz not null default timezone('utc', now()),
  completed_at timestamptz,
  status text not null default 'running' check (status in ('running', 'completed', 'failed')),
  records_received integer not null default 0,
  records_published integer not null default 0,
  records_rejected integer not null default 0,
  notes text,
  created_by uuid references public.profiles(id)
);

create table if not exists public.asset_valuation_location_factors (
  id uuid primary key default gen_random_uuid(),
  state text not null default 'Lagos',
  area text not null,
  axis text,
  location_multiplier numeric(6, 3) not null default 1,
  access_score smallint check (access_score between 1 and 5),
  demand_score smallint check (demand_score between 1 and 5),
  infrastructure_score smallint check (infrastructure_score between 1 and 5),
  flood_risk_score smallint check (flood_risk_score between 1 and 5),
  security_score smallint check (security_score between 1 and 5),
  liquidity_score smallint check (liquidity_score between 1 and 5),
  confidence text not null default 'low' check (confidence in ('low', 'medium', 'high')),
  human_summary text,
  source_name text not null default 'Mipripity Lagos seed model',
  source_url text,
  source_observed_at date not null default current_date,
  valid_until date not null,
  is_active boolean not null default true,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique (state, area, source_observed_at)
);

create index if not exists idx_asset_valuation_location_lookup
  on public.asset_valuation_location_factors(state, area, is_active);

create table if not exists public.asset_valuation_macro_snapshots (
  id uuid primary key default gen_random_uuid(),
  state text,
  indicator text not null,
  value numeric(16, 4) not null,
  unit text not null,
  period_label text not null,
  source_name text not null,
  source_url text,
  observed_at date not null,
  valid_until date not null,
  modelling_note text,
  confidence text not null default 'low' check (confidence in ('low', 'medium', 'high')),
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_asset_valuation_macro_latest
  on public.asset_valuation_macro_snapshots(indicator, observed_at desc);

create table if not exists public.asset_valuation_runs (
  id uuid primary key default gen_random_uuid(),
  asset_id uuid not null references public.asset_registry(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  engine_version text not null,
  estimate_low numeric(16, 2) not null,
  estimate_mid numeric(16, 2) not null,
  estimate_high numeric(16, 2) not null,
  confidence text not null check (confidence in ('low', 'medium', 'high')),
  inputs jsonb not null default '{}'::jsonb,
  factors jsonb not null default '{}'::jsonb,
  reasons jsonb not null default '[]'::jsonb,
  summary_note text not null,
  source_snapshot jsonb not null default '[]'::jsonb,
  calculated_at timestamptz not null default timezone('utc', now()),
  expires_at timestamptz not null
);

create index if not exists idx_asset_valuation_runs_asset
  on public.asset_valuation_runs(asset_id, calculated_at desc);

alter table public.asset_registry
  add column if not exists state text not null default 'Lagos',
  add column if not exists city text,
  add column if not exists asset_condition text,
  add column if not exists title_status text,
  add column if not exists valuation_low numeric(16, 2),
  add column if not exists valuation_high numeric(16, 2),
  add column if not exists valuation_confidence text check (valuation_confidence in ('low', 'medium', 'high')),
  add column if not exists valuation_summary text,
  add column if not exists valuation_reasons jsonb not null default '[]'::jsonb,
  add column if not exists valuation_inputs jsonb not null default '{}'::jsonb,
  add column if not exists valuation_source_snapshot jsonb not null default '[]'::jsonb,
  add column if not exists valuation_engine_version text,
  add column if not exists valuation_as_of timestamptz,
  add column if not exists valuation_expires_at timestamptz,
  add column if not exists property_metadata jsonb not null default '{}'::jsonb;

create index if not exists idx_asset_registry_market_location
  on public.asset_registry(state, city);

alter table public.asset_valuation_market_baselines
  add column if not exists trend_route text not null default '/market-trends';

alter table public.asset_valuation_market_baselines enable row level security;
alter table public.market_trend_snapshots enable row level security;
alter table public.market_trend_update_runs enable row level security;
alter table public.asset_valuation_location_factors enable row level security;
alter table public.asset_valuation_macro_snapshots enable row level security;
alter table public.asset_valuation_runs enable row level security;

drop policy if exists "Active valuation baselines are readable" on public.asset_valuation_market_baselines;
create policy "Active valuation baselines are readable"
  on public.asset_valuation_market_baselines for select using (is_active = true);

drop policy if exists "Published market trends are readable" on public.market_trend_snapshots;
create policy "Published market trends are readable"
  on public.market_trend_snapshots for select using (is_published = true);

drop policy if exists "Active valuation location factors are readable" on public.asset_valuation_location_factors;
create policy "Active valuation location factors are readable"
  on public.asset_valuation_location_factors for select using (is_active = true);

drop policy if exists "Current valuation macro snapshots are readable" on public.asset_valuation_macro_snapshots;
create policy "Current valuation macro snapshots are readable"
  on public.asset_valuation_macro_snapshots for select using (valid_until >= current_date);

drop policy if exists "Users can view own valuation runs" on public.asset_valuation_runs;
create policy "Users can view own valuation runs"
  on public.asset_valuation_runs for select using (auth.uid() = user_id);

drop policy if exists "Users can create own valuation runs" on public.asset_valuation_runs;
create policy "Users can create own valuation runs"
  on public.asset_valuation_runs for insert with check (auth.uid() = user_id);

-- First-pass Lagos seed. Values are means from the supplied listing-derived
insert into public.asset_valuation_market_baselines
  (state, area, asset_type, bedrooms, transaction_type, baseline_value, confidence, source_name, source_url, source_observed_at, valid_until, sample_count, methodology_note)
values
   -- ISLAND / PRIME ISLAND 2-BED APARTMENT SALE BASELINES
  ('Lagos','Banana Island','Apartment',2,'sale',650000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Ultra-luxury market; waterfront, service charge, title, building quality and furnishing can create extreme outliers.'),
  ('Lagos','Oniru','Apartment',2,'sale',320000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Prime island submarket close to VI and Lekki Phase 1; drainage and street quality matter.'),
  ('Lagos','Lekki Phase 1','Apartment',2,'sale',330000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Premium Lekki market; estate quality, road access, drainage and finishing quality should adjust range.'),
  ('Lagos','Chevron','Apartment',2,'sale',250000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Strong upper-middle Lekki demand; compare estate access, building age and service quality.'),
  ('Lagos','Osapa London','Apartment',2,'sale',240000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Active residential market; drainage and exact street can materially shift valuation.'),
  ('Lagos','Agungi','Apartment',2,'sale',220000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Popular Lekki corridor; property age, road condition and title confidence should adjust estimate.'),
  ('Lagos','Ikate','Apartment',2,'sale',245000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Demand supported by proximity to Lekki Phase 1; estate quality and drainage matter.'),
  ('Lagos','Elegushi','Apartment',2,'sale',210000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Lifestyle corridor demand; use wider range where access road or drainage is weak.'),
  ('Lagos','Jakande Lekki','Apartment',2,'sale',170000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable Lekki submarket; apply stronger deductions for flooding, old building stock or poor access.'),

  -- ISLAND-PERIPHERY / LEKKI-AJAH CORRIDOR
  ('Lagos','VGC','Apartment',2,'sale',230000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Established gated community; estate management, security and building age affect value.'),
  ('Lagos','Orchid Road','Apartment',2,'sale',170000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Fast-growing corridor; road quality, drainage and estate credibility should adjust range.'),
  ('Lagos','Sangotedo','Apartment',2,'sale',125000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Growth corridor with mixed estate quality; traffic and flood exposure reduce certainty.'),
  ('Lagos','Abraham Adesanya','Apartment',2,'sale',120000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Middle-income Ajah-side market; estate quality, road network and title clarity matter.'),
  ('Lagos','Badore','Apartment',2,'sale',105000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable Ajah-side market; proximity to expressway, access and drainage are key.'),
  ('Lagos','Ogombo','Apartment',2,'sale',95000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Emerging residential market; title verification and road access should widen the range.'),
  ('Lagos','Awoyaya','Apartment',2,'sale',85000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable growth market; liquidity weaker than Lekki and central Ajah.'),
  ('Lagos','Lakowe','Apartment',2,'sale',80000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Longer-term growth area; estate credibility, delivery timeline and access matter.'),
  ('Lagos','Ibeju Lekki','Apartment',2,'sale',85000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Future-growth market; avoid hype-driven overvaluation without verified title and access.'),
  ('Lagos','Epe','Apartment',2,'sale',65000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Long-term growth market with weaker near-term liquidity; use a broad range.'),

  -- IKEJA / CENTRAL MAINLAND
  ('Lagos','GRA Ikeja','Apartment',2,'sale',220000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Premium mainland enclave; redevelopment potential and plot size can affect price.'),
  ('Lagos','Opebi','Apartment',2,'sale',145000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Strong central mainland demand; commercial proximity and building age affect value.'),
  ('Lagos','Allen Avenue','Apartment',2,'sale',140000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Mixed-use Ikeja corridor; parking, commercial pressure and property condition matter.'),
  ('Lagos','Alausa','Apartment',2,'sale',150000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Government and office proximity support demand; exact street and use type matter.'),
  ('Lagos','Ogba','Apartment',2,'sale',95000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Busy residential and commercial mainland market; access and building age should adjust estimate.'),
  ('Lagos','Agege','Apartment',2,'sale',65000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Dense affordability-led market; street quality, title and property condition drive value.'),
  ('Lagos','Dopemu','Apartment',2,'sale',58000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Price-sensitive mainland area; limited comparable depth means wider app range.'),
  ('Lagos','Ojodu Berger','Apartment',2,'sale',85000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Commuter gateway market; exact boundary, traffic and road access affect value.'),
  ('Lagos','Omole Phase 1','Apartment',2,'sale',145000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Established estate market; phase, management quality and property age matter.'),
  ('Lagos','Omole Phase 2','Apartment',2,'sale',130000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Stable estate demand; road access and house condition can materially affect value.'),
  ('Lagos','Isheri North','Apartment',2,'sale',115000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Estate-driven market near Lagos/Ogun boundary; access and title should be checked.'),

  -- KETU / OJOTA / GBAGADA / MARYLAND AXIS
  ('Lagos','Ojota','Apartment',2,'sale',85000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Transport-linked mainland location; commercial exposure and building condition affect value.'),
  ('Lagos','Ketu','Apartment',2,'sale',75000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Central commuter market; density, parking and building age should influence estimate.'),
  ('Lagos','Mile 12','Apartment',2,'sale',52000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Commercial density and congestion reduce residential certainty; use conservative ranges.'),
  ('Lagos','Gbagada','Apartment',2,'sale',120000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Central mainland demand supported by access links; estate quality and building age matter.'),
  ('Lagos','Anthony Village','Apartment',2,'sale',130000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Stable central mainland location; renovated units and old stock should be valued differently.'),
  ('Lagos','Mende Maryland','Apartment',2,'sale',125000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Good access to Maryland and Ikeja axis; street quality and property age affect value.'),
  ('Lagos','Palmgrove','Apartment',2,'sale',95000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Central mainland corridor; commercial pressure and building condition affect price.'),
  ('Lagos','Ilupeju','Apartment',2,'sale',130000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Established residential and industrial corridor; use type and road exposure can change value.'),

  -- OSHODI / ISOLO / AIRPORT AXIS
  ('Lagos','Oshodi','Apartment',2,'sale',60000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'High-connectivity but congested market; commercial suitability may outperform residential comfort.'),
  ('Lagos','Isolo','Apartment',2,'sale',70000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Industrial and residential demand; access road, title and property use should guide valuation.'),
  ('Lagos','Ajao Estate','Apartment',2,'sale',85000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Airport-side estate market; aircraft noise, security and estate condition affect value.'),
  ('Lagos','Ejigbo','Apartment',2,'sale',50000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable mainland market; wider valuation range recommended due to mixed data quality.'),

  -- YABA / SURULERE / CORE MAINLAND
  ('Lagos','Yaba Mainland','Apartment',2,'sale',115000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Professional and student rental demand support value; inspect title and building age.'),
  ('Lagos','Sabo Yaba','Apartment',2,'sale',120000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'High rental demand around education and tech corridors; parking and building age matter.'),
  ('Lagos','Akoka','Apartment',2,'sale',85000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Student and professional demand support rent; proximity to institutions affects value.'),
  ('Lagos','Bariga','Apartment',2,'sale',45000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Dense rental market; exact street, title and building age should widen estimate.'),
  ('Lagos','Fadeyi','Apartment',2,'sale',65000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Transit-supported mainland location; congestion and building condition affect residential value.'),
  ('Lagos','Mushin','Apartment',2,'sale',42000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Dense affordability market; commercial use may influence value more than residential comfort.'),

  -- APAPA / AMUWO / WESTERN LAGOS
  ('Lagos','Apapa','Apartment',2,'sale',90000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Port-linked market; traffic, commercial suitability and access constraints affect value.'),
  ('Lagos','Apapa GRA','Apartment',2,'sale',120000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Premium pocket within Apapa; port traffic and old building stock should be adjusted carefully.'),
  ('Lagos','Festac Town','Apartment',2,'sale',80000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Established planned estate; block location, property age and renovation level matter.'),
  ('Lagos','Amuwo Odofin','Apartment',2,'sale',85000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Residential and logistics-linked demand; flood exposure and road access should be reviewed.'),
  ('Lagos','Satellite Town','Apartment',2,'sale',55000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable western corridor; access, title clarity and condition should widen range.'),
  ('Lagos','Mile 2','Apartment',2,'sale',60000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Transport and logistics corridor; congestion and commercial pressure affect residential estimates.'),
  ('Lagos','Ojo','Apartment',2,'sale',42000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Price-sensitive market with mixed infrastructure; use broad confidence bands.'),
  ('Lagos','Alaba','Apartment',2,'sale',50000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Commercial demand may lift land value; residential estimates should account for congestion.'),
  ('Lagos','Okokomaiko','Apartment',2,'sale',35000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Outer mainland affordability market; lower liquidity and data quality require wider range.'),
  ('Lagos','Badagry','Apartment',2,'sale',32000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Long-term corridor; tourism and infrastructure delivery affect future appreciation more than current liquidity.'),

  -- ALIMOSHO / IKOTUN / IKORODU AXIS
  ('Lagos','Egbeda','Apartment',2,'sale',55000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordability-led residential market; access roads and title clarity strongly affect value.'),
  ('Lagos','Idimu','Apartment',2,'sale',48000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Price-sensitive market; exact street, title and building condition should widen range.'),
  ('Lagos','Iyana Ipaja','Apartment',2,'sale',46000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Commuter-driven demand; road access and distance from major bus routes influence value.'),
  ('Lagos','Abule Egba','Apartment',2,'sale',55000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable mainland corridor with commuter demand; property condition and access are key.'),
  ('Lagos','Command Ipaja','Apartment',2,'sale',50000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Residential affordability market; estate security and road access affect buyer confidence.'),
  ('Lagos','Ayobo','Apartment',2,'sale',38000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Outer residential market; liquidity is weaker and valuation range should be broad.'),
  ('Lagos','Igando','Apartment',2,'sale',40000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable family housing market; title and access road quality are major valuation factors.'),
  ('Lagos','Ikorodu','Apartment',2,'sale',42000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Large affordable market; distance, traffic, title and estate quality strongly affect value.'),
  ('Lagos','Ogudu','Apartment',2,'sale',115000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Strong central mainland residential market; estate quality and proximity to expressway matter.'),
  ('Lagos','Alapere','Apartment',2,'sale',65000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Affordable central mainland market; exact street and property condition drive pricing.'),

  -- RENT BASELINES: 2-BED APARTMENT, ANNUAL RENT
  ('Lagos','Ikoyi','Apartment',2,'rent',22000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; service charge, furnishing and estate quality can materially change rent.'),
  ('Lagos','Victoria Island (VI)','Apartment',2,'rent',20000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed for prime mixed-use market; furnished units can exceed this baseline.'),
  ('Lagos','Lekki Phase 1','Apartment',2,'rent',15000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; estate quality, drainage and serviced apartment status affect pricing.'),
  ('Lagos','Lekki','Apartment',2,'rent',11000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed for broader Lekki; apply location and condition adjustment.'),
  ('Lagos','Ajah','Apartment',2,'rent',5000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; access road, estate quality and flood exposure should adjust range.'),
  ('Lagos','Ikeja','Apartment',2,'rent',8500000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed for central mainland demand; GRA and Opebi may be higher.'),
  ('Lagos','Maryland','Apartment',2,'rent',7500000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; central mainland access supports demand.'),
  ('Lagos','Yaba','Apartment',2,'rent',6500000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; student and professional demand support rental value.'),
  ('Lagos','Surulere','Apartment',2,'rent',5500000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; old stock and renovated units should be treated separately.'),
  ('Lagos','Gbagada','Apartment',2,'rent',6000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; access and estate quality influence rent.'),
  ('Lagos','Alimosho','Apartment',2,'rent',3000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed for affordability-led market; use broad range by exact street.'),
  ('Lagos','Ikorodu','Apartment',2,'rent',2500000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; estate quality and commuting distance affect rent.'),
  ('Lagos','Badagry','Apartment',2,'rent',1800000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Annual rent seed; data depth is weaker, so return wider range.'),

  -- BROAD HOUSE SALE BASELINES
  ('Lagos','Ikoyi','House',null,'sale',1300000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; plot size, waterfront, title, redevelopment value and building age are decisive.'),
  ('Lagos','Victoria Island (VI)','House',null,'sale',1100000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline for prime mixed-use market; commercial suitability may lift value.'),
  ('Lagos','Lekki Phase 1','House',null,'sale',850000000,'high','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; estate street, title and finishing quality should drive range.'),
  ('Lagos','Chevron','House',null,'sale',650000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; estate security, building age and access road are important.'),
  ('Lagos','VGC','House',null,'sale',620000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline for gated community; estate management and property age matter.'),
  ('Lagos','Ajah','House',null,'sale',260000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; flood exposure, access road and title should adjust range.'),
  ('Lagos','Ikeja','House',null,'sale',420000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; GRA, Opebi and Allen vary widely by plot and use.'),
  ('Lagos','GRA Ikeja','House',null,'sale',700000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Premium mainland house market; redevelopment value can be higher than building value.'),
  ('Lagos','Magodo','House',null,'sale',350000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Estate phase, road access, title and property age can materially change value.'),
  ('Lagos','Omole Phase 1','House',null,'sale',380000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Established estate house market; phase and property condition should adjust estimate.'),
  ('Lagos','Surulere','House',null,'sale',250000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad central mainland house baseline; old building stock and redevelopment potential matter.'),
  ('Lagos','Yaba','House',null,'sale',280000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; student/professional demand and redevelopment potential affect value.'),
  ('Lagos','Gbagada','House',null,'sale',300000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; central access and estate quality affect value.'),
  ('Lagos','Festac Town','House',null,'sale',180000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; block location, renovation level and title matter.'),
  ('Lagos','Alimosho','House',null,'sale',120000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline for affordability market; title and access are key.'),
  ('Lagos','Ikorodu','House',null,'sale',90000000,'medium','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; estate quality, distance and title strongly affect value.'),
  ('Lagos','Badagry','House',null,'sale',65000000,'low','Derived Lagos seed baseline','internal_seed_from_location_factor','2026-06-23','2026-07-31',null,'Broad house baseline; current liquidity is weaker, so use wide confidence range.')
on conflict (state, area, asset_type, bedrooms, transaction_type, source_observed_at) do update set
  baseline_value = excluded.baseline_value,
  confidence = excluded.confidence,
  source_url = excluded.source_url,
  valid_until = excluded.valid_until,
  sample_count = excluded.sample_count,
  methodology_note = excluded.methodology_note,
  updated_at = timezone('utc', now());

-- Stable in-app links. These are resolved by Mipripity's /market-trends
-- route and open the relevant state/area section without exposing a source URL.
update public.asset_valuation_market_baselines
set trend_route = '/market-trends?state=' || replace(state, ' ', '%20') ||
  '&area=' || replace(replace(replace(replace(area, ' ', '%20'), '(', '%28'), ')', '%29'), '&', '%26') ||
  '&asset_type=' || replace(asset_type, ' ', '%20') ||
  '&transaction_type=' || transaction_type
where trend_route = '/market-trends' or trend_route is null;

-- Seed the public trend feed from the approved workbook-derived baseline data.
-- Future refresh jobs should write new observed_at rows here, calculate median
-- and percentile bands, then set is_published only after quality review.
insert into public.market_trend_snapshots
  (state, city, area, asset_type, bedrooms, transaction_type, observed_at, median_value, lower_band_value, upper_band_value, listing_count, trend_direction, confidence, narrative, trend_route, source_snapshot, data_version, is_published)
select
  state,
  'Lagos',
  area,
  asset_type,
  bedrooms,
  transaction_type,
  source_observed_at,
  baseline_value,
  round(baseline_value * 0.78, 2),
  round(baseline_value * 1.22, 2),
  sample_count,
  'insufficient_data',
  confidence,
  methodology_note,
  trend_route,
  jsonb_build_array(jsonb_build_object(
    'name', source_name,
    'url', source_url,
    'observed_at', source_observed_at
  )),
  'lagos-seed-v1',
  true
from public.asset_valuation_market_baselines
where is_active = true
on conflict (state, area, asset_type, bedrooms, transaction_type, observed_at) do update set
  median_value = excluded.median_value,
  lower_band_value = excluded.lower_band_value,
  upper_band_value = excluded.upper_band_value,
  listing_count = excluded.listing_count,
  confidence = excluded.confidence,
  narrative = excluded.narrative,
  trend_route = excluded.trend_route,
  source_snapshot = excluded.source_snapshot,
  data_version = excluded.data_version,
  is_published = excluded.is_published,
  updated_at = timezone('utc', now());

insert into public.asset_valuation_location_factors
  (state, area, axis, location_multiplier, access_score, demand_score, infrastructure_score, flood_risk_score, security_score, liquidity_score, confidence, human_summary, valid_until)
values
  ('Lagos','Banana Island','Island',2.20,5,5,5,2,5,5,'high','Ultra-luxury enclave; valuation depends strongly on waterfront position, plot size, title and finishing quality.','2026-09-30'),
  ('Lagos','Oniru','Island',1.55,4,5,4,3,4,5,'high','Prime island market close to VI and Lekki Phase 1; estate quality and drainage affect pricing.','2026-09-30'),
  ('Lagos','Lekki Phase 1','Island',1.50,4,5,5,4,4,5,'high','Premium mixed residential and commercial market; drainage, estate street and finishing quality are decisive.','2026-09-30'),
  ('Lagos','Chevron','Island',1.35,4,5,4,3,4,5,'high','Strong upper-middle demand; estate access, road condition and building age affect resale value.','2026-09-30'),
  ('Lagos','Osapa London','Island',1.30,4,5,4,4,4,5,'medium','Popular Lekki corridor with strong demand; flooding and street access should be reviewed carefully.','2026-09-30'),
  ('Lagos','Agungi','Island',1.18,3,5,4,4,3,4,'medium','Active residential market; exact estate, drainage and road quality can shift value materially.','2026-09-30'),
  ('Lagos','Ikate','Island',1.28,4,5,4,4,4,5,'high','Strong demand near Lekki Phase 1; valuation varies by estate quality and proximity to major roads.','2026-09-30'),
  ('Lagos','Elegushi','Island',1.15,3,4,4,4,3,4,'medium','Demand supported by Lekki lifestyle corridor; inspect drainage, access roads and title quality.','2026-09-30'),
  ('Lagos','Jakande Lekki','Island',1.05,3,4,3,4,3,4,'medium','Affordable Lekki submarket; road access, flooding and building condition should carry extra weight.','2026-09-30'),
  ('Lagos','VGC','Island-periphery',1.30,4,4,4,3,5,5,'high','Established gated community; estate management, plot position and property age affect premium.','2026-09-30'),
  ('Lagos','Orchid Road','Island-periphery',1.05,3,5,3,4,3,4,'medium','Fast-growing corridor; access road quality, drainage and estate credibility strongly affect value.','2026-09-30'),
  ('Lagos','Sangotedo','Island-periphery',0.90,3,4,3,4,3,4,'medium','Growth market supported by retail and residential expansion; traffic and flood risk reduce certainty.','2026-09-30'),
  ('Lagos','Abraham Adesanya','Island-periphery',0.88,3,4,3,4,3,4,'medium','Middle-income island-edge location; estate quality, road network and title clarity are important.','2026-09-30'),
  ('Lagos','Badore','Island-periphery',0.80,3,4,3,4,3,3,'medium','Affordable Ajah-side market; access, drainage and distance from expressway affect valuation.','2026-09-30'),
  ('Lagos','Ogombo','Island-periphery',0.75,2,4,2,4,3,3,'low','Emerging residential area; title verification, road access and development timeline should widen valuation range.','2026-09-30'),
  ('Lagos','Awoyaya','Island-periphery',0.68,2,4,2,4,3,3,'medium','Affordable growth corridor; liquidity is weaker than central Lekki and Ajah.','2026-09-30'),
  ('Lagos','Lakowe','Island-periphery',0.65,2,3,2,3,3,3,'low','Longer-term growth market; estate credibility and accessibility should be heavily weighted.','2026-09-30'),

('Lagos','GRA Ikeja','Mainland',1.25,5,4,5,2,5,5,'high','Premium mainland enclave; large plots, old houses and redevelopment potential can create wide valuation gaps.','2026-09-30'),
  ('Lagos','Opebi','Mainland',1.00,5,4,4,2,4,4,'medium','Strong central mainland market; commercial proximity and building age affect value.','2026-09-30'),
  ('Lagos','Allen Avenue','Mainland',0.98,5,4,4,2,4,4,'medium','Mixed-use Ikeja corridor; commercial pressure, parking and property condition influence value.','2026-09-30'),
  ('Lagos','Alausa','Mainland',1.05,5,4,4,2,4,5,'medium','Government and office proximity support demand; exact street and use type matter.','2026-09-30'),
  ('Lagos','Ogba','Mainland',0.82,4,4,3,3,3,4,'medium','Busy mainland residential and commercial market; access and building age should adjust estimate.','2026-09-30'),
  ('Lagos','Agege','Mainland',0.58,4,4,3,3,3,3,'medium','Dense affordability-led market; street quality, title and property condition drive pricing.','2026-09-30'),
  ('Lagos','Dopemu','Mainland',0.55,4,3,3,3,3,3,'low','Price-sensitive mainland location; use wider range where verified listing data is limited.','2026-09-30'),
  ('Lagos','Ojodu Berger','Mainland',0.72,4,4,3,3,3,4,'medium','Gateway mainland market with strong commuter demand; road access and exact boundary affect value.','2026-09-30'),
  ('Lagos','Omole Phase 1','Mainland',1.00,4,4,4,2,4,5,'medium','Established estate market; phase, property age and estate management affect premium.','2026-09-30'),
  ('Lagos','Omole Phase 2','Mainland',0.92,4,4,4,2,4,5,'medium','Stable estate demand; road access and house condition can materially change value.','2026-09-30'),
  ('Lagos','Isheri North','Mainland',0.85,3,4,3,3,4,4,'medium','Estate-driven market near Lagos/Ogun boundary; title, estate services and access are key.','2026-09-30'),
  ('Lagos','Ojota','Mainland',0.70,5,4,3,2,3,4,'medium','Transport-linked mainland location; commercial exposure and building condition affect value.','2026-09-30'),
  ('Lagos','Ketu','Mainland',0.62,5,4,3,2,3,3,'medium','Central commuter market; density, parking and building age should influence estimate.','2026-09-30'),
  ('Lagos','Mile 12','Mainland',0.50,4,3,2,3,2,3,'low','Commercial density and congestion reduce residential certainty; use conservative ranges.','2026-09-30'),

  ('Lagos','Gbagada','Mainland',0.85,5,4,4,2,4,4,'medium','Central mainland demand supported by access links; estate quality and building age matter.','2026-09-30'),
  ('Lagos','Anthony Village','Mainland',0.90,5,4,4,2,4,4,'medium','Stable central mainland location; old stock versus renovated units should be treated differently.','2026-09-30'),
  ('Lagos','Mende Maryland','Mainland',0.88,5,4,4,2,4,4,'medium','Good access to Maryland and Ikeja axis; street quality and property age affect value.','2026-09-30'),
  ('Lagos','Palmgrove','Mainland',0.78,5,4,3,2,3,4,'medium','Central mainland corridor; commercial pressure and building condition affect pricing.','2026-09-30'),
  ('Lagos','Ilupeju','Mainland',0.90,5,4,4,2,4,4,'medium','Established residential and industrial corridor; use type and road exposure can change valuation.','2026-09-30'),
  ('Lagos','Oshodi','Mainland',0.55,5,4,3,3,2,3,'medium','High-connectivity but congested market; commercial suitability may outperform residential comfort.','2026-09-30'),
  ('Lagos','Isolo','Mainland',0.62,4,4,3,3,3,3,'medium','Industrial and residential demand; access road, title and property use should guide valuation.','2026-09-30'),
  ('Lagos','Ajao Estate','Mainland',0.72,4,4,3,3,3,4,'medium','Airport-side estate market; aircraft noise, security and estate condition affect value.','2026-09-30'),
  ('Lagos','Ejigbo','Mainland',0.48,3,3,2,3,3,3,'low','Affordable mainland market; wider valuation range recommended due to mixed data quality.','2026-09-30'),

  ('Lagos','Apapa','Mainland',0.78,4,3,3,3,3,4,'medium','Port-linked market; traffic, commercial suitability and access constraints materially affect value.','2026-09-30'),
  ('Lagos','Apapa GRA','Mainland',0.95,4,3,3,3,4,5,'medium','Premium pocket within Apapa; port traffic and old building stock should be adjusted carefully.','2026-09-30'),
  ('Lagos','Yaba Mainland','Mainland',0.82,5,5,4,2,3,4,'medium','Strong professional and student rental demand; inspect title and building age.','2026-09-30'),
  ('Lagos','Sabo Yaba','Mainland',0.85,5,5,4,2,3,4,'medium','High rental demand around education and tech corridors; parking and building age affect value.','2026-09-30'),
  ('Lagos','Akoka','Mainland',0.72,4,5,3,2,3,4,'medium','Student and professional demand supports rent; unit condition and proximity to institutions matter.','2026-09-30'),
  ('Lagos','Bariga','Mainland',0.48,4,4,2,3,2,3,'low','Dense rental market; exact street, building age and title certainty should widen estimate range.','2026-09-30'),
  ('Lagos','Fadeyi','Mainland',0.58,5,4,3,2,3,3,'medium','Transit-supported mainland location; building condition and congestion affect residential value.','2026-09-30'),
  ('Lagos','Mushin','Mainland',0.45,4,4,2,3,2,3,'low','Dense affordability market; commercial use may influence value more than residential comfort.','2026-09-30'),

  ('Lagos','Festac Town','Mainland',0.70,4,4,3,3,3,4,'medium','Established planned estate; block location, property age and renovation level matter.','2026-09-30'),
  ('Lagos','Amuwo Odofin','Mainland',0.72,4,4,3,3,3,4,'medium','Residential and logistics-linked demand; flood exposure and road access should be reviewed.','2026-09-30'),
  ('Lagos','Satellite Town','Mainland',0.52,3,3,2,3,3,3,'low','Affordable western corridor; access, title clarity and condition should widen valuation range.','2026-09-30'),
  ('Lagos','Mile 2','Mainland',0.55,4,3,3,3,2,3,'low','Transport and logistics corridor; congestion and commercial pressure affect residential estimates.','2026-09-30'),
  ('Lagos','Ojo','Mainland',0.42,3,3,2,3,2,3,'low','Price-sensitive market with mixed infrastructure; use broad confidence bands.','2026-09-30'),
  ('Lagos','Alaba','Mainland',0.48,3,4,2,3,2,3,'medium','Commercial demand may lift land value; residential estimates should account for congestion.','2026-09-30'),
  ('Lagos','Okokomaiko','Mainland',0.38,3,3,2,3,2,2,'low','Outer mainland affordability market; lower liquidity and data quality require wider range.','2026-09-30'),
  ('Lagos','Badagry','Mainland-periphery',0.35,2,3,2,3,3,2,'low','Long-term corridor; tourism, access and infrastructure delivery affect future appreciation more than current liquidity.','2026-09-30'),

  ('Lagos','Egbeda','Mainland',0.50,3,4,2,3,3,3,'medium','Affordability-led residential market; access roads and title clarity strongly affect value.','2026-09-30'),
  ('Lagos','Idimu','Mainland',0.45,3,3,2,3,3,3,'low','Price-sensitive market; exact street, title and building condition should widen valuation range.','2026-09-30'),
  ('Lagos','Iyana Ipaja','Mainland',0.43,3,4,2,3,3,3,'medium','Commuter-driven demand; road access and distance from major bus routes influence value.','2026-09-30'),
  ('Lagos','Abule Egba','Mainland',0.50,3,4,3,3,3,3,'medium','Affordable mainland corridor with good commuter demand; property condition and access are key.','2026-09-30'),
  ('Lagos','Command Ipaja','Mainland',0.48,3,4,2,3,3,3,'medium','Residential affordability market; estate security and road access affect buyer confidence.','2026-09-30'),
  ('Lagos','Ayobo','Mainland',0.38,2,3,2,3,3,2,'low','Outer residential market; liquidity is weaker and valuation range should be broad.','2026-09-30'),
  ('Lagos','Igando','Mainland',0.40,3,3,2,3,3,2,'low','Affordable family housing market; title and access road quality are major valuation factors.','2026-09-30'),
  ('Lagos','Ikorodu','Mainland-periphery',0.42,3,4,2,3,3,3,'medium','Large affordable market; distance, traffic, title and estate quality strongly affect value.','2026-09-30'),
  ('Lagos','Ogudu','Mainland',0.82,5,4,4,2,4,4,'medium','Strong central mainland residential market; estate quality and proximity to expressway matter.','2026-09-30'),
  ('Lagos','Alapere','Mainland',0.60,4,4,3,3,3,3,'medium','Affordable central mainland market; exact street and property condition drive pricing.','2026-09-30')
on conflict (state, area, source_observed_at) do update set
  location_multiplier = excluded.location_multiplier,
  access_score = excluded.access_score,
  demand_score = excluded.demand_score,
  infrastructure_score = excluded.infrastructure_score,
  flood_risk_score = excluded.flood_risk_score,
  security_score = excluded.security_score,
  liquidity_score = excluded.liquidity_score,
  confidence = excluded.confidence,
  human_summary = excluded.human_summary,
  valid_until = excluded.valid_until,
  updated_at = timezone('utc', now());

insert into public.asset_valuation_macro_snapshots
  (state, indicator, value, unit, period_label, source_name, source_url, observed_at, valid_until, modelling_note, confidence)
values
  ('Nigeria','Headline inflation',15.93,'percent','May 2026','TVC News summarising NBS CPI','https://www.tvcnews.tv/nigerias-inflation-rises-to-15-93-in-may-nbs/','2026-05-31','2026-07-31','Context only; do not add full inflation to property values.','medium'),
  ('Nigeria','Housing and utilities CPI',143.50,'index points','May 2026','Trading Economics / NBS','https://tradingeconomics.com/nigeria/cpi-housing-utilities','2026-05-31','2026-07-31','Use for replacement-cost and rent-pressure narrative, not a direct multiplier.','medium')
on conflict do nothing;


-- Marketplace/co-living preference, inspection, and coordinate updates.
alter table public.marketplace_listings
  add column if not exists lister_terms text,
  add column if not exists lister_terms_pdf_url text,
  add column if not exists target_client_class text,
  add column if not exists target_client_category text,
  add column if not exists target_client_ethnicity text,
  add column if not exists target_client_age_range text,
  add column if not exists target_client_religion text,
  add column if not exists min_co_livers int,
  add column if not exists max_co_livers int,
  add column if not exists allow_co_living_offers boolean not null default false,
  add column if not exists inspection_fee numeric(14, 2),
  add column if not exists inspection_period text;

create index if not exists idx_marketplace_listings_co_living
  on public.marketplace_listings(allow_co_living_offers, is_active);

alter table public.co_living_requests
  add column if not exists details jsonb not null default '{}'::jsonb;

create table if not exists public.co_living_inspection_requests (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  full_name text,
  phone text,
  preferred_period text,
  note text,
  inspection_fee numeric(14, 2),
  status text not null default 'pending',
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_co_living_inspection_listing
  on public.co_living_inspection_requests(listing_id, created_at desc);

alter table public.co_living_inspection_requests enable row level security;

drop policy if exists "Users can view own co-living inspections" on public.co_living_inspection_requests;
create policy "Users can view own co-living inspections"
  on public.co_living_inspection_requests for select
  using (
    auth.uid() = user_id or exists (
      select 1 from public.marketplace_listings ml
      where ml.id = listing_id and ml.user_id = auth.uid()
    )
  );

drop policy if exists "Users can create co-living inspections" on public.co_living_inspection_requests;
create policy "Users can create co-living inspections"
  on public.co_living_inspection_requests for insert
  with check (auth.uid() = user_id);

alter table public.asset_registry
  add column if not exists location text,
  add column if not exists coordinates text,
  add column if not exists latitude double precision,
  add column if not exists longitude double precision;


-- ============================================================================
-- Source: database_schema/co_living_schema.sql
-- ============================================================================

-- Co-living forums, occupants, messages and savings pledges.
-- Run this in the Supabase SQL editor for the Mipripity project.

create extension if not exists "pgcrypto";

create table if not exists public.co_living_forums (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  title text not null default 'Co-living forum',
  status text not null default 'open',
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint co_living_forums_listing_id_key unique (listing_id)
);

create table if not exists public.co_living_requests (
  id uuid primary key default gen_random_uuid(),
  forum_id uuid not null references public.co_living_forums(id) on delete cascade,
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  full_name text not null,
  phone text not null,
  living_condition text not null,
  preferred_pair text not null,
  pairing_status text not null default 'searching',
  target_contribution numeric(14, 2) not null default 0,
  status text not null default 'active',
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.co_living_messages (
  id uuid primary key default gen_random_uuid(),
  forum_id uuid not null references public.co_living_forums(id) on delete cascade,
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete set null,
  request_id uuid references public.co_living_requests(id) on delete set null,
  sender_name text not null default 'Member',
  message text not null,
  message_type text not null default 'chat',
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.co_living_savings (
  id uuid primary key default gen_random_uuid(),
  forum_id uuid not null references public.co_living_forums(id) on delete cascade,
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  contributor_name text not null default 'Member',
  amount numeric(14, 2) not null check (amount > 0),
  status text not null default 'pledged',
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists co_living_requests_listing_idx
  on public.co_living_requests(listing_id, created_at desc);
create index if not exists co_living_messages_listing_idx
  on public.co_living_messages(listing_id, created_at asc);
create index if not exists co_living_savings_listing_idx
  on public.co_living_savings(listing_id, created_at desc);

alter table public.co_living_forums enable row level security;
alter table public.co_living_requests enable row level security;
alter table public.co_living_messages enable row level security;
alter table public.co_living_savings enable row level security;

drop policy if exists "Anyone can view co-living forums" on public.co_living_forums;
create policy "Anyone can view co-living forums"
  on public.co_living_forums for select
  using (true);

drop policy if exists "Authenticated users can create co-living forums" on public.co_living_forums;
create policy "Authenticated users can create co-living forums"
  on public.co_living_forums for insert
  to authenticated
  with check (created_by is null or created_by = auth.uid());

drop policy if exists "Forum creators can update co-living forums" on public.co_living_forums;
create policy "Forum creators can update co-living forums"
  on public.co_living_forums for update
  to authenticated
  using (created_by = auth.uid())
  with check (created_by = auth.uid());

drop policy if exists "Anyone can view co-living requests" on public.co_living_requests;
create policy "Anyone can view co-living requests"
  on public.co_living_requests for select
  using (true);

drop policy if exists "Users can create their co-living requests" on public.co_living_requests;
create policy "Users can create their co-living requests"
  on public.co_living_requests for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "Users can update their co-living requests" on public.co_living_requests;
create policy "Users can update their co-living requests"
  on public.co_living_requests for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists "Anyone can view co-living messages" on public.co_living_messages;
create policy "Anyone can view co-living messages"
  on public.co_living_messages for select
  using (true);

drop policy if exists "Authenticated users can post co-living messages" on public.co_living_messages;
create policy "Authenticated users can post co-living messages"
  on public.co_living_messages for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "Anyone can view co-living savings" on public.co_living_savings;
create policy "Anyone can view co-living savings"
  on public.co_living_savings for select
  using (true);

drop policy if exists "Authenticated users can pledge co-living savings" on public.co_living_savings;
create policy "Authenticated users can pledge co-living savings"
  on public.co_living_savings for insert
  to authenticated
  with check (user_id = auth.uid());


-- ============================================================================
-- Source: database_schema/complete_auth_fix.sql
-- ============================================================================

-- Complete Authentication & Security Questions Fix
-- Run this script in Supabase SQL Editor

-- ============================================
-- 1. FIX SECURITY QUESTIONS RLS POLICY
-- ============================================

-- Drop the existing restrictive policy
DROP POLICY IF EXISTS "Anyone can view security questions" ON security_questions;

-- Create new policy that allows public access (including unauthenticated users)
CREATE POLICY "Anyone can view security questions"
  ON security_questions FOR SELECT
  TO public
  USING (true);

-- ============================================
-- 2. ENSURE SECURITY QUESTIONS EXIST
-- ============================================

INSERT INTO security_questions (question) VALUES
  ('What is your mother''s maiden name?'),
  ('What was the name of your first pet?'),
  ('What city were you born in?'),
  ('What is your favorite color?'),
  ('What was the name of your elementary school?'),
  ('What is your favorite food?'),
  ('What was your childhood nickname?'),
  ('What is the name of your best friend from childhood?')
ON CONFLICT (question) DO NOTHING;

-- ============================================
-- 3. VERIFY PROFILES TABLE RLS POLICIES
-- ============================================

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Users can insert their own profile" ON profiles;
DROP POLICY IF EXISTS "Users can view their own profile" ON profiles;
DROP POLICY IF EXISTS "Users can update their own profile" ON profiles;

-- Create proper RLS policies for profiles
CREATE POLICY "Users can insert their own profile"
  ON profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can view their own profile"
  ON profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

-- ============================================
-- 4. CHECK CURRENT STATE (DIAGNOSTIC QUERIES)
-- ============================================

-- Check if security questions are accessible
SELECT 'Security Questions Count:' as info, COUNT(*) as count FROM security_questions;

-- Check users who haven't confirmed email
SELECT 
  'Unconfirmed Users:' as info,
  email, 
  created_at,
  CASE WHEN email_confirmed_at IS NULL THEN 'NOT CONFIRMED' ELSE 'CONFIRMED' END as status
FROM auth.users
WHERE email_confirmed_at IS NULL;

-- Check profiles without matching auth users
SELECT 
  'Profiles without Auth:' as info,
  p.email
FROM profiles p
LEFT JOIN auth.users u ON p.id = u.id
WHERE u.id IS NULL;

-- ============================================
-- 5. OPTIONAL: MANUALLY CONFIRM SPECIFIC USER
-- ============================================

-- Uncomment and modify the email to manually confirm a user
-- UPDATE auth.users 
-- SET email_confirmed_at = NOW() 
-- WHERE email = 'enny@gmail.com';

-- ============================================
-- 6. VERIFY FIX
-- ============================================

-- This should return all security questions (accessible to public)
SELECT * FROM security_questions ORDER BY question;

-- Check RLS policies
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual
FROM pg_policies
WHERE tablename IN ('security_questions', 'profiles', 'user_security_answers')
ORDER BY tablename, policyname;


-- ============================================================================
-- Source: database_schema/confirm_user.sql
-- ============================================================================

-- Manually Confirm User Email
-- Use this if a user cannot login due to unconfirmed email

-- Replace 'user@example.com' with the actual email address
UPDATE auth.users 
SET 
  email_confirmed_at = NOW(),
  confirmed_at = NOW()
WHERE email = 'enny@gmail.com';

-- Verify the update
SELECT 
  email,
  created_at,
  email_confirmed_at,
  confirmed_at,
  CASE 
    WHEN email_confirmed_at IS NOT NULL THEN 'âœ“ CONFIRMED' 
    ELSE 'âœ— NOT CONFIRMED' 
  END as status
FROM auth.users 
WHERE email = 'enny@gmail.com';


-- ============================================================================
-- Source: database_schema/consultation_schema.sql
-- ============================================================================

-- Consultants Table
CREATE TABLE IF NOT EXISTS public.consultants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    specialization VARCHAR(255) NOT NULL,
    bio TEXT NOT NULL,
    profile_image TEXT,
    rating DECIMAL(3, 2) DEFAULT 0.00,
    total_consultations INTEGER DEFAULT 0,
    hourly_rate DECIMAL(10, 2) NOT NULL,
    expertise TEXT[] DEFAULT '{}',
    is_available BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Consultations Table
CREATE TABLE IF NOT EXISTS public.consultations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    consultant_id UUID NOT NULL REFERENCES public.consultants(id) ON DELETE CASCADE,
    consultant_name VARCHAR(255) NOT NULL,
    consultant_image TEXT,
    consultation_type VARCHAR(255) NOT NULL,
    topic VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    scheduled_date TIMESTAMP WITH TIME ZONE NOT NULL,
    time_slot VARCHAR(50) NOT NULL,
    duration INTEGER NOT NULL, -- in minutes
    fee DECIMAL(10, 2) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending', -- pending, confirmed, completed, cancelled
    meeting_link TEXT,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_consultants_user ON public.consultants(user_id);
CREATE INDEX IF NOT EXISTS idx_consultants_specialization ON public.consultants(specialization);
CREATE INDEX IF NOT EXISTS idx_consultants_available ON public.consultants(is_available);
CREATE INDEX IF NOT EXISTS idx_consultations_user ON public.consultations(user_id);
CREATE INDEX IF NOT EXISTS idx_consultations_consultant ON public.consultations(consultant_id);
CREATE INDEX IF NOT EXISTS idx_consultations_status ON public.consultations(status);
CREATE INDEX IF NOT EXISTS idx_consultations_date ON public.consultations(scheduled_date);

-- Enable RLS
ALTER TABLE public.consultants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.consultations ENABLE ROW LEVEL SECURITY;

-- RLS Policies for consultants
CREATE POLICY "Anyone can view available consultants"
    ON public.consultants
    FOR SELECT
    USING (is_available = true);

CREATE POLICY "Consultants can update their own profile"
    ON public.consultants
    FOR UPDATE
    USING (auth.uid() = user_id);

-- RLS Policies for consultations
CREATE POLICY "Users can view their own consultations"
    ON public.consultations
    FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own consultations"
    ON public.consultations
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own consultations"
    ON public.consultations
    FOR UPDATE
    USING (auth.uid() = user_id);

-- Triggers
CREATE TRIGGER update_consultants_updated_at
    BEFORE UPDATE ON public.consultants
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_consultations_updated_at
    BEFORE UPDATE ON public.consultations
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Insert sample consultants
INSERT INTO public.consultants (
    user_id,
    first_name,
    last_name,
    email,
    phone_number,
    specialization,
    bio,
    rating,
    total_consultations,
    hourly_rate,
    expertise,
    is_available
) VALUES
(
    (SELECT id FROM auth.users LIMIT 1),
    'Adebayo',
    'Ogunleye',
    'adebayo.ogunleye@mipripity.com',
    '+234 803 456 7890',
    'Property Valuation',
    'Certified property valuer with over 15 years of experience in the Nigerian real estate market. Specialized in residential and commercial property valuations.',
    4.8,
    127,
    15000.00,
    ARRAY['Property Valuation', 'Market Analysis', 'Investment Advisory'],
    true
),
(
    (SELECT id FROM auth.users LIMIT 1),
    'Chioma',
    'Nwosu',
    'chioma.nwosu@mipripity.com',
    '+234 805 123 4567',
    'Legal Advisory',
    'Real estate lawyer with expertise in property law, land acquisition, and title verification. Helping clients navigate complex property transactions.',
    4.9,
    203,
    20000.00,
    ARRAY['Legal Advisory', 'Title Verification', 'Contract Review'],
    true
),
(
    (SELECT id FROM auth.users LIMIT 1),
    'Ibrahim',
    'Mohammed',
    'ibrahim.mohammed@mipripity.com',
    '+234 807 890 1234',
    'Investment Planning',
    'Investment strategist focused on real estate portfolio development. Helping investors maximize returns through strategic property investments.',
    4.7,
    156,
    18000.00,
    ARRAY['Investment Planning', 'Portfolio Management', 'Risk Assessment'],
    true
),
(
    (SELECT id FROM auth.users LIMIT 1),
    'Funke',
    'Adeyemi',
    'funke.adeyemi@mipripity.com',
    '+234 809 234 5678',
    'Property Management',
    'Professional property manager with extensive experience in residential and commercial property management. Ensuring optimal property performance.',
    4.6,
    98,
    12000.00,
    ARRAY['Property Management', 'Tenant Relations', 'Maintenance Planning'],
    true
),
(
    (SELECT id FROM auth.users LIMIT 1),
    'Emeka',
    'Okafor',
    'emeka.okafor@mipripity.com',
    '+234 806 567 8901',
    'Market Analysis',
    'Real estate market analyst providing insights on property trends, pricing strategies, and market opportunities across Nigeria.',
    4.8,
    142,
    16000.00,
    ARRAY['Market Analysis', 'Trend Forecasting', 'Location Assessment'],
    true
);


-- ============================================================================
-- Source: database_schema/engagement_and_assets_schema.sql
-- ============================================================================

-- Engagement requests and Assets Registry support for mipripity_mobile.
-- Run this in the Supabase SQL editor for project chotdmrutqiznkiwaaiy.

create extension if not exists "pgcrypto";

create table if not exists public.asset_registry (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  category text not null check (category in ('Real Assets', 'Home Assets', 'Business Assets')),
  asset_type text not null,
  description text not null,
  media_paths text[] not null default '{}',
  purchase_amount numeric(14, 2) not null default 0,
  purchase_year int not null,
  estimated_current_value numeric(14, 2) not null default 0,
  valuation_method text not null default 'AI depreciation/appreciation estimate',
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_asset_registry_user_id on public.asset_registry(user_id);
create index if not exists idx_asset_registry_category on public.asset_registry(category);

alter table public.asset_registry enable row level security;

drop policy if exists "Users can view own assets" on public.asset_registry;
create policy "Users can view own assets"
  on public.asset_registry for select
  using (auth.uid() = user_id);

drop policy if exists "Users can create own assets" on public.asset_registry;
create policy "Users can create own assets"
  on public.asset_registry for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own assets" on public.asset_registry;
create policy "Users can update own assets"
  on public.asset_registry for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete own assets" on public.asset_registry;
create policy "Users can delete own assets"
  on public.asset_registry for delete
  using (auth.uid() = user_id);

create table if not exists public.investment_interests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  target_amount numeric(14, 2) not null default 0,
  term_years int not null default 1,
  risk_profile text not null default 'balanced',
  goal text not null,
  notes text,
  status text not null default 'pending',
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_investment_interests_user_id on public.investment_interests(user_id);

alter table public.investment_interests enable row level security;

drop policy if exists "Users can view own investment interests" on public.investment_interests;
create policy "Users can view own investment interests"
  on public.investment_interests for select
  using (auth.uid() = user_id);

drop policy if exists "Users can create own investment interests" on public.investment_interests;
create policy "Users can create own investment interests"
  on public.investment_interests for insert
  with check (auth.uid() = user_id);

create table if not exists public.consultation_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  consultation_type text not null,
  topic text not null,
  description text not null,
  preferred_date date,
  status text not null default 'pending',
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_consultation_requests_user_id on public.consultation_requests(user_id);

alter table public.consultation_requests enable row level security;

drop policy if exists "Users can view own consultation requests" on public.consultation_requests;
create policy "Users can view own consultation requests"
  on public.consultation_requests for select
  using (auth.uid() = user_id);

drop policy if exists "Users can create own consultation requests" on public.consultation_requests;
create policy "Users can create own consultation requests"
  on public.consultation_requests for insert
  with check (auth.uid() = user_id);


-- ============================================================================
-- Source: database_schema/fix_security_questions_policy.sql
-- ============================================================================

-- Fix security questions RLS policy to allow unauthenticated users to view questions during registration

-- Drop the existing policy
DROP POLICY IF EXISTS "Anyone can view security questions" ON security_questions;

-- Create new policy that allows public access (including unauthenticated users)
CREATE POLICY "Anyone can view security questions"
  ON security_questions FOR SELECT
  TO public
  USING (true);


-- ============================================================================
-- Source: database_schema/investment_schema.sql
-- ============================================================================

-- Investment Plans Table
CREATE TABLE IF NOT EXISTS public.investment_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    vendor_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    vendor_name VARCHAR(255) NOT NULL,
    min_unit_price DECIMAL(15, 2) NOT NULL,
    min_units INTEGER NOT NULL DEFAULT 1,
    vendor_rate_margin DECIMAL(5, 4) NOT NULL, -- e.g., 0.18 for 18% annual return
    term_years_min INTEGER NOT NULL DEFAULT 1,
    term_years_max INTEGER NOT NULL DEFAULT 5,
    images TEXT[] DEFAULT '{}',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Investment Proposals Table
CREATE TABLE IF NOT EXISTS public.investment_proposals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    investment_plan_id UUID NOT NULL REFERENCES public.investment_plans(id) ON DELETE CASCADE,
    units INTEGER NOT NULL,
    capital_amount DECIMAL(15, 2) NOT NULL,
    term_years INTEGER NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    address TEXT NOT NULL,
    next_of_kin VARCHAR(255) NOT NULL,
    next_of_kin_phone VARCHAR(20) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending', -- pending, approved, rejected, completed
    calculated_returns DECIMAL(15, 2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_investment_plans_vendor ON public.investment_plans(vendor_id);
CREATE INDEX IF NOT EXISTS idx_investment_plans_active ON public.investment_plans(is_active);
CREATE INDEX IF NOT EXISTS idx_investment_proposals_user ON public.investment_proposals(user_id);
CREATE INDEX IF NOT EXISTS idx_investment_proposals_plan ON public.investment_proposals(investment_plan_id);
CREATE INDEX IF NOT EXISTS idx_investment_proposals_status ON public.investment_proposals(status);

-- Enable Row Level Security
ALTER TABLE public.investment_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.investment_proposals ENABLE ROW LEVEL SECURITY;

-- RLS Policies for investment_plans
-- Anyone can view active investment plans
CREATE POLICY "Anyone can view active investment plans"
    ON public.investment_plans
    FOR SELECT
    USING (is_active = true);

-- Vendors can insert their own plans
CREATE POLICY "Vendors can insert their own plans"
    ON public.investment_plans
    FOR INSERT
    WITH CHECK (auth.uid() = vendor_id);

-- Vendors can update their own plans
CREATE POLICY "Vendors can update their own plans"
    ON public.investment_plans
    FOR UPDATE
    USING (auth.uid() = vendor_id);

-- Vendors can delete their own plans
CREATE POLICY "Vendors can delete their own plans"
    ON public.investment_plans
    FOR DELETE
    USING (auth.uid() = vendor_id);

-- RLS Policies for investment_proposals
-- Users can view their own proposals
CREATE POLICY "Users can view their own proposals"
    ON public.investment_proposals
    FOR SELECT
    USING (auth.uid() = user_id);

-- Users can insert their own proposals
CREATE POLICY "Users can insert their own proposals"
    ON public.investment_proposals
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can update their own proposals
CREATE POLICY "Users can update their own proposals"
    ON public.investment_proposals
    FOR UPDATE
    USING (auth.uid() = user_id);

-- Trigger to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_investment_plans_updated_at
    BEFORE UPDATE ON public.investment_plans
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_investment_proposals_updated_at
    BEFORE UPDATE ON public.investment_proposals
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Insert sample investment plans for testing
INSERT INTO public.investment_plans (
    name,
    description,
    vendor_id,
    vendor_name,
    min_unit_price,
    min_units,
    vendor_rate_margin,
    term_years_min,
    term_years_max,
    images,
    is_active
) VALUES
(
    'Prime Lagos Property Investment',
    'Invest in premium residential properties in Lekki, Lagos. High-yield returns with secure property backing. Perfect for investors looking for stable long-term growth in Nigeria''s real estate market.',
    (SELECT id FROM auth.users LIMIT 1),
    'Mipripity Real Estate',
    500000.00,
    2,
    0.18,
    1,
    5,
    ARRAY['https://images.unsplash.com/photo-1560518883-ce09059eeffa?w=800'],
    true
),
(
    'Abuja Commercial Hub',
    'Commercial property investment in the heart of Abuja. Excellent location with high foot traffic. Ideal for investors seeking premium returns from commercial real estate.',
    (SELECT id FROM auth.users LIMIT 1),
    'Capital Ventures Ltd',
    1000000.00,
    1,
    0.22,
    2,
    7,
    ARRAY['https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?w=800'],
    true
),
(
    'Port Harcourt Industrial Estate',
    'Industrial property investment with guaranteed tenants. Strategic location near major highways. Perfect for long-term investors looking for steady income.',
    (SELECT id FROM auth.users LIMIT 1),
    'Rivers Property Group',
    750000.00,
    3,
    0.20,
    1,
    5,
    ARRAY['https://images.unsplash.com/photo-1565008576549-57569a49371d?w=800'],
    true
),
(
    'Luxury Estate Development',
    'Be part of an exclusive luxury estate development in Victoria Island. Premium returns with world-class amenities. Limited units available.',
    (SELECT id FROM auth.users LIMIT 1),
    'Elite Properties Nigeria',
    2000000.00,
    1,
    0.25,
    3,
    10,
    ARRAY['https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=800'],
    true
),
(
    'Student Housing Investment',
    'Invest in purpose-built student accommodation near major universities. High occupancy rates and consistent returns. Great for passive income seekers.',
    (SELECT id FROM auth.users LIMIT 1),
    'Campus Living Investments',
    300000.00,
    5,
    0.16,
    1,
    3,
    ARRAY['https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?w=800'],
    true
);


-- ============================================================================
-- Source: database_schema/location_condition_history_schema.sql
-- ============================================================================

-- Location condition history cache for marketplace listings.
-- Run this in Supabase SQL Editor before deploying the Edge Function.

create table if not exists public.location_condition_history_cache (
  id uuid primary key default uuid_generate_v4(),
  query_key text not null unique,
  listing_id uuid references public.marketplace_listings(id) on delete cascade,
  title text,
  location text not null,
  city text,
  state text,
  query text not null,
  summary text not null,
  reports jsonb not null default '[]'::jsonb,
  source text not null default 'gdelt',
  fetched_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists location_condition_history_cache_listing_idx
  on public.location_condition_history_cache(listing_id);

create index if not exists location_condition_history_cache_query_key_idx
  on public.location_condition_history_cache(query_key);

alter table public.location_condition_history_cache enable row level security;

drop policy if exists "Authenticated users can view condition history cache"
  on public.location_condition_history_cache;
create policy "Authenticated users can view condition history cache"
  on public.location_condition_history_cache for select
  using (auth.role() = 'authenticated');

-- Writes are expected from the Edge Function using service_role.


-- ============================================================================
-- Source: database_schema/marketplace_bid_forum_policy_fix.sql
-- ============================================================================

-- Policy fix for marketplace bidder forum messages.
-- Run this after marketplace_bid_forum_schema.sql if messages do not send.

alter table public.marketplace_bid_messages enable row level security;

drop policy if exists "Listing owners and paid bidders can view bid messages"
  on public.marketplace_bid_messages;
drop policy if exists "Listing owners and paid bidders can post bid messages"
  on public.marketplace_bid_messages;
drop policy if exists "Authenticated users can view marketplace bid messages"
  on public.marketplace_bid_messages;
drop policy if exists "Authenticated users can post marketplace bid messages"
  on public.marketplace_bid_messages;

-- Keep viewing practical for the presentation/demo flow. App UI still gates
-- entry so only deposit-backed bidders see the forum button.
create policy "Authenticated users can view marketplace bid messages"
  on public.marketplace_bid_messages for select
  using (auth.role() = 'authenticated');

-- Keep insert simple and reliable: a signed-in user can only insert as self.
-- The Flutter app enforces that only paid bidders or the lister can type.
create policy "Authenticated users can post marketplace bid messages"
  on public.marketplace_bid_messages for insert
  with check (
    auth.role() = 'authenticated'
    and auth.uid() = user_id
  );

-- Optional but helpful for the forum: paid bidders can see completed deposits
-- on the same listing so rank/highest bid can populate.
drop policy if exists "Paid bidders can view completed deposits on same listing"
  on public.marketplace_deposits;
create policy "Paid bidders can view completed deposits on same listing"
  on public.marketplace_deposits for select
  using (
    payment_status = 'completed'
    and exists (
      select 1
      from public.marketplace_deposits own_bid
      where own_bid.listing_id = marketplace_deposits.listing_id
        and own_bid.user_id = auth.uid()
        and own_bid.payment_status = 'completed'
    )
  );


-- ============================================================================
-- Source: database_schema/marketplace_bid_forum_schema.sql
-- ============================================================================

-- Marketplace bidder forum messages.
-- Apply this in Supabase so listers and paid bidders can coordinate bids.

create table if not exists public.marketplace_bid_messages (
  id uuid primary key default uuid_generate_v4(),
  listing_id uuid not null references public.marketplace_listings(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  sender_name text,
  message text not null,
  message_type text not null default 'chat',
  created_at timestamptz not null default now()
);

create index if not exists marketplace_bid_messages_listing_idx
  on public.marketplace_bid_messages(listing_id, created_at asc);

alter table public.marketplace_bid_messages enable row level security;

drop policy if exists "Listing owners and paid bidders can view bid messages"
  on public.marketplace_bid_messages;
drop policy if exists "Authenticated users can view marketplace bid messages"
  on public.marketplace_bid_messages;
create policy "Authenticated users can view marketplace bid messages"
  on public.marketplace_bid_messages for select
  using (auth.role() = 'authenticated');

drop policy if exists "Listing owners and paid bidders can post bid messages"
  on public.marketplace_bid_messages;
drop policy if exists "Authenticated users can post marketplace bid messages"
  on public.marketplace_bid_messages;
create policy "Authenticated users can post marketplace bid messages"
  on public.marketplace_bid_messages for insert
  with check (
    auth.role() = 'authenticated'
    and auth.uid() = user_id
  );

-- Let completed bidders see other completed bidder deposits on the same listing,
-- so the forum can show rank and highest bid. Listing owners can already view
-- deposits through the existing marketplace_deposits_schema.sql policy.
drop policy if exists "Paid bidders can view completed deposits on same listing"
  on public.marketplace_deposits;
create policy "Paid bidders can view completed deposits on same listing"
  on public.marketplace_deposits for select
  using (
    payment_status = 'completed'
    and exists (
      select 1 from public.marketplace_deposits own_bid
      where own_bid.listing_id = marketplace_deposits.listing_id
      and own_bid.user_id = auth.uid()
      and own_bid.payment_status = 'completed'
    )
  );


-- ============================================================================
-- Source: database_schema/marketplace_deposits_schema.sql
-- ============================================================================

-- Marketplace Deposits Table
CREATE TABLE IF NOT EXISTS marketplace_deposits (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    listing_id UUID NOT NULL REFERENCES marketplace_listings(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    amount DECIMAL(15, 2) NOT NULL,
    percentage INTEGER NOT NULL CHECK (percentage >= 10 AND percentage <= 90),
    payment_reference VARCHAR(255) UNIQUE NOT NULL,
    payment_status VARCHAR(50) NOT NULL DEFAULT 'pending',
    payment_method VARCHAR(50) NOT NULL DEFAULT 'paystack',
    payment_metadata JSONB,
    verified_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_marketplace_deposits_listing ON marketplace_deposits(listing_id);
CREATE INDEX idx_marketplace_deposits_user ON marketplace_deposits(user_id);
CREATE INDEX idx_marketplace_deposits_reference ON marketplace_deposits(payment_reference);
CREATE INDEX idx_marketplace_deposits_status ON marketplace_deposits(payment_status);

-- RLS Policies
ALTER TABLE marketplace_deposits ENABLE ROW LEVEL SECURITY;

-- Users can view their own deposits
CREATE POLICY "Users can view own deposits"
    ON marketplace_deposits FOR SELECT
    USING (auth.uid() = user_id);

-- Users can insert their own deposits
CREATE POLICY "Users can insert own deposits"
    ON marketplace_deposits FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can update their own deposits
CREATE POLICY "Users can update own deposits"
    ON marketplace_deposits FOR UPDATE
    USING (auth.uid() = user_id);

-- Listing owners can view deposits on their listings
CREATE POLICY "Listing owners can view deposits"
    ON marketplace_deposits FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM marketplace_listings
            WHERE marketplace_listings.id = marketplace_deposits.listing_id
            AND marketplace_listings.user_id = auth.uid()
        )
    );

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_marketplace_deposits_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for updated_at
CREATE TRIGGER marketplace_deposits_updated_at
    BEFORE UPDATE ON marketplace_deposits
    FOR EACH ROW
    EXECUTE FUNCTION update_marketplace_deposits_updated_at();

-- Comments
COMMENT ON TABLE marketplace_deposits IS 'Stores deposit payments for marketplace listings';
COMMENT ON COLUMN marketplace_deposits.amount IS 'Deposit amount in Naira';
COMMENT ON COLUMN marketplace_deposits.percentage IS 'Percentage of property price (10-90%)';
COMMENT ON COLUMN marketplace_deposits.payment_reference IS 'Unique Paystack transaction reference';
COMMENT ON COLUMN marketplace_deposits.payment_status IS 'Status: pending, completed, failed, refunded';


-- ============================================================================
-- Source: database_schema/marketplace_storage_setup.sql
-- ============================================================================

-- Marketplace listing media storage.
-- Run this once in the Supabase SQL editor for the project.

insert into storage.buckets (id, name, public)
values ('property-images', 'property-images', true)
on conflict (id) do update
set public = excluded.public;

drop policy if exists "Authenticated users can upload marketplace media" on storage.objects;
create policy "Authenticated users can upload marketplace media"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'property-images'
    and (storage.foldername(name))[1] = 'marketplace'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

drop policy if exists "Authenticated users can update marketplace media" on storage.objects;
create policy "Authenticated users can update marketplace media"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'property-images'
    and (storage.foldername(name))[1] = 'marketplace'
    and (storage.foldername(name))[2] = auth.uid()::text
  )
  with check (
    bucket_id = 'property-images'
    and (storage.foldername(name))[1] = 'marketplace'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

drop policy if exists "Anyone can read marketplace media" on storage.objects;
create policy "Anyone can read marketplace media"
  on storage.objects for select to anon, authenticated
  using (
    bucket_id = 'property-images'
    and (storage.foldername(name))[1] = 'marketplace'
  );

drop policy if exists "Users can delete own marketplace media" on storage.objects;
create policy "Users can delete own marketplace media"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'property-images'
    and (storage.foldername(name))[1] = 'marketplace'
    and (storage.foldername(name))[2] = auth.uid()::text
  );


-- ============================================================================
-- Source: database_schema/password_recovery_schema.sql
-- ============================================================================

-- Password Recovery Requests Table
CREATE TABLE IF NOT EXISTS password_recovery_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'rejected')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  completed_at TIMESTAMP WITH TIME ZONE,
  completed_by UUID REFERENCES auth.users(id)
);

-- Enable RLS
ALTER TABLE password_recovery_requests ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Anyone can insert password recovery requests"
  ON password_recovery_requests FOR INSERT
  TO anon, authenticated
  WITH CHECK (true);

CREATE POLICY "Users can view their own recovery requests"
  ON password_recovery_requests FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

-- Admin policy (service role can do everything)
CREATE POLICY "Service role can do everything"
  ON password_recovery_requests FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_password_recovery_user_id ON password_recovery_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_password_recovery_status ON password_recovery_requests(status);
CREATE INDEX IF NOT EXISTS idx_password_recovery_created_at ON password_recovery_requests(created_at DESC);


-- ============================================================================
-- Source: database_schema/password_reset_functions.sql
-- ============================================================================

-- Function to verify user email and get their security question
CREATE OR REPLACE FUNCTION verify_user_email_and_get_question(user_email TEXT)
RETURNS TABLE (
  user_id UUID,
  question_id UUID,
  question TEXT
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    au.id as user_id,
    sq.id as question_id,
    sq.question
  FROM auth.users au
  INNER JOIN user_security_answers usa ON usa.user_id = au.id
  INNER JOIN security_questions sq ON sq.id = usa.question_id
  WHERE au.email = user_email
  LIMIT 1;
END;
$$;

-- Function to verify security answer
CREATE OR REPLACE FUNCTION verify_security_answer(
  user_email TEXT,
  question_id_param UUID,
  answer_param TEXT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  stored_answer TEXT;
  user_id_var UUID;
BEGIN
  -- Get user ID from email
  SELECT au.id INTO user_id_var
  FROM auth.users au
  WHERE au.email = user_email;
  
  IF user_id_var IS NULL THEN
    RETURN FALSE;
  END IF;
  
  -- Get stored answer
  SELECT LOWER(TRIM(usa.answer)) INTO stored_answer
  FROM user_security_answers usa
  WHERE usa.user_id = user_id_var 
    AND usa.question_id = question_id_param;
  
  -- Compare answers (case-insensitive)
  RETURN stored_answer = LOWER(TRIM(answer_param));
END;
$$;

-- Function to create password recovery request
CREATE OR REPLACE FUNCTION create_password_recovery_request(
  user_email TEXT
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  user_id_var UUID;
  request_id UUID;
BEGIN
  -- Get user ID from email
  SELECT au.id INTO user_id_var
  FROM auth.users au
  WHERE au.email = user_email;
  
  IF user_id_var IS NULL THEN
    RAISE EXCEPTION 'User not found';
  END IF;
  
  -- Create recovery request
  INSERT INTO password_recovery_requests (user_id, email, status)
  VALUES (user_id_var, user_email, 'pending')
  RETURNING id INTO request_id;
  
  RETURN request_id;
END;
$$;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION verify_user_email_and_get_question(TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION verify_security_answer(TEXT, UUID, TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION create_password_recovery_request(TEXT) TO anon, authenticated;


-- ============================================================================
-- Source: database_schema/privacy_consent_schema.sql
-- ============================================================================

-- Privacy Consent Table
-- Stores user privacy and data processing consent

CREATE TABLE IF NOT EXISTS privacy_consent (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    privacy_policy_accepted BOOLEAN NOT NULL DEFAULT false,
    terms_of_use_accepted BOOLEAN NOT NULL DEFAULT false,
    data_processing_consent BOOLEAN NOT NULL DEFAULT false,
    tracking_consent BOOLEAN DEFAULT false,
    consent_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    consent_ip_address TEXT,
    consent_version TEXT DEFAULT '1.0',
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id)
);

-- Enable Row Level Security
ALTER TABLE privacy_consent ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only read their own consent
CREATE POLICY "Users can view own consent"
    ON privacy_consent FOR SELECT
    USING (auth.uid() = user_id);

-- Policy: Users can insert their own consent
CREATE POLICY "Users can insert own consent"
    ON privacy_consent FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Policy: Users can update their own consent
CREATE POLICY "Users can update own consent"
    ON privacy_consent FOR UPDATE
    USING (auth.uid() = user_id);

-- Create index for faster queries
CREATE INDEX idx_privacy_consent_user_id ON privacy_consent(user_id);
CREATE INDEX idx_privacy_consent_date ON privacy_consent(consent_date);

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_privacy_consent_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to automatically update updated_at
CREATE TRIGGER privacy_consent_updated_at
    BEFORE UPDATE ON privacy_consent
    FOR EACH ROW
    EXECUTE FUNCTION update_privacy_consent_updated_at();

-- Comments
COMMENT ON TABLE privacy_consent IS 'Stores user privacy and data processing consent';
COMMENT ON COLUMN privacy_consent.privacy_policy_accepted IS 'User accepted privacy policy';
COMMENT ON COLUMN privacy_consent.terms_of_use_accepted IS 'User accepted terms of use';
COMMENT ON COLUMN privacy_consent.data_processing_consent IS 'User consented to data processing';
COMMENT ON COLUMN privacy_consent.tracking_consent IS 'User consented to tracking (optional)';
COMMENT ON COLUMN privacy_consent.consent_version IS 'Version of privacy policy/terms accepted';


-- ============================================================================
-- Source: database_schema/security_questions_schema.sql
-- ============================================================================

-- Security Questions Table
CREATE TABLE IF NOT EXISTS security_questions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  question TEXT NOT NULL UNIQUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Insert predefined security questions
INSERT INTO security_questions (question) VALUES
  ('What is your mother''s maiden name?'),
  ('What was the name of your first pet?'),
  ('What city were you born in?'),
  ('What is your favorite color?'),
  ('What was the name of your elementary school?'),
  ('What is your favorite food?'),
  ('What was your childhood nickname?'),
  ('What is the name of your best friend from childhood?')
ON CONFLICT (question) DO NOTHING;

-- User Security Answers Table
CREATE TABLE IF NOT EXISTS user_security_answers (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  question_id UUID NOT NULL REFERENCES security_questions(id) ON DELETE CASCADE,
  answer TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, question_id)
);

-- Enable RLS
ALTER TABLE security_questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_security_answers ENABLE ROW LEVEL SECURITY;

-- RLS Policies for security_questions (read-only for everyone including anonymous users)
CREATE POLICY "Anyone can view security questions"
  ON security_questions FOR SELECT
  TO public
  USING (true);

-- RLS Policies for user_security_answers
CREATE POLICY "Users can insert their own security answers"
  ON user_security_answers FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can view their own security answers"
  ON user_security_answers FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can update their own security answers"
  ON user_security_answers FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_user_security_answers_user_id ON user_security_answers(user_id);
CREATE INDEX IF NOT EXISTS idx_user_security_answers_question_id ON user_security_answers(question_id);


-- ============================================================================
-- Source: database_schema/setup_all_tables.sql
-- ============================================================================

-- ============================================
-- MIPRIPITY MOBILE - COMPLETE DATABASE SETUP
-- ============================================
-- This file combines all schema files for easy setup
-- Run this in Supabase SQL Editor to create all tables at once

-- ============================================
-- SHARED FUNCTIONS
-- ============================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- INVESTMENT SCHEMA
-- ============================================

-- Investment Plans Table
CREATE TABLE IF NOT EXISTS public.investment_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    vendor_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    vendor_name VARCHAR(255) NOT NULL,
    min_unit_price DECIMAL(15, 2) NOT NULL,
    min_units INTEGER NOT NULL DEFAULT 1,
    vendor_rate_margin DECIMAL(5, 4) NOT NULL,
    term_years_min INTEGER NOT NULL DEFAULT 1,
    term_years_max INTEGER NOT NULL DEFAULT 5,
    images TEXT[] DEFAULT '{}',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Investment Proposals Table
CREATE TABLE IF NOT EXISTS public.investment_proposals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    investment_plan_id UUID NOT NULL REFERENCES public.investment_plans(id) ON DELETE CASCADE,
    units INTEGER NOT NULL,
    capital_amount DECIMAL(15, 2) NOT NULL,
    term_years INTEGER NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    address TEXT NOT NULL,
    next_of_kin VARCHAR(255) NOT NULL,
    next_of_kin_phone VARCHAR(20) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending',
    calculated_returns DECIMAL(15, 2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Investment Indexes
CREATE INDEX IF NOT EXISTS idx_investment_plans_vendor ON public.investment_plans(vendor_id);
CREATE INDEX IF NOT EXISTS idx_investment_plans_active ON public.investment_plans(is_active);
CREATE INDEX IF NOT EXISTS idx_investment_proposals_user ON public.investment_proposals(user_id);
CREATE INDEX IF NOT EXISTS idx_investment_proposals_plan ON public.investment_proposals(investment_plan_id);
CREATE INDEX IF NOT EXISTS idx_investment_proposals_status ON public.investment_proposals(status);

-- Investment RLS
ALTER TABLE public.investment_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.investment_proposals ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can view active investment plans" ON public.investment_plans;
CREATE POLICY "Anyone can view active investment plans"
    ON public.investment_plans FOR SELECT USING (is_active = true);

DROP POLICY IF EXISTS "Vendors can insert their own plans" ON public.investment_plans;
CREATE POLICY "Vendors can insert their own plans"
    ON public.investment_plans FOR INSERT WITH CHECK (auth.uid() = vendor_id);

DROP POLICY IF EXISTS "Vendors can update their own plans" ON public.investment_plans;
CREATE POLICY "Vendors can update their own plans"
    ON public.investment_plans FOR UPDATE USING (auth.uid() = vendor_id);

DROP POLICY IF EXISTS "Users can view their own proposals" ON public.investment_proposals;
CREATE POLICY "Users can view their own proposals"
    ON public.investment_proposals FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own proposals" ON public.investment_proposals;
CREATE POLICY "Users can insert their own proposals"
    ON public.investment_proposals FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own proposals" ON public.investment_proposals;
CREATE POLICY "Users can update their own proposals"
    ON public.investment_proposals FOR UPDATE USING (auth.uid() = user_id);

-- Investment Triggers
DROP TRIGGER IF EXISTS update_investment_plans_updated_at ON public.investment_plans;
CREATE TRIGGER update_investment_plans_updated_at
    BEFORE UPDATE ON public.investment_plans
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_investment_proposals_updated_at ON public.investment_proposals;
CREATE TRIGGER update_investment_proposals_updated_at
    BEFORE UPDATE ON public.investment_proposals
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- CONSULTATION SCHEMA
-- ============================================

-- Consultants Table
CREATE TABLE IF NOT EXISTS public.consultants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    specialization VARCHAR(255) NOT NULL,
    bio TEXT NOT NULL,
    profile_image TEXT,
    rating DECIMAL(3, 2) DEFAULT 0.00,
    total_consultations INTEGER DEFAULT 0,
    hourly_rate DECIMAL(10, 2) NOT NULL,
    expertise TEXT[] DEFAULT '{}',
    is_available BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Consultations Table
CREATE TABLE IF NOT EXISTS public.consultations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    consultant_id UUID NOT NULL REFERENCES public.consultants(id) ON DELETE CASCADE,
    consultant_name VARCHAR(255) NOT NULL,
    consultant_image TEXT,
    consultation_type VARCHAR(255) NOT NULL,
    topic VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    scheduled_date TIMESTAMP WITH TIME ZONE NOT NULL,
    time_slot VARCHAR(50) NOT NULL,
    duration INTEGER NOT NULL,
    fee DECIMAL(10, 2) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending',
    meeting_link TEXT,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Consultation Indexes
CREATE INDEX IF NOT EXISTS idx_consultants_user ON public.consultants(user_id);
CREATE INDEX IF NOT EXISTS idx_consultants_specialization ON public.consultants(specialization);
CREATE INDEX IF NOT EXISTS idx_consultants_available ON public.consultants(is_available);
CREATE INDEX IF NOT EXISTS idx_consultations_user ON public.consultations(user_id);
CREATE INDEX IF NOT EXISTS idx_consultations_consultant ON public.consultations(consultant_id);
CREATE INDEX IF NOT EXISTS idx_consultations_status ON public.consultations(status);

-- Consultation RLS
ALTER TABLE public.consultants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.consultations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can view available consultants" ON public.consultants;
CREATE POLICY "Anyone can view available consultants"
    ON public.consultants FOR SELECT USING (is_available = true);

DROP POLICY IF EXISTS "Users can view their own consultations" ON public.consultations;
CREATE POLICY "Users can view their own consultations"
    ON public.consultations FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own consultations" ON public.consultations;
CREATE POLICY "Users can insert their own consultations"
    ON public.consultations FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own consultations" ON public.consultations;
CREATE POLICY "Users can update their own consultations"
    ON public.consultations FOR UPDATE USING (auth.uid() = user_id);

-- Consultation Triggers
DROP TRIGGER IF EXISTS update_consultants_updated_at ON public.consultants;
CREATE TRIGGER update_consultants_updated_at
    BEFORE UPDATE ON public.consultants
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_consultations_updated_at ON public.consultations;
CREATE TRIGGER update_consultations_updated_at
    BEFORE UPDATE ON public.consultations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- VERIFICATION SCHEMA
-- ============================================

-- Verification Requests Table
CREATE TABLE IF NOT EXISTS public.verification_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    verification_type VARCHAR(255) NOT NULL,
    property_address TEXT NOT NULL,
    property_title VARCHAR(255) NOT NULL,
    owner_name VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    document_urls TEXT[] DEFAULT '{}',
    status VARCHAR(50) DEFAULT 'pending',
    verifier_notes TEXT,
    verified_by UUID REFERENCES auth.users(id),
    verified_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Verification Indexes
CREATE INDEX IF NOT EXISTS idx_verification_requests_user ON public.verification_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_verification_requests_status ON public.verification_requests(status);
CREATE INDEX IF NOT EXISTS idx_verification_requests_type ON public.verification_requests(verification_type);

-- Verification RLS
ALTER TABLE public.verification_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own verification requests" ON public.verification_requests;
CREATE POLICY "Users can view their own verification requests"
    ON public.verification_requests FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own verification requests" ON public.verification_requests;
CREATE POLICY "Users can insert their own verification requests"
    ON public.verification_requests FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own verification requests" ON public.verification_requests;
CREATE POLICY "Users can update their own verification requests"
    ON public.verification_requests FOR UPDATE USING (auth.uid() = user_id);

-- Verification Triggers
DROP TRIGGER IF EXISTS update_verification_requests_updated_at ON public.verification_requests;
CREATE TRIGGER update_verification_requests_updated_at
    BEFORE UPDATE ON public.verification_requests
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- SAMPLE DATA
-- ============================================

-- Sample Investment Plans
INSERT INTO public.investment_plans (name, description, vendor_id, vendor_name, min_unit_price, min_units, vendor_rate_margin, term_years_min, term_years_max, images, is_active)
SELECT 
    'Prime Lagos Property Investment',
    'Invest in premium residential properties in Lekki, Lagos. High-yield returns with secure property backing.',
    id, 'Mipripity Real Estate', 500000.00, 2, 0.18, 1, 5,
    ARRAY['https://images.unsplash.com/photo-1560518883-ce09059eeffa?w=800'], true
FROM auth.users LIMIT 1
ON CONFLICT DO NOTHING;

-- Sample Consultants
INSERT INTO public.consultants (user_id, first_name, last_name, email, phone_number, specialization, bio, rating, total_consultations, hourly_rate, expertise, is_available)
SELECT 
    id, 'Adebayo', 'Ogunleye', 'adebayo.ogunleye@mipripity.com', '+234 803 456 7890',
    'Property Valuation',
    'Certified property valuer with over 15 years of experience in the Nigerian real estate market.',
    4.8, 127, 15000.00,
    ARRAY['Property Valuation', 'Market Analysis', 'Investment Advisory'], true
FROM auth.users LIMIT 1
ON CONFLICT DO NOTHING;

-- Success message
DO $$
BEGIN
    RAISE NOTICE 'Database setup completed successfully!';
    RAISE NOTICE 'Tables created: investment_plans, investment_proposals, consultants, consultations, verification_requests';
    RAISE NOTICE 'Sample data inserted. You can now use the mobile app.';
END $$;


-- ============================================================================
-- Source: database_schema/user_preferences_schema.sql
-- ============================================================================

-- User Preferences Table
-- Stores user onboarding preferences for personalized experience

CREATE TABLE IF NOT EXISTS user_preferences (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    discovery_source TEXT,
    purposes TEXT[], -- Array for multi-select
    interests TEXT[], -- Array for multi-select
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id)
);

-- Enable Row Level Security
ALTER TABLE user_preferences ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only read their own preferences
CREATE POLICY "Users can view own preferences"
    ON user_preferences FOR SELECT
    USING (auth.uid() = user_id);

-- Policy: Users can insert their own preferences
CREATE POLICY "Users can insert own preferences"
    ON user_preferences FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Policy: Users can update their own preferences
CREATE POLICY "Users can update own preferences"
    ON user_preferences FOR UPDATE
    USING (auth.uid() = user_id);

-- Create index for faster queries
CREATE INDEX idx_user_preferences_user_id ON user_preferences(user_id);

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_user_preferences_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to automatically update updated_at
CREATE TRIGGER user_preferences_updated_at
    BEFORE UPDATE ON user_preferences
    FOR EACH ROW
    EXECUTE FUNCTION update_user_preferences_updated_at();

-- Comments
COMMENT ON TABLE user_preferences IS 'Stores user onboarding preferences for personalized experience';
COMMENT ON COLUMN user_preferences.discovery_source IS 'How user discovered the app';
COMMENT ON COLUMN user_preferences.purposes IS 'Array of user purposes (multi-select)';
COMMENT ON COLUMN user_preferences.interests IS 'Array of user interests (multi-select)';


-- ============================================================================
-- Source: database_schema/verification_backoffice_schema.sql
-- ============================================================================

-- Verification case data for the Surveyor General / operations web back office.
-- Run after verification_schema.sql in the Supabase SQL Editor.

alter table public.verification_requests
  add column if not exists case_reference text,
  add column if not exists service_id text,
  add column if not exists service_type text,
  add column if not exists request_data jsonb not null default '{}'::jsonb,
  add column if not exists fee_estimate jsonb not null default '{}'::jsonb,
  add column if not exists processing_result jsonb not null default '{}'::jsonb,
  add column if not exists result_document_urls text[] not null default '{}',
  add column if not exists assigned_to uuid references auth.users(id),
  add column if not exists official_reference text,
  add column if not exists started_at timestamptz,
  add column if not exists completed_at timestamptz;

-- Give historical cases a stable back-office reference before enforcing uniqueness.
update public.verification_requests
set case_reference = 'VR-' || to_char(created_at, 'YYYYMMDD') || '-' || upper(substr(replace(id::text, '-', ''), 1, 8))
where case_reference is null;

alter table public.verification_requests
  alter column case_reference set default ('VR-' || to_char(timezone('utc', now()), 'YYYYMMDD') || '-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8))),
  alter column case_reference set not null;

create unique index if not exists idx_verification_requests_case_reference
  on public.verification_requests(case_reference);
create index if not exists idx_verification_requests_service_status
  on public.verification_requests(service_id, status, created_at desc);
create index if not exists idx_verification_requests_assigned_to
  on public.verification_requests(assigned_to, status);
create index if not exists idx_verification_requests_request_data
  on public.verification_requests using gin(request_data);

insert into storage.buckets (id, name, public)
values ('verification-documents', 'verification-documents', false)
on conflict (id) do update set public = false;

drop policy if exists "Users can upload their verification documents" on storage.objects;
create policy "Users can upload their verification documents"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'verification-documents'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users can read their verification documents" on storage.objects;
create policy "Users can read their verification documents"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'verification-documents'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users can delete their verification documents" on storage.objects;
create policy "Users can delete their verification documents"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'verification-documents'
    and (storage.foldername(name))[1] = auth.uid()::text
  );


-- Verification Requests Table
CREATE TABLE IF NOT EXISTS public.verification_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    verification_type VARCHAR(255) NOT NULL,
    property_address TEXT NOT NULL,
    property_title VARCHAR(255) NOT NULL,
    owner_name VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    document_urls TEXT[] DEFAULT '{}',
    status VARCHAR(50) DEFAULT 'pending', -- pending, in_progress, verified, rejected, cancelled
    verifier_notes TEXT,
    verified_by UUID REFERENCES auth.users(id),
    verified_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_verification_requests_user ON public.verification_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_verification_requests_status ON public.verification_requests(status);
CREATE INDEX IF NOT EXISTS idx_verification_requests_type ON public.verification_requests(verification_type);
CREATE INDEX IF NOT EXISTS idx_verification_requests_created ON public.verification_requests(created_at);

-- Enable RLS
ALTER TABLE public.verification_requests ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Users can view their own verification requests"
    ON public.verification_requests
    FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own verification requests"
    ON public.verification_requests
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own verification requests"
    ON public.verification_requests
    FOR UPDATE
    USING (auth.uid() = user_id);

-- Trigger
CREATE TRIGGER update_verification_requests_updated_at
    BEFORE UPDATE ON public.verification_requests
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Insert sample verification requests for testing
INSERT INTO public.verification_requests (
    user_id,
    verification_type,
    property_address,
    property_title,
    owner_name,
    description,
    document_urls,
    status
) VALUES
(
    (SELECT id FROM auth.users LIMIT 1),
    'Title Verification',
    '123 Lekki Phase 1, Lagos State',
    'Plot 45, Block C',
    'John Doe',
    'Need to verify the authenticity of the Certificate of Occupancy for this property before purchase.',
    ARRAY['https://example.com/doc1.pdf', 'https://example.com/doc2.pdf'],
    'pending'
),
(
    (SELECT id FROM auth.users LIMIT 1),
    'Ownership Verification',
    '78 Wuse II, Abuja FCT',
    'House 12, Street 5',
    'Jane Smith',
    'Verifying ownership documents for property inheritance purposes.',
    ARRAY['https://example.com/doc3.pdf'],
    'in_progress'
);

