# Anonymous statistic of an uploaded document, kept after the document is deleted
class DocumentStatistic < ApplicationRecord
  SOURCES = %w[app browser other].freeze

  has_many :signature_statistics

  validates :source, inclusion: { in: SOURCES }
  validates :mime_type, presence: true
end
