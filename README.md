# StrongMind Activity Tracker

A Rails application that ingests GitHub Push events for analysis and monitoring. This service runs unattended, enriches event data with actor and repository information, and stores everything in PostgreSQL for future querying.

## Quick Start

### Prerequisites
- Docker Desktop installed
- Git for cloning the repository

### Start the System

```bash
# Clone the repository
git clone <repository-url>
cd strong_mind_activity_tracker

# Start all services
docker compose up --build

# The system will be available at http://localhost:3000
# Database will be automatically prepared
```

### Run Ingestion

```bash
# Single ingestion cycle
docker compose run --rm ingest

# For continuous ingestion, run the command in a loop or use cron:
while true; do
  docker compose run --rm ingest
  sleep 60
done
```

### Run Tests

```bash
# Run all tests
docker compose run --rm test

# Run specific test files
docker compose run --rm test bundle exec rspec spec/services/

# Run with verbose output
docker compose run --rm test bundle exec rspec --format documentation
```

## System Architecture

### Components
- **Rails API**: Core application with data models and ingestion logic
- **PostgreSQL**: Database for persistent storage
- **GitHubIngestionService**: Handles API communication and data processing
- **Rake Tasks**: Commands for manual and automated ingestion

### Data Models
- **Actor**: GitHub users who perform actions
- **Repository**: GitHub repositories where actions occur
- **Organization**: GitHub organizations (optional)
- **PushEvent**: Core event data with raw and structured fields

### Key Features
- **Smart Pagination**: Stops fetching when no new events found
- **ETag Handling**: Avoids unnecessary API calls using HTTP caching
- **Rate Limit Awareness**: Respects GitHub's 60/hour unauthenticated limit
- **Idempotent Processing**: Prevents duplicate events
- **Comprehensive Logging**: Full observability and debugging support

## How to Verify It's Working

### 1. Check Logs

```bash
# View ingestion logs
docker compose logs -f ingest

# Expected log output:
# "✅ Single ingestion complete: X processed, Y failed"
# "Created PushEvent 1234567890 for username in repo/name"
```

### 2. Check Database Tables

```bash
# Connect to database
docker compose exec db psql -U postgres -d strong_mind_activity_tracker_development

# Verify data exists
SELECT COUNT(*) FROM push_events;
SELECT COUNT(*) FROM actors;
SELECT COUNT(*) FROM repositories;

# Sample query to see recent events
SELECT 
  pe.github_id,
  a.login as actor_login,
  r.name as repository_name,
  pe.ref,
  pe.event_created_at
FROM push_events pe
JOIN actors a ON pe.actor_id = a.id
JOIN repositories r ON pe.repository_id = r.id
ORDER BY pe.event_created_at DESC
LIMIT 10;
```

### 3. Expected Timeline

- **Initial Setup**: 2-3 minutes for Docker build and database preparation
- **First Ingestion**: 30-60 seconds to fetch and process events
- **Subsequent Ingestions**: 5-10 seconds (ETag caching)
- **Test Results**: All 29 tests should pass within 30 seconds

### 4. API Verification

```bash
# Test the service directly (optional)
docker compose run --rm app bundle exec rails console

# In Rails console:
service = GitHubIngestionService.new
result = service.ingest
puts "Processed: #{result[:processed]}, Failed: #{result[:failed]}"
```

## Configuration

### Environment Variables
- `RAILS_ENV`: Set to 'development' or 'test' automatically by Docker
- `DATABASE_URL`: PostgreSQL connection string (configured in docker-compose)
- `RAILS_MASTER_KEY`: Required for Rails credentials (generate with `rails credentials:edit`)

### GitHub API Settings
- **Endpoint**: https://api.github.com/events
- **Authentication**: None (unauthenticated requests)
- **Rate Limit**: 60 requests/hour per IP address
- **Polling Interval**: 60 seconds (respects GitHub's X-Poll-Interval header)

## Development

### Local Development (without Docker)

```bash
# Install dependencies
bundle install

# Setup database
rails db:create db:migrate

# Run tests
bundle exec rspec

# Run ingestion
bundle exec rake github:ingest_once
```

### Adding New Tests

```bash
# Generate model tests
rails generate rspec:model ModelName

# Generate service tests
# Create manually in spec/services/

# Run specific tests
bundle exec rspec spec/services/github_ingestion_service_spec.rb
```

### Database Schema

```sql
-- Actors table
CREATE TABLE actors (
  id SERIAL PRIMARY KEY,
  github_id INTEGER UNIQUE NOT NULL,
  login VARCHAR(255) NOT NULL,
  display_login VARCHAR(255),
  gravatar_id VARCHAR(255),
  github_url TEXT,
  avatar_url TEXT,
  created_at TIMESTAMP, updated_at TIMESTAMP
);

-- Repositories table  
CREATE TABLE repositories (
  id SERIAL PRIMARY KEY,
  github_id INTEGER UNIQUE NOT NULL,
  name VARCHAR(255) NOT NULL,
  github_url TEXT,
  organization_id INTEGER,
  created_at TIMESTAMP, updated_at TIMESTAMP
);

-- Push Events table
CREATE TABLE push_events (
  id SERIAL PRIMARY KEY,
  github_id VARCHAR(255) UNIQUE NOT NULL,
  actor_id INTEGER REFERENCES actors(id),
  repository_id INTEGER REFERENCES repositories(id),
  organization_id INTEGER REFERENCES organizations(id),
  push_id BIGINT NOT NULL,
  ref VARCHAR(255),
  head VARCHAR(255),
  before VARCHAR(255),
  raw_payload JSONB,
  event_created_at TIMESTAMP,
  created_at TIMESTAMP, updated_at TIMESTAMP
);
```

## Troubleshooting

### Common Issues

**Docker Build Fails**
```bash
# Clear Docker cache
docker system prune -f
docker compose build --no-cache
```

**Database Connection Errors**
```bash
# Restart database
docker compose restart db

# Check database health
docker compose exec db pg_isready -U postgres
```

**Tests Fail with API Errors**
```bash
# Tests use WebMock to prevent real API calls
# If tests hit real GitHub API, check WebMock configuration:
# spec/rails_helper.rb should include: require 'webmock/rspec'
```

**Ingestion Shows 0 Events**
```bash
# This is normal for first run or when no new events exist
# Check ETag caching:
docker compose run --rm app bundle exec rails console
# GitHubIngestionService.new.instance_variable_get(:@etags)
```

### Performance Monitoring

```bash
# Monitor Docker resource usage
docker stats

# View real-time logs
docker compose logs -f

# Check database size
docker compose exec db psql -U postgres -c "\dt+"
```

## Design Decisions

See [DESIGN_BRIEF.md](DESIGN_BRIEF.md) for detailed architecture decisions, tradeoffs, and future enhancement considerations.

## License

This project is part of the StrongMind Full Stack Developer technical assessment.
