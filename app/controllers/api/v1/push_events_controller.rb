module Api
  module V1
    class PushEventsController < ApplicationController
      before_action :set_push_event, only: [:show]

      # GET /api/v1/push_events
      def index
        push_events = PushEvent
          .recent
          .limit(params.fetch(:limit, 50).to_i.clamp(1, 200))
          .offset(params.fetch(:offset, 0).to_i)

        push_events = push_events.where(repository_identifier: params[:repo])   if params[:repo].present?
        push_events = push_events.where(actor_login: params[:actor])             if params[:actor].present?
        push_events = push_events.where(enrichment_status: params[:status])      if params[:status].present?

        render json: {
          data:  push_events.map { |e| serialize(e) },
          meta:  { total: PushEvent.count, returned: push_events.size }
        }
      end

      # GET /api/v1/push_events/:id
      def show
        render json: { data: serialize(@push_event, include_raw: true) }
      end

      private

      def set_push_event
        @push_event = PushEvent.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Not found" }, status: :not_found
      end

      def serialize(event, include_raw: false)
        result = {
          id:                    event.id,
          github_event_id:       event.github_event_id,
          repository_identifier: event.repository_identifier,
          push_id:               event.push_id,
          ref:                   event.ref,
          head:                  event.head,
          before:                event.before,
          commit_count:          event.commit_count,
          actor_login:           event.actor_login,
          enrichment_status:     event.enrichment_status,
          enriched_at:           event.enriched_at,
          created_at:            event.created_at,
          actor: event.actor && {
            login:        event.actor.login,
            display_name: event.actor.display_name,
            avatar_url:   event.actor.avatar_url,
            html_url:     event.actor.html_url
          },
          repository: event.repository && {
            full_name:    event.repository.full_name,
            language:     event.repository.language,
            stars:        event.repository.stargazers_count,
            html_url:     event.repository.html_url
          }
        }

        result[:raw_payload] = event.raw_payload if include_raw
        result
      end
    end
  end
end