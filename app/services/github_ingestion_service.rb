class GitHubIngestionService
  include HTTParty

  base_uri "https://api.github.com"

  def initialize
    @etags = {}
  end

  def ingest
    Rails.logger.info "Starting GitHub PushEvent ingestion"

    all_events = fetch_all_pages

    if all_events.empty?
      Rails.logger.info "No new events (304 Not Modified)"
      return { processed: 0, failed: 0 }
    end

    push_events = all_events.select { |event| event["type"] == "PushEvent" }

    Rails.logger.info "Fetched #{all_events.length} total events, #{push_events.length} PushEvents"
    Rails.logger.info "Event types: #{all_events.map { |e| e['type'] }.uniq.join(', ')}"

    processed = 0
    failed = 0

    push_events.each do |event|
      begin
        process_push_event(event)
        processed += 1
      rescue => e
        Rails.logger.error "Failed to process event #{event['id']}: #{e.message}"
        failed += 1
      end
    end

    Rails.logger.info "Ingestion completed: #{processed} processed, #{failed} failed"
    { processed: processed, failed: failed }
  end

  private

  def fetch_all_pages
    all_events = []
    page = 1

    loop do
      response = fetch_events_page(page)

      # Handle 304 Not Modified
      if response.code == 304
        Rails.logger.info "No new events (304 Not Modified)"
        return []
      end

      # Handle errors
      unless response.code == 200
        Rails.logger.error "GitHub API error: #{response.code} - #{response.message}"
        return all_events
      end

      events = response.parsed_response
      Rails.logger.info "Fetched page #{page}: #{events.length} events"

      # Check if this page has any new events
      new_events_on_page = events.reject { |event| PushEvent.exists?(github_id: event["id"]) }

      if page == 1
        # Page 1 is our reference - always process it
        all_events.concat(events)
        Rails.logger.info "Page 1: #{new_events_on_page.length} new events out of #{events.length} total"

        # If no new events on page 1, stop here
        if new_events_on_page.empty?
          Rails.logger.info "No new events on page 1, stopping pagination"
          break
        end
      else
        # For subsequent pages, only continue if we found new events on previous page
        if new_events_on_page.empty?
          Rails.logger.info "No new events on page #{page}, stopping pagination"
          break
        else
          Rails.logger.info "Page #{page}: #{new_events_on_page.length} new events out of #{events.length} total"
          all_events.concat(events)
        end
      end

      # Check if there are more pages
      link_header = response.headers["Link"]
      if link_header && link_header.include?('rel="next"')
        # Simple approach: increment page number
        page += 1
        Rails.logger.info "Following next page: #{page}"
      else
        Rails.logger.info "No more pages available"
        break
      end

      # Safety check to prevent infinite loops
      break if page > 10
    end

    Rails.logger.info "Smart pagination complete: fetched #{all_events.length} total events"
    all_events
  end

  def fetch_events_page(page = 1)
    headers = {
      "Accept" => "application/vnd.github+json",
      "X-GitHub-Api-Version" => "2022-11-28"
    }

    # Add ETag if we have one
    if @etags["events"]
      headers["If-None-Match"] = @etags["events"]
    end

    # Get maximum events per page (100)
    query_params = { per_page: 100, page: page }

    response = self.class.get("/events", headers: headers, query: query_params)

    # Store ETag for next request
    if response.headers["ETag"]
      @etags["events"] = response.headers["ETag"]
    end

    # Handle polling interval
    if response.headers["X-Poll-Interval"]
      @poll_interval = response.headers["X-Poll-Interval"].to_i
      Rails.logger.info "GitHub recommends polling every #{@poll_interval} seconds"
    end

    # Log pagination info
    if response.headers["Link"]
      Rails.logger.info "Pagination Link header: #{response.headers['Link']}"
    else
      Rails.logger.info "No Link header - single page response"
    end

    response
  end

  def process_push_event(event)
    # Check if already exists
    return if PushEvent.exists?(github_id: event["id"])

    # Create or find actor
    actor_data = event["actor"]
    return unless actor_data.present?

    actor = Actor.find_or_create_by(github_id: actor_data["id"]) do |a|
      a.login = actor_data["login"]
      a.display_login = actor_data["display_login"]
      a.gravatar_id = actor_data["gravatar_id"]
      a.github_url = actor_data["url"]
      a.avatar_url = actor_data["avatar_url"]
    end

    # Create or find repository
    repo_data = event["repo"]
    return unless repo_data.present?

    repository = Repository.find_or_create_by(github_id: repo_data["id"]) do |r|
      r.name = repo_data["name"]
      r.github_url = repo_data["url"]
    end

    # Create push event
    payload = event["payload"]
    return unless payload.present?

    PushEvent.create!(
      github_id: event["id"],
      actor: actor,
      repository: repository,
      push_id: payload["push_id"],
      ref: payload["ref"],
      head: payload["head"],
      before: payload["before"],
      raw_payload: event,
      event_created_at: event["created_at"]
    )

    Rails.logger.info "Created PushEvent #{event["id"]} for #{actor.login} in #{repository.name}"
  rescue => e
    Rails.logger.error "Error processing PushEvent #{event["id"]}: #{e.message}"
    Rails.logger.error "Event data: #{event.inspect}"
    raise
  end
end
