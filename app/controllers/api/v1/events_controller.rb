class Api::V1::EventsController < ApplicationController
  before_action :require_json_accept
  before_action :require_json_body, only: %i[create update]

  def index
    render(json: EventStore.all)
  end

  def show
    event = EventStore.find(params[:id]) or return not_found
    render(json: event)
  end

  def create
    data = parse_body or return
    data["kodas"] ||= EventStore.next_code
    errors = SchemaValidator.check(data)
    return render(json: { errors: errors }, status: :bad_request) if errors.any?
    render(json: EventStore.create(data), status: :created)
  rescue EventStore::Duplicate => e
    render(json: {error: e.message}, status: :conflict)
  end

  def update
    data = parse_body or return
    data["kodas"] = params[:id]
    errors = SchemaValidator.check(data)
    return render(json: { errors: errors }, status: :bad_request) if errors.any?
    event = EventStore.update(params[:id], data) or return not_found
    render(json: event)
  end

  def destroy
    EventStore.delete(params[:id]) ? head(:no_content) : not_found
  end

  private

  def parse_body
    JSON.parse(request.raw_post)
  rescue JSON::ParserError => e
    render(json: {errors: ["Invalid JSON: #{e.message}"]}, status: :bad_request)
    nil
  end

  def require_json_body
    return if request.media_type == "application/json"
    render(json: "Content-Type must be application/json", status: :unsupported_media_type)
  end

  def require_json_accept
    accept = request.headers["Accept"].to_s
    return if accept.blank? || accept.include?("json") || accept.include?("*/*")
    render(json: {error: "Only application/json is supported"}, status: :not_acceptable)
  end

  def not_found
    render(json: {error: "Not found"}, status: :not_found)
  end
end
