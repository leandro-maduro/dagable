# frozen_string_literal: true

module Dagable
  module Migrations
    # Convenience methods for seeding dagable records inside migrations or
    # seed files. Wraps creation and edge wiring in a single transaction.
    #
    # == Usage
    #
    #   Dagable::Migrations::Helper.create_dagable_item(
    #     Category,
    #     { name: "Electronics" },
    #     children: [phones, laptops],
    #   )
    module Helper
      module_function

      # Creates a dagable record and wires up parent/child edges in one
      # transaction.
      #
      # @param model [Class] the dagable ActiveRecord model class
      # @param attributes [Hash] attributes to pass to +model.create!+
      # @param parents [Array] parent nodes or IDs to attach
      # @param children [Array] child nodes or IDs to attach
      # @return [ActiveRecord::Base] the created record
      def create_dagable_item(model, attributes, parents: [], children: [])
        ActiveRecord::Base.transaction do
          item = model.create!(attributes)

          Array(parents).each { |parent| item.add_parent(retrieve_item(model, parent)) }
          Array(children).each { |child| item.add_child(retrieve_item(model, child)) }

          item
        end
      end

      # Resolves a reference to a dagable record. Accepts either a model
      # instance or an ID (integer or UUID/string).
      #
      # @param model [Class] the dagable ActiveRecord model class
      # @param reference [ActiveRecord::Base, Integer, String] the record or its ID
      # @return [ActiveRecord::Base]
      # @raise [ArgumentError] if the reference type is unsupported
      def retrieve_item(model, reference)
        case reference
        when model then reference
        when Integer, String then model.find(reference)
        else raise ArgumentError, "Invalid dagable item reference"
        end
      end
    end
  end
end
