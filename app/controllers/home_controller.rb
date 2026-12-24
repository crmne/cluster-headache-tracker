# app/controllers/home_controller.rb
class HomeController < ApplicationController
  allow_without_health_data_consent
  allow_with_identifying_username

  def index
    @users_count = User.count
    @logs_count = HeadacheLog.count
    @github_stars = fetch_github_stars
    @sample_headache_logs = HeadacheLog.sample_logs
    @sample_charts = @sample_headache_logs.charts
  end

  def privacy_policy
  end

  def faq
  end

  def imprint
  end

  def neurologist
  end

  def cluster_headache_diary
  end

  def cluster_headache_diary_template
  end

  def headache_diary_for_neurologist
  end

  def cluster_headache_oxygen_documentation
  end

  def sample_report
    @sample_user = Struct.new(:username).new(t(".demo_patient"))
    @sample_headache_logs = HeadacheLog.sample_logs
  end

  def cluster_headache_app
  end

  def open_source_headache_tracker
  end

  def delete_account
  end

  private

  # Public pages have one indexable URL per language (/faq, /de/faq, ...),
  # so the URL alone decides the language, never the visitor's headers.
  def requested_locale
    params_locale || I18n.default_locale
  end

  def fetch_github_stars
    Rails.cache.fetch("github_stars", expires_in: 1.hour) do
      response = Net::HTTP.get(URI("https://api.github.com/repos/crmne/cluster-headache-tracker"))
      JSON.parse(response)["stargazers_count"] || 0
    rescue StandardError
      0
    end
  end
end
