require "test_helper"

class UsageStatisticsControllerTest < ActionDispatch::IntegrationTest
  setup { use_avm_api(FakeAvmApi.new) }

  test "an upload from the app is recorded" do
    document = assert_difference("DocumentStatistic.count", 1) { upload(parameters: { level: "PAdES_BASELINE_B" }) }
    assert_response :success
    statistic = document.document_statistic
    assert_equal ["app", "application/pdf", "PAdES_BASELINE_B", nil], statistic.attributes.values_at("source", "mime_type", "level", "container")
  end

  test "an empty container is recorded as none" do
    document = upload(user_agent: "Mozilla/5.0 (X11; Linux x86_64) Chrome/131.0.0.0", parameters: { level: "XAdES_BASELINE_B", container: "" })
    assert_equal ["browser", nil], document.document_statistic.attributes.values_at("source", "container")
  end

  test "an upload without parameters is recorded" do
    document = upload(user_agent: "Faraday v2.14.3")
    assert_response :success
    assert_equal ["other", nil, nil], document.document_statistic.attributes.values_at("source", "level", "container")
  end

  test "an unknown container is recorded as none" do
    document = upload(parameters: { level: "PAdES_BASELINE_B", container: "Zmluva Jána Nováka" })
    assert_equal ["PAdES_BASELINE_B", nil], document.document_statistic.attributes.values_at("level", "container")
  end

  test "an unknown level is recorded as none, also for its signatures" do
    key = SecureRandom.random_bytes(32)
    document = upload(key: key, parameters: { level: "Ján Novák, 900101/1234" })
    sign(document, key)
    assert_nil document.document_statistic.level
    assert_equal [nil], SignatureStatistic.where(document_statistic_id: document.document_statistic_id).pluck(:level)
  end

  test "an ASiC-E upload is recorded with the reduced level" do
    document = upload(payloadMimeType: "application/vnd.etsi.asic-e+zip;base64", parameters: { level: "XAdES_BASELINE_B" })
    assert_equal ["application/vnd.etsi.asic-e+zip", "B"], document.document_statistic.attributes.values_at("mime_type", "level")
  end

  test "the type of an upload with only a filename comes from its extension" do
    document = upload(document: { filename: "zmluva.PDF" }, payloadMimeType: nil)
    assert_equal "application/pdf", document.document_statistic.mime_type
  end

  test "an upload rejected by avm-service is not recorded" do
    use_avm_api(Class.new(FakeAvmApi) { def validate_parameters(*) = raise(AvmServiceBadRequestError, { code: "INVALID_PARAMETERS" }.to_json) }.new)
    assert_no_difference("DocumentStatistic.count") { upload }
    assert_response :unprocessable_entity
  end

  test "an upload succeeds when its statistic can't be written" do
    document = with_failing_create(DocumentStatistic) { assert_difference("Document.count", 1) { upload } }
    assert_response :success
    assert_nil document.document_statistic_id
  end

  test "a signature is recorded with the level at signing" do
    key = SecureRandom.random_bytes(32)
    document = upload(key: key, parameters: { level: "PAdES_BASELINE_B" })
    document.set_add_timestamp # what datatosign does with add_timestamp
    assert_difference("SignatureStatistic.count", 1) { sign(document, key) }
    assert_response :success
    signature = SignatureStatistic.find_by!(document_statistic_id: document.document_statistic_id)
    assert_equal "PAdES_BASELINE_T", signature.level
  end

  test "each signature of a document is recorded" do
    key = SecureRandom.random_bytes(32)
    document = upload(key: key)
    2.times { sign(document, key) }
    assert_equal 2, SignatureStatistic.where(document_statistic_id: document.document_statistic_id).count
  end

  test "a signature of a document without a statistic is not recorded" do
    key = SecureRandom.random_bytes(32)
    document = documents(:one)
    document.encrypt_file(key, "document.pdf", "application/pdf", Base64.strict_encode64("%PDF-1.7"))
    document.save!
    assert_no_difference("SignatureStatistic.count") { sign(document, key) }
    assert_response :success
  end

  test "a signature succeeds when its statistic can't be written" do
    key = SecureRandom.random_bytes(32)
    document = upload(key: key)
    with_failing_create(SignatureStatistic) { assert_no_difference("SignatureStatistic.count") { sign(document, key) } }
    assert_response :success
  end

  test "deleting a document keeps its statistics" do
    key = SecureRandom.random_bytes(32)
    document = upload(key: key)
    sign(document, key)
    assert_no_difference(["DocumentStatistic.count", "SignatureStatistic.count"]) do
      assert_difference("Document.count", -1) do
        delete api_v1_document_url(document), headers: { "X-Encryption-Key" => Base64.strict_encode64(key) }, as: :json
      end
    end
  end

  private

    def sign(document, key)
      post sign_api_v1_document_url(document), as: :json,
        params: { signedData: "c2lnbmVk", dataToSignStructure: { dataToSign: "ZGF0YQ==", signingTime: 1765000000000, signingCertificate: "Y2VydA==" } },
        headers: { "X-Encryption-Key" => Base64.strict_encode64(key), "Accept" => "application/json" }
    end

    def upload(key: SecureRandom.random_bytes(32), user_agent: "Dart/3.9 (dart:io)", **body)
      params = { document: { content: Base64.strict_encode64("%PDF-1.7") }, payloadMimeType: "application/pdf;base64" }.deep_merge(body)
      post api_v1_documents_url, params: params, as: :json,
        headers: { "X-Encryption-Key" => Base64.strict_encode64(key), "User-Agent" => user_agent, "Accept" => "application/json" }
      Document.find_by(id: response.parsed_body["guid"])
    end
end
