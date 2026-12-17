require "test_helper"

class DocumentStatisticTest < ActiveSupport::TestCase
  test "statistics have only the columns of the design" do
    assert_equal %w[container created_at id level mime_type source], DocumentStatistic.column_names.sort
    assert_equal %w[created_at document_statistic_id id level], SignatureStatistic.column_names.sort
  end

  test "source is app, browser or other" do
    assert_not DocumentStatistic.new(source: "phone", mime_type: "application/pdf").valid?
    assert DocumentStatistic.new(source: "other", mime_type: "application/pdf").valid?
  end

  test "deleting a document keeps its statistics" do
    statistic = DocumentStatistic.create!(source: "app", mime_type: "application/pdf")
    statistic.signature_statistics.create!(level: "PAdES_BASELINE_B")
    document = documents(:one)
    document.update!(document_statistic: statistic)

    document.destroy!

    assert DocumentStatistic.exists?(statistic.id)
    assert_equal 1, statistic.signature_statistics.count
  end
end
