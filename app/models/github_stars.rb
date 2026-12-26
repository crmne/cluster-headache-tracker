# The star count on the home page. A job asks GitHub for it every hour, so no
# visitor waits for GitHub to answer.
class GithubStars
  CACHE_KEY = "github_stars"
  REPOSITORY = URI("https://api.github.com/repos/crmne/cluster-headache-tracker")

  class << self
    def count
      Rails.cache.read(CACHE_KEY).to_i
    end

    # Keeps the last count when GitHub turns us away.
    def refresh
      response = Net::HTTP.get_response(REPOSITORY)

      if response.is_a?(Net::HTTPSuccess)
        Rails.cache.write(CACHE_KEY, JSON.parse(response.body)["stargazers_count"].to_i)
      end
    end
  end
end
