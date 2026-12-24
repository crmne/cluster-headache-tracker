class RefreshGithubStarsJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  def perform
    GithubStars.refresh
  end
end
