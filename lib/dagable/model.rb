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
    # Serializes +dagable+ invocations across threads. The window between
    # +Class.new+ (which registers an anonymous descendant on +Dagable::Edge+
    # / +Dagable::Ancestry+) and +const_set+ (which names it) is a race if
    # two threads can be inside +dagable+ at once — concurrent invocations
    # could observe each other's unnamed clones in the shared descendants
    # tracker. Holding this mutex ensures at most one anonymous clone of
    # each base class exists at any instant.
    @mutex = Mutex.new

    class << self
      attr_reader :mutex
    end

    def dagable
      Dagable::Model.mutex.synchronize do
        edge_klass = const_set("Edge", Class.new(Dagable::Edge))
        ancestry_klass = const_set("Ancestry", Class.new(Dagable::Ancestry))

        configure_edge_class(edge_klass)
        configure_ancestry_class(ancestry_klass)

        include Dagable::Associations.new(edge_klass.name, ancestry_klass.name)
        include Dagable::InstanceMethods

        after_create :create_self_ancestry_row
      end
    end

    private

    # Configure the edge subclass after it has been named via +const_set+,
    # so +belongs_to+ reflections and +table_name+ are registered against a
    # class with a stable name rather than an anonymous placeholder.
    def configure_edge_class(klass)
      klass.table_name = "#{table_name}_edges"
      klass.belongs_to :parent, class_name: name, inverse_of: :child_edges
      klass.belongs_to :child, class_name: name, inverse_of: :parent_edges
    end

    def configure_ancestry_class(klass)
      klass.table_name = "#{table_name}_ancestries"
      klass.belongs_to :predecessor, class_name: name, inverse_of: :successor_connections
      klass.belongs_to :successor, class_name: name, inverse_of: :predecessor_connections
    end
  end
end
