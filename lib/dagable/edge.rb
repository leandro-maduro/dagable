# frozen_string_literal: true

module Dagable
  # Abstract base class for direct edge records. Each dagable model gets a
  # concrete subclass (e.g. +Category::Edge+) backed by +{table}_edges+.
  #
  # An edge represents a single direct parent-child relationship. When an edge
  # is created, +link_ancestries+ must be called to update the transitive
  # closure in the ancestry table.
  class Edge < ActiveRecord::Base
    self.abstract_class = true

    # Materializes all transitive ancestry rows implied by this edge.
    #
    # For an edge (parent -> child), this computes the cross product of all
    # predecessors of the parent with all successors of the child, and inserts
    # an ancestry row for each pair. The depth is calculated as the sum of the
    # predecessor's depth to the parent + the child's depth to the successor + 1.
    #
    # This is safe to call multiple times — existing ancestry rows are skipped
    # via +find_or_create_by!+.
    def link_ancestries
      ancestry_class = self.class.module_parent.const_get("Ancestry")

      predecessor_rows = ancestry_class.where(successor_id: parent_id)
      successor_rows = ancestry_class.where(predecessor_id: child_id)

      predecessor_rows.each do |pred|
        successor_rows.each { |succ| upsert_ancestry(ancestry_class, pred, succ) }
      end
    end

    private

    def upsert_ancestry(ancestry_class, pred, succ)
      ancestry_class.find_or_create_by!(
        predecessor_id: pred.predecessor_id,
        successor_id: succ.successor_id
      ) do |row|
        row.depth = pred.depth + succ.depth + 1
      end
    end
  end
end
