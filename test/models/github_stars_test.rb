require "test_helper"

class GithubStarsTest < ActiveSupport::TestCase
  test "remembers GitHub's count, also when GitHub later turns us away" do
    remembering do
      assert_equal 0, GithubStars.count

      github_answers(Net::HTTPOK, { stargazers_count: 42 }.to_json) { RefreshGithubStarsJob.perform_now }
      assert_equal 42, GithubStars.count

      github_answers(Net::HTTPForbidden, { message: "API rate limit exceeded" }.to_json) { RefreshGithubStarsJob.perform_now }
      assert_equal 42, GithubStars.count
    end
  end

  private
    def remembering
      original = Rails.cache
      Rails.cache = ActiveSupport::Cache::MemoryStore.new
      yield
    ensure
      Rails.cache = original
    end

    def github_answers(kind, body)
      original = Net::HTTP.method(:get_response)
      answer = kind.new("1.1", kind == Net::HTTPOK ? "200" : "403", "")
      answer.define_singleton_method(:body) { body }
      Net::HTTP.define_singleton_method(:get_response) { |*| answer }
      yield
    ensure
      Net::HTTP.define_singleton_method(:get_response, original)
    end
end
