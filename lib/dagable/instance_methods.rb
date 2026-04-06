# frozen_string_literal: true

module Dagable
  # Instance methods mixed into every dagable model. Provides the public API
  # for managing edges and traversing the DAG.
  module InstanceMethods
    # Adds +parent+ as a direct parent of this node. Creates the edge record
    # and updates the ancestry table with all implied transitive paths.
    #
    # @param parent [ActiveRecord::Base] the node to add as parent
    # @raise [Dagable::Errors::CyclicAssociation] if adding this edge would
    #   create a cycle (including self-referential edges)
    def add_parent(parent)
      ActiveRecord::Base.transaction do
        raise Errors::CyclicAssociation.new(parent, self) if self_and_successors.exists?(id: parent.id)

        edge = parent_edges.find_or_create_by!(parent_id: parent.id)
        edge.link_ancestries
      end
    end

    # Adds +child+ as a direct child of this node. Creates the edge record
    # and updates the ancestry table with all implied transitive paths.
    #
    # @param child [ActiveRecord::Base] the node to add as child
    # @raise [Dagable::Errors::CyclicAssociation] if adding this edge would
    #   create a cycle (including self-referential edges)
    def add_child(child)
      ActiveRecord::Base.transaction do
        raise Errors::CyclicAssociation.new(self, child) if self_and_predecessors.exists?(id: child.id)

        edge = child_edges.find_or_create_by!(child_id: child.id)
        edge.link_ancestries
      end
    end

    # Removes +child+ as a direct child of this node. Deletes the edge record
    # and rebuilds the ancestry table for the entire graph.
    #
    # @param child [ActiveRecord::Base] the child node to disconnect
    def remove_child(child)
      ActiveRecord::Base.transaction do
        child_edges.where(child_id: child.id).delete_all
        rebuild_ancestries
      end
    end

    # Removes +parent+ as a direct parent of this node. Deletes the edge
    # record and rebuilds the ancestry table for the entire graph.
    #
    # @param parent [ActiveRecord::Base] the parent node to disconnect
    def remove_parent(parent)
      ActiveRecord::Base.transaction do
        parent_edges.where(parent_id: parent.id).delete_all
        rebuild_ancestries
      end
    end

    # Returns this node and all its transitive descendants as an
    # +ActiveRecord::Relation+ via a single ancestry table JOIN.
    #
    # @return [ActiveRecord::Relation]
    def self_and_successors
      ancestry_table = ancestry_class.table_name
      model_table = self.class.table_name

      self.class
          .joins("INNER JOIN #{ancestry_table} ON #{ancestry_table}.successor_id = #{model_table}.id")
          .where("#{ancestry_table}.predecessor_id = ?", id)
    end

    # Returns this node and all its transitive ancestors as an
    # +ActiveRecord::Relation+ via a single ancestry table JOIN.
    #
    # @return [ActiveRecord::Relation]
    def self_and_predecessors
      ancestry_table = ancestry_class.table_name
      model_table = self.class.table_name

      self.class
          .joins("INNER JOIN #{ancestry_table} ON #{ancestry_table}.predecessor_id = #{model_table}.id")
          .where("#{ancestry_table}.successor_id = ?", id)
    end

    # Returns all transitive descendants (excluding self) as an
    # +ActiveRecord::Relation+.
    #
    # @return [ActiveRecord::Relation]
    def successors
      ancestry_table = ancestry_class.table_name
      model_table = self.class.table_name

      self.class
          .joins("INNER JOIN #{ancestry_table} ON #{ancestry_table}.successor_id = #{model_table}.id")
          .where("#{ancestry_table}.predecessor_id = ? AND #{ancestry_table}.depth > 0", id)
    end

    # Returns all transitive ancestors (excluding self) as an
    # +ActiveRecord::Relation+.
    #
    # @return [ActiveRecord::Relation]
    def predecessors
      ancestry_table = ancestry_class.table_name
      model_table = self.class.table_name

      self.class
          .joins("INNER JOIN #{ancestry_table} ON #{ancestry_table}.predecessor_id = #{model_table}.id")
          .where("#{ancestry_table}.successor_id = ? AND #{ancestry_table}.depth > 0", id)
    end

    private

    def edge_class = self.class.const_get("Edge")

    def ancestry_class = self.class.const_get("Ancestry")

    # Callback: inserts the self-referential ancestry row (depth 0) for this
    # node. Every node must have one for the JOIN-based traversal to work.
    def create_self_ancestry_row
      ancestry_class.find_or_create_by!(
        predecessor_id: id,
        successor_id: id
      ) { |row| row.depth = 0 }
    end

    # Rebuilds the entire ancestry table from direct edges. Deletes all
    # non-self rows and replays +link_ancestries+ on every edge.
    def rebuild_ancestries
      ancestry = ancestry_class
      ancestry.where.not(depth: 0).delete_all
      edge_class.find_each(&:link_ancestries)
    end
  end
end
