ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# Stands in for avm-service, which signs and checks the documents
class FakeAvmApi
  def validate_parameters(document, content, mimetype)
  end

  def sign(document, data_to_sign_structure, signed_data)
    {
      "documentResponse" => { "filename" => "signed.pdf", "mimeType" => "application/pdf", "content" => Base64.strict_encode64("signed") },
      "signer" => { "signedBy" => "CN=Signer", "issuedBy" => "CN=CA" }
    }
  end
end

module AvmApiTestHelper
  def use_avm_api(api)
    Avm::Environment.instance_variable_set(:@avm_api, api)
  end

  # Minitest 6 has no stub, so create! of the model fails until the block ends
  def with_failing_create(model)
    model.define_singleton_method(:create!) { |*| raise ActiveRecord::StatementInvalid, "statistics unavailable" }
    yield
  ensure
    model.singleton_class.remove_method(:create!)
  end
end

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
    include AvmApiTestHelper

    teardown { use_avm_api(nil) }
  end
end
