# frozen_string_literal: true

module Dagable
  # Abstract base class for direct edge records. Each dagable model gets a
  # concrete subclass (e.g. +Category::Edge+) backed by +{table}_edges+.
  #
  # An edge represents a single direct parent-child relationship. When an edge
  # is created, +link_ancestries+ must be called to update the transitive
  # paths in the ancestry table.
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
    # via +INSERT ... ON CONFLICT DO NOTHING+.
    def link_ancestries
      ancestry_class = self.class.module_parent.const_get("Ancestry")
      records = ancestry_records(ancestry_class)

      ancestry_class.insert_all(records, unique_by: %i[predecessor_id successor_id]) if records.any?
    end

    private

    # Builds the ancestry rows implied by this edge as a cross product.
    #
    # For an edge P -> C, every predecessor of P must be linked to every
    # successor of C (including P and C themselves, via their depth-0 rows).
    #
    # == Example
    #
    # Given the chain A → B and a new edge B → C:
    #
    #   predecessor_rows (ancestry rows ending at B):
    #     { predecessor_id: A, successor_id: B, depth: 1 }
    #     { predecessor_id: B, successor_id: B, depth: 0 }  ← self-row
    #
    #   successor_rows (ancestry rows starting at C):
    #     { predecessor_id: C, successor_id: C, depth: 0 }  ← self-row
    #
    #   cross product produces:
    #     { predecessor_id: A, successor_id: C, depth: 1 + 0 + 1 = 2 }
    #     { predecessor_id: B, successor_id: C, depth: 0 + 0 + 1 = 1 }
    #
    # @param ancestry_class [Class] the concrete Ancestry subclass
    # @return [Array<Hash>] attribute hashes ready for +insert_all+
    def ancestry_records(ancestry_class)
      predecessor_rows = ancestry_class.where(successor_id: parent_id).to_a
      successor_rows = ancestry_class.where(predecessor_id: child_id).to_a

      predecessor_rows.flat_map do |pred|
        successor_rows.map do |succ|
          { predecessor_id: pred.predecessor_id, successor_id: succ.successor_id, depth: pred.depth + succ.depth + 1 }
        end
      end
    end
  end
end
