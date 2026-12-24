require "test_helper"

# Capybara 3.40 resets the browser by clearing the storage of origin "*", which
# Chrome 159 no longer takes: clear the one origin the tests visit instead.
Capybara::Selenium::Driver::ChromeDriver.prepend(Module.new do
  # For an element of a page that has just gone, Chrome 159 can answer "unknown
  # error" where it used to say "stale": look again in the new page.
  def invalid_element_errors
    [ *super, Selenium::WebDriver::Error::UnknownError ]
  end

  private
    def execute_cdp(command, params = {})
      if params[:origin] == "*"
        super(command, params.merge(origin: Capybara.current_session.server.base_url))
      else
        super
      end
    end
end)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  setup do
    Capybara.enable_aria_label = true

    # A page still loading when the last test ended can sign the browser back in
    # after Capybara cleared it. By now the server has answered everything.
    page.driver.browser.execute_cdp("Network.clearBrowserCookies")
  end

  teardown do
    assert_no_js_errors verify: false
    # assert_no_console_messages
  end

  def assert_no_js_errors(verify: true)
    errors = JSON.parse(evaluate_script("JSON.stringify(window.errorTracker?.errors || false)"))

    assert errors.empty?, errors.map { |error| error["stack"] }.join("\n\n") if errors
  end

  def assert_no_console_messages(level = nil) # "SEVERE"
    logs = page.driver.browser.logs.get(:browser)
    logs = logs.select { |log| log.level == level } if level
    assert logs.empty?, "Unexpected console messages:\n" + logs.map(&:message).join("\n\n")
  end

  def open_accordion(data_attribute)
    # Locate the accordion using the data attribute selector
    accordion = find("details[data-accordion=\"#{data_attribute}\"]")
    accordion.click

    assert_selector "details[open][data-accordion=\"#{data_attribute}\"]"
  end
end
