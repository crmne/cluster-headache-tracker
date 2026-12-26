require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get root_url
    assert_response :success
  end

  test "home page exposes ai resource links and json ld" do
    get root_url

    assert_response :success
    assert_select "link[rel='canonical'][href='https://clusterheadachetracker.com/']"
    assert_select "link[rel='alternate'][href='https://clusterheadachetracker.com/llms.txt']"
    assert_select "link[rel='alternate'][href='https://clusterheadachetracker.com/ai/page/home.md']"
    assert_select "script[type='application/ld+json']", text: /Cluster Headache Tracker/
  end

  test "shared links show the share card" do
    get root_url

    assert_select "meta[property='og:image'][content*='/assets/share-card']"
    assert_select "meta[property='og:image:alt']"
    assert_select "meta[name='twitter:image'][content*='/assets/share-card']"
  end

  test "www host redirects to apex canonical host" do
    host! "www.clusterheadachetracker.com"

    get "/not-a-real-page?utm_source=search"

    assert_response :moved_permanently
    assert_equal "https://clusterheadachetracker.com/not-a-real-page?utm_source=search", response.location
  end

  test "www host redirects paths as they came in" do
    host! "www.clusterheadachetracker.com"

    [ "/", "/cluster-headache-tracker.apk", "/a%20b", "/..%5C..%5Cwindows%5Cwin.ini", "/(X(A))/a:%E2%80%9D%E2%80%A8", "/faq?q=%7C" ].each do |path|
      get path

      assert_response :moved_permanently, path
      assert_equal "https://clusterheadachetracker.com#{path}", response.location
    end
  end

  test "public static pages are reachable" do
    public_urls = [
      faq_url,
      neurologist_url,
      cluster_headache_diary_url,
      cluster_headache_diary_template_url,
      headache_diary_for_neurologist_url,
      cluster_headache_oxygen_documentation_url,
      sample_report_url,
      cluster_headache_app_url,
      open_source_headache_tracker_url
    ]

    public_urls.each do |url|
      get url

      assert_response :success
      assert_equal "index, follow, max-image-preview:large", response.headers["X-Robots-Tag"]
    end
  end

  test "home page uses explicit tracker and diary positioning" do
    get root_url

    assert_response :success
    assert_select "title", text: "Cluster Headache Tracker & Diary | Free, Doctor-Ready Reports"
    assert_select "h1", text: /Wrestling with cluster headaches\?/
    assert_select "a[href='#{cluster_headache_diary_path}']", text: /Cluster headache diary|Diary/
  end

  test "home page is translated under language prefixes" do
    {
      "de" => "Sie kämpfen mit Clusterkopfschmerzen?",
      "it" => "Combatti con la cefalea a grappolo?",
      "es" => "¿Luchas contra la cefalea en racimos?"
    }.each do |locale, headline|
      get root_url(locale: locale)

      assert_response :success
      assert_select "html[lang='#{locale}']"
      assert_select "h1", text: /#{Regexp.escape(headline)}/
      assert_select "link[rel='canonical'][href='https://clusterheadachetracker.com/#{locale}']"
      assert_select "a[href='#{cluster_headache_diary_path(locale: locale)}']"
    end
  end

  test "home page links every language version with hreflang" do
    [ root_url, root_url(locale: "de") ].each do |url|
      get url

      assert_select "link[rel='alternate'][hreflang='en'][href='https://clusterheadachetracker.com/']"
      assert_select "link[rel='alternate'][hreflang='de'][href='https://clusterheadachetracker.com/de']"
      assert_select "link[rel='alternate'][hreflang='it'][href='https://clusterheadachetracker.com/it']"
      assert_select "link[rel='alternate'][hreflang='es'][href='https://clusterheadachetracker.com/es']"
      assert_select "link[rel='alternate'][hreflang='x-default'][href='https://clusterheadachetracker.com/']"
    end
  end

  test "home page language follows the url, not the browser" do
    get root_url, headers: { "Accept-Language" => "de-DE,de;q=0.9" }

    assert_select "html[lang='en']"
    assert_select "h1", text: /Wrestling with cluster headaches\?/
  end

  test "sample report uses real report partials with demo data" do
    get sample_report_url

    assert_response :success
    assert_select "h1", count: 1
    assert_select "h1", text: "Sample cluster headache report"
    assert_select "h2", text: "Cluster headache report"
    assert_select "h2", text: "Analysis"
    assert_select "h2", text: "All attacks"
    assert_select "#pain_chart"
    assert_select "#headache_log_entries li", minimum: 10
    assert_select "#medications_chart", text: /Oxygen.*8.*Sumatriptan.*2/m
    assert_select "#cycles_table tbody tr", count: 1
    assert_select "#attack_days_fact dd", text: /\A10 of/
  end
end
