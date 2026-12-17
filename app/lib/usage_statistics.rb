# Anonymous usage statistics of uploaded and signed documents, see README
module UsageStatistics
  extend self

  # The values avm-service knows. It ignores others, and so do the statistics, because clients can send any text.
  LEVELS = %w[XAdES_BASELINE_B XAdES_BASELINE_T CAdES_BASELINE_B CAdES_BASELINE_T PAdES_BASELINE_B PAdES_BASELINE_T B T].freeze
  CONTAINERS = %w[ASiC_E ASiC_S].freeze

  # Records an uploaded document. Errors are only logged, so that they never fail the upload.
  def record_upload(document, user_agent:, mime_type:)
    statistic = DocumentStatistic.create!(
      source: source_for(user_agent),
      mime_type: mime_type.split(";").first.strip.downcase,
      level: parameter(document, "level", LEVELS),
      container: parameter(document, "container", CONTAINERS)
    )
    document.update_column(:document_statistic_id, statistic.id)
    statistic
  rescue StandardError => e
    log_error(e)
  end

  # Records a signature of a document. Documents uploaded before the statistics have none to link it to.
  def record_signature(document)
    return unless document.document_statistic_id

    SignatureStatistic.create!(document_statistic_id: document.document_statistic_id, level: parameter(document, "level", LEVELS))
  rescue StandardError => e
    log_error(e)
  end

  # Which kind of client uploaded a document, from its user agent, which is not stored
  def source_for(user_agent)
    user_agent = user_agent.to_s

    if user_agent.start_with?("Dart/")
      "app"
    elsif user_agent.include?("Mozilla/")
      "browser"
    else
      "other"
    end
  end

  private

  # Only these parameters are recorded, others can contain the signer's name or parts of the document
  def parameter(document, name, known_values)
    value = document.parameters&.[](name)
    value if value.in?(known_values)
  end

  def log_error(error)
    Rails.logger.error("Usage statistics not recorded: #{error.class}: #{error.message}")
    nil
  end
end
