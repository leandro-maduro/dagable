# frozen_string_literal: true

RSpec.describe Dagable::MigrationHelpers do
  let(:connection) { ActiveRecord::Base.connection }

  describe "edges table structure" do
    specify do
      columns = connection.columns("test_nodes_edges")
      column_names = columns.map(&:name)

      aggregate_failures do
        expect(column_names).to include("id", "parent_id", "child_id")

        parent_col = columns.find { |c| c.name == "parent_id" }
        expect(parent_col.null).to be_falsey

        child_col = columns.find { |c| c.name == "child_id" }
        expect(child_col.null).to be_falsey
      end
    end
  end

  describe "edges table indexes" do
    specify do
      indexes = connection.indexes("test_nodes_edges")
      composite_index = indexes.find { |i| i.columns.sort == %w[child_id parent_id] }

      aggregate_failures do
        expect(composite_index).to be_present
        expect(composite_index.unique).to be_truthy
      end
    end
  end

  describe "ancestries table structure" do
    specify do
      columns = connection.columns("test_nodes_ancestries")
      column_names = columns.map(&:name)

      aggregate_failures do
        expect(column_names).to include("id", "predecessor_id", "successor_id", "depth")

        predecessor_col = columns.find { |c| c.name == "predecessor_id" }
        expect(predecessor_col.null).to be_falsey

        successor_col = columns.find { |c| c.name == "successor_id" }
        expect(successor_col.null).to be_falsey

        depth_col = columns.find { |c| c.name == "depth" }
        expect(depth_col.null).to be_falsey
        expect(depth_col.default.to_i).to eq(0)
      end
    end
  end

  describe "ancestries table indexes" do
    specify do
      indexes = connection.indexes("test_nodes_ancestries")
      composite_index = indexes.find { |i| i.columns.sort == %w[predecessor_id successor_id] }

      aggregate_failures do
        expect(composite_index).to be_present
        expect(composite_index.unique).to be_truthy
        expect(indexes).to(be_any { |i| i.columns == ["predecessor_id"] })
        expect(indexes).to(be_any { |i| i.columns == ["successor_id"] })
      end
    end
  end
end
