# frozen_string_literal: true

require "spec_helper"

RSpec.describe Etcher::Finder do
  subject(:finder) { described_class }

  describe "#call" do
    it "answers selected constant" do
      expect(finder.call(:Transformers, :root)).to be_success(Etcher::Transformers::Root)
    end

    it "answers failure when moniker can't be found" do
      expect(finder.call(:Transformers, :bogus)).to be_failure(
        "Unable to select :bogus within transformers."
      )
    end

    it "answers failure when namespace is invalid" do
      expect(finder.call(:bogus, :json)).to be_failure("Invalid namespace: :bogus.")
    end
  end
end
