require "test_helper"
require "capybara/selenium/driver_specializations/chrome_driver"

# Chrome 159 (the ubuntu-latest runner's Chrome since mid-December 2026) refuses
# the wildcard origin Capybara 3.40's ChromeDriver#reset! sends to
# Storage.clearDataForOrigin ("invalid argument: * is not a valid URL"), so every
# system test errored in teardown. Fall back to clearing cookies plus the app
# server's own origin, which is all this app ever writes to. Drop this shim when
# a Capybara release stops sending "*". Same shim as dads-app.
module ChromeWildcardStorageClear
  private

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    server = Capybara.current_session.server
    super(cmd, params.merge(origin: server.base_url)) if server
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeWildcardStorageClear)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  DESKTOP_SIZE = [ 1400, 1000 ].freeze
  driven_by :selenium, using: :headless_chrome, screen_size: DESKTOP_SIZE

  # The browser outlives the test, so a window resize leaks into whichever test
  # runs next. Every system test starts at the desktop size the case is driven
  # at (task apps-system-tests-reset-window; the same leak turned
  # commercial-welding red under one seed).
  setup { page.driver.browser.manage.window.resize_to(*DESKTOP_SIZE) }
end
