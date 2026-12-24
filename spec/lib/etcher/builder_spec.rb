# frozen_string_literal: true

require "spec_helper"

RSpec.describe Etcher::Builder do
  subject(:builder) { described_class.new }

  describe "#initialize" do
    it "is frozen" do
      expect(builder.frozen?).to be(true)
    end
  end

  describe "#call" do
    let(:registry) { Etcher::Registry.new contract:, model: }
    let(:contract) { Dry::Schema.Params { required(:name).filled :string } }
    let(:model) { Data.define :name }

    it "answers empty hash by default" do
      expect(builder.call).to be_success({})
    end

    it "answers frozen hash by default" do
      expect(builder.call.success.frozen?).to be(true)
    end

    it "answers last loader key with multiple loaders" do
      registry = Etcher::Registry.new
      registry.add_loader :json, with: SPEC_ROOT.join("support/fixtures/one.json")
      registry.add_loader :yaml, with: SPEC_ROOT.join("support/fixtures/two.yaml")
      builder = described_class.new registry

      expect(builder.call).to be_success(name: "two")
    end

    it "answers last nested loader key with multiple loaders" do
      registry = Etcher::Registry.new
      registry.add_loader :json, with: SPEC_ROOT.join("support/fixtures/three.json")
      registry.add_loader :yaml, with: SPEC_ROOT.join("support/fixtures/four.yaml")
      builder = described_class.new registry

      expect(builder.call).to be_success(test_name: "four")
    end

    it "answers mixed keys with multiple loaders" do
      registry = Etcher::Registry.new
      registry.add_loader :json, with: SPEC_ROOT.join("support/fixtures/one.json")
      registry.add_loader :yaml, with: SPEC_ROOT.join("support/fixtures/four.yaml")
      builder = described_class.new registry

      expect(builder.call).to be_success(name: "one", test_name: "four")
    end

    it "answers last loader key with multiple loaders and overrides" do
      registry = Etcher::Registry.new
      registry.add_loader :json, with: SPEC_ROOT.join("support/fixtures/three.json")
      registry.add_loader :yaml, with: SPEC_ROOT.join("support/fixtures/four.yaml")
      builder = described_class.new registry
      result = builder.call test_name: "one", other: "two"

      expect(result).to be_success({test_name: "one", other: "two"})
    end

    it "answers failure with unknown default loader" do
      registry = Etcher::Registry.new
      registry.add_loader :bogus
      builder = described_class.new registry

      expect(builder.call).to be_failure(
        "Unknown default loader: :bogus. Use: :environment, :hash, :json, or :yaml."
      )
    end

    it "answers failure with failed transformer" do
      registry = Etcher::Registry.new
      registry.add_transformer(proc { Failure "Danger!" })
      builder = described_class.new registry

      expect(builder.call).to be_failure("Danger!")
    end

    it "answers symbol overrides" do
      attributes = {name: "test", label: "Test"}
      expect(builder.call(**attributes)).to be_success(attributes)
    end

    it "answers string overrides" do
      attributes = {"name" => "test", "label" => "Test"}
      expect(builder.call(**attributes)).to be_success(name: "test", label: "Test")
    end

    it "answers contract failure with invalid overrides" do
      builder = described_class.new registry

      expect(builder.call(label: "Test")).to be_failure(
        step: :validate,
        constant: described_class,
        payload: {name: ["is missing"]}
      )
    end

    it "answers Data record" do
      model = Data.define :name
      registry = Etcher::Registry.new(model:)
      builder = described_class.new registry

      expect(builder.call(name: "test")).to be_success(model[name: "test"])
    end

    it "answers Data argument failure" do
      registry = Etcher::Registry.new model: Data.define(:other)
      builder = described_class.new registry

      expect(builder.call(name: "test")).to eq(
        Failure(step: :model, constant: described_class, payload: "Missing keyword: :other.")
      )
    end

    it "answers Struct model" do
      model = Struct.new :name
      registry = Etcher::Registry.new(model:)
      builder = described_class.new registry

      expect(builder.call(name: "test")).to be_success(model[name: "test"])
    end

    it "answers Struct argument failure" do
      registry = Etcher::Registry.new model: Struct.new(:other)
      builder = described_class.new registry

      expect(builder.call(name: "test")).to be_failure(
        step: :model,
        constant: described_class,
        payload: "Unknown keywords: name."
      )
    end

    it "answers record for custom loaders, transforms, contract, and model" do
      registry = Etcher::Registry.new(contract:, model:)
      registry.add_loader :json, with: SPEC_ROOT.join("support/fixtures/one.json")
      registry.add_transformer(-> pairs { Success pairs.merge!(name: pairs[:name].upcase) })
      registry.add_transformer(-> pairs { Success pairs.merge!(name: "#{pairs[:name]}!") })
      builder = described_class.new registry

      expect(builder.call).to be_success(model[name: "ONE!"])
    end

    it "answers record for custom loaders, transforms, overrides, contract, and model" do
      registry = Etcher::Registry.new(contract:, model:)
      registry.add_loader :json, with: SPEC_ROOT.join("support/fixtures/one.json")
      registry.add_transformer(-> pairs { Success pairs.merge!(name: pairs[:name].upcase) })
      registry.add_transformer(-> pairs { Success pairs.merge!(name: "#{pairs[:name]}!") })
      builder = described_class.new registry

      expect(builder.call(name: "test")).to be_success(model[name: "test"])
    end
  end
end
