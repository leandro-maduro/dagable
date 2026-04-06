# frozen_string_literal: true

module Dagable
  # A dynamic module that, when included into an ActiveRecord model, declares
  # all +has_many+ associations needed for the DAG. Constructed with the class
  # names of the concrete Edge and Ancestry subclasses.
  #
  # == Declared associations
  #
  # Edge associations (direct relationships):
  # - +parent_edges+ / +parents+ — direct parent records via the edge table
  # - +child_edges+  / +children+ — direct child records via the edge table
  #
  # Ancestry associations (raw ancestry table rows):
  # - +predecessor_connections+ — ancestry rows where this node is the successor
  # - +successor_connections+   — ancestry rows where this node is the predecessor
  #
  # Traversal methods (+predecessors+, +successors+, +self_and_predecessors+,
  # +self_and_successors+) are provided by +Dagable::InstanceMethods+ instead
  # of +has_many :through+ to correctly exclude self-referential rows.
  class Associations < Module
    attr_reader :edge_class, :ancestry_class

    def initialize(edge_class, ancestry_class)
      super()

      @edge_class = edge_class
      @ancestry_class = ancestry_class
    end

    def included(base)
      base.has_many :parent_edges, class_name: edge_class, foreign_key: :child_id, dependent: :destroy,
                                   inverse_of: :child
      base.has_many :parents, through: :parent_edges

      base.has_many :child_edges, class_name: edge_class, foreign_key: :parent_id, dependent: :destroy,
                                  inverse_of: :parent
      base.has_many :children, through: :child_edges

      base.has_many :predecessor_connections,
                    class_name: ancestry_class,
                    foreign_key: :successor_id,
                    dependent: :destroy,
                    inverse_of: :successor

      base.has_many :successor_connections,
                    class_name: ancestry_class,
                    foreign_key: :predecessor_id,
                    dependent: :destroy,
                    inverse_of: :predecessor
    end
  end
end
