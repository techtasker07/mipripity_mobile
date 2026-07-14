# Database Schema

This folder contains the SQL schema files used by the Mipripity Mobile application.

The current database scope covers investment services, consultations, and property verification.

## Schema Files

### `investment_schema.sql`

Covers the investment section of the platform.

Tables:

* `investment_plans`
* `investment_proposals`

Included components:

* Investment plan records
* User investment proposals
* Supporting indexes
* Row Level Security policies
* Five sample investment plans
* Automatic `updated_at` timestamp handling
* Shared `update_updated_at_column()` function

### `consultation_schema.sql`

Covers consultant profiles and consultation bookings.

Tables:

* `consultants`
* `consultations`

Included components:

* Consultant profile records
* Consultation booking records
* Supporting indexes
* Row Level Security policies
* Five sample consultant profiles
* Automatic `updated_at` timestamp handling

### `verification_schema.sql`

Covers property verification requests.

Tables:

* `verification_requests`

Included components:

* Property verification records
* Request status tracking
* Supporting indexes
* Row Level Security policies
* Two sample verification requests
* Automatic `updated_at` timestamp handling

## Database Tables

### `investment_plans`

Stores investment opportunities created by vendors.

Main data areas include:

* Investment title
* Property information
* Investment amount
* Expected returns
* Investment duration
* Availability status
* Vendor information
* Creation and update timestamps

### `investment_proposals`

Stores investment applications submitted by users.

Main data areas include:

* User information
* Selected investment plan
* Proposed investment amount
* Application status
* Supporting details
* Submission date
* Update history

### `consultants`

Stores consultant profiles and professional information.

Main data areas include:

* Consultant name
* Profile information
* Area of specialisation
* Experience
* Availability
* Consultation fees
* Rating information
* Profile status

### `consultations`

Stores consultation bookings made by users.

Main data areas include:

* User information
* Consultant information
* Booking date
* Consultation time
* Consultation type
* Booking status
* User notes
* Consultation outcome

### `verification_requests`

Stores property verification requests submitted through the app.

Main data areas include:

* User information
* Property details
* Property location
* Verification category
* Request status
* Assigned verification officer
* Supporting documents
* Verification findings
* Submission and completion dates

## Row Level Security

Row Level Security is enabled across the database tables.

### Investment Plans

* Public access to active investment plans
* Vendor access to owned investment plans
* Vendor control over owned records

### Investment Proposals

* User access to personal investment proposals
* User control over personal submissions
* Restricted access to other users’ proposals

### Consultants

* Public access to available consultant profiles
* Consultant access to personal profile records
* Consultant control over profile updates

### Consultations

* User access to personal consultation bookings
* Consultant access to assigned consultation records
* Restricted access to unrelated bookings

### Verification Requests

* User access to personal verification requests
* User control over submitted requests
* Restricted access to other users’ records

## Sample Data

The schema includes development records for testing the main app flows.

Included records:

* Five Nigerian property investment plans
* Five consultant profiles with different specialisations
* Two property verification requests with different statuses

The sample data supports:

* Investment screen testing
* Consultant listing testing
* Consultation booking flows
* Verification status testing
* Supabase query testing
* Row Level Security testing

## Schema Order

The schema files follow this dependency order:

1. `investment_schema.sql`
2. `consultation_schema.sql`
3. `verification_schema.sql`

The investment schema contains the shared timestamp function used by the remaining schema files.

## Supabase CLI Commands

```bash
cd mipripity_mobile

supabase db push --file database_schema/investment_schema.sql
supabase db push --file database_schema/consultation_schema.sql
supabase db push --file database_schema/verification_schema.sql
```

## PostgreSQL Commands

```bash
psql -h <your-supabase-host> -U postgres -d postgres -f database_schema/investment_schema.sql
psql -h <your-supabase-host> -U postgres -d postgres -f database_schema/consultation_schema.sql
psql -h <your-supabase-host> -U postgres -d postgres -f database_schema/verification_schema.sql
```

## Database Checks

### Available Tables

```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name IN (
  'investment_plans',
  'investment_proposals',
  'consultants',
  'consultations',
  'verification_requests'
);
```

### Sample Record Counts

```sql
SELECT COUNT(*) FROM investment_plans;
SELECT COUNT(*) FROM consultants;
SELECT COUNT(*) FROM verification_requests;
```

### Row Level Security Policies

```sql
SELECT tablename, policyname
FROM pg_policies
WHERE schemaname = 'public';
```

## Database Dependencies

The database setup depends on:

* Supabase PostgreSQL
* Supabase Authentication
* Row Level Security
* Valid user IDs
* Public schema access
* Supabase API credentials
* Matching Flutter data models
* Matching provider queries

## Application Integration

The database supports the following application sections:

### Investment

* Investment plan listing
* Investment details
* Proposal submission
* Proposal status tracking
* Vendor-owned investment records

### Consultation

* Consultant listing
* Consultant details
* Consultation booking
* Booking status tracking
* Consultant availability

### Property Verification

* Verification request submission
* Request status tracking
* Verification history
* Supporting property details
* Verification findings

## Error References

### `relation already exists`

Indicates that the referenced table or database object already exists.

### `permission denied`

Indicates insufficient database privileges for the attempted operation.

### `function update_updated_at_column() does not exist`

Indicates that the shared timestamp function has not been created.

### Empty Application Data

Possible causes include:

* Invalid Supabase credentials
* Missing database records
* User authentication failure
* Row Level Security restrictions
* Incorrect query filters
* Table or column name mismatches
* Supabase API connection failure

## Database Monitoring

Relevant monitoring areas include:

* Supabase SQL output
* Database logs
* API logs
* Authentication sessions
* Row Level Security policies
* Flutter debug output
* Supabase connection settings

## Project Information

**Application:** Mipripity Mobile
**Database:** Supabase PostgreSQL
**Schema:** Public
**Main modules:** Investment, Consultation, Property Verification
**Security:** Row Level Security
**Sample data:** Included
**Timestamp handling:** Automatic
