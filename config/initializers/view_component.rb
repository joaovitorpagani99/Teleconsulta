# frozen_string_literal: true

if Rails.env.development?
  Rails.application.config.view_component.previews.enabled = true
end
