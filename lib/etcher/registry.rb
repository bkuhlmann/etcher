# frozen_string_literal: true

require "dry/monads"
require "omni_loader"

module Etcher
  # The main component registry.
  class Registry
    include Dry::Monads[:result]

    def self.find namespace, moniker, logger: LOGGER
      case Finder.call namespace, moniker
        in Success(constant) then constant
        in Failure(message) then logger.abort message
        else logger.abort "Unable to find constant in registry."
      end
    end

    attr_reader :contract, :model, :transformers

    def initialize contract: Contract, model: Hash, loader: OmniLoader.new, transformers: []
      @contract = contract
      @model = model
      @loader = loader
      @transformers = transformers
    end

    def add_loader(kind, **)
      loader.register(kind, **)
      self
    end

    def remove_loader name
      loader.remove name
      self
    end

    def loaders = loader.to_a

    def add_transformer(kind, ...) = add(kind, :Transformers, ...)

    def remove_transformer(index) = remove index, transformers

    private

    attr_reader :loader

    def add(item, namespace, ...)
      collection = __send__ namespace.downcase

      if item.is_a? Symbol
        self.class.find(namespace, item).then { |kind| collection.append kind.new(...) }
      else
        collection.append item
      end

      self
    end

    def remove index, collection
      collection.delete_at index
      self
    end
  end
end
