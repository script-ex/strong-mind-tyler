require_relative "../../app/services/github_ingestion_service"

namespace :github do
  desc "Ingest GitHub PushEvents"
  task ingest: :environment do
    service = GitHubIngestionService.new
    result = service.ingest

    puts "✅ Ingestion complete: #{result[:processed]} processed, #{result[:failed]} failed"
  end

  desc "Ingest once and exit"
  task ingest_once: :environment do
    service = GitHubIngestionService.new
    result = service.ingest

    puts "✅ Single ingestion complete: #{result[:processed]} processed, #{result[:failed]} failed"
  end
end
