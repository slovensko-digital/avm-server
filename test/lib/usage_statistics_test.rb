require "test_helper"

class UsageStatisticsTest < ActiveSupport::TestCase
  test "the mobile app is recognized by the Dart user agent" do
    assert_equal "app", UsageStatistics.source_for("Dart/3.9 (dart:io)")
  end

  test "browsers are recognized by Mozilla in the user agent" do
    assert_equal "browser", UsageStatistics.source_for("Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
  end

  test "other clients and a missing user agent are other" do
    assert_equal "other", UsageStatistics.source_for("Faraday v2.14.3")
    assert_equal "other", UsageStatistics.source_for("")
    assert_equal "other", UsageStatistics.source_for(nil)
  end
end
