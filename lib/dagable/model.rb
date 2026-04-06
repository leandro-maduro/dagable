# frozen_string_literal: true

module Dagable
  # Provides the +dagable+ class method that activates DAG behaviour on an
  # ActiveRecord model. Extend this module in your model, then call +dagable+
  # to set up edge and ancestry classes, associations, and instance methods.
  #
  # == Usage
  #
  #   class Category < ActiveRecord::Base
  #     extend Dagable::Model
  #
  #     dagable
  #   end
  #
  # Calling +dagable+ will:
  #
  # 1. Define +Category::Edge+ (subclass of +Dagable::Edge+) backed by
  #    +categories_edges+
  # 2. Define +Category::Ancestry+ (subclass of +Dagable::Ancestry+) backed by
  #    +categories_ancestries+
  # 3. Include +Dagable::Associations+ setting up +has_many+ relationships for
  #    edges and ancestry connections
  # 4. Include +Dagable::InstanceMethods+ providing +add_child+, +add_parent+,
  #    traversal methods, etc.
  # 5. Register an +after_create+ callback to insert the self-referential
  #    ancestry row (depth 0) for every new record
  module Model
    def dagable
      const_set("Edge", edge_class_definition)
      const_set("Ancestry", ancestry_class_definition)

      include Dagable::Associations.new(const_get("Edge").name, const_get("Ancestry").name)
      include Dagable::InstanceMethods

      after_create :create_self_ancestry_row
      after_destroy :rebuild_ancestries
    end

    private

    def edge_class_definition
      klass_name = name
      table = "#{table_name}_edges"

      Class.new(Dagable::Edge) do
        self.table_name = table

        belongs_to :parent, class_name: klass_name, inverse_of: :child_edges
        belongs_to :child, class_name: klass_name, inverse_of: :parent_edges
      end
    end

    def ancestry_class_definition
      klass_name = name
      table = "#{table_name}_ancestries"

      Class.new(Dagable::Ancestry) do
        self.table_name = table

        belongs_to :predecessor, class_name: klass_name, inverse_of: :successor_connections
        belongs_to :successor, class_name: klass_name, inverse_of: :predecessor_connections
      end
    end
  end
end
