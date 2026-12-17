require "test_helper"

class DeleteExpiredDocumentsJobTest < ActiveJob::TestCase
  test "expired documents are deleted and their statistics are kept" do
    statistic = DocumentStatistic.create!(source: "app", mime_type: "application/pdf")
    document = Document.create!(parameters: {}, document_statistic: statistic)
    travel 25.hours do
      DeleteExpiredDocumentsJob.perform_now
    end
    assert_not Document.exists?(document.id)
    assert DocumentStatistic.exists?(statistic.id)
  end
end
