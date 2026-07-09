# frozen_string_literal: true

RSpec.describe Dagable::MigrationHelpers do
  let(:connection) { ActiveRecord::Base.connection }

  describe "primary-key type propagation" do
    def run_migration(&)
      migration = Class.new(ActiveRecord::Migration[8.1]) do
        include Dagable::MigrationHelpers

        define_method(:change, &)
      end
      ActiveRecord::Migration.suppress_messages { migration.new.migrate(:up) }
    end

    after do
      %w[string_nodes_ancestries string_nodes_edges string_nodes
         int_nodes_ancestries int_nodes_edges int_nodes].each do |table|
        connection.drop_table(table, if_exists: true)
      end
    end

    it "mirrors a string (uuid-style) primary key onto edge and ancestry columns" do
      run_migration do
        create_table :string_nodes, id: :string do |t|
          t.string :name
        end
        create_dagable_tables(:string_nodes)
      end

      edge_parent = connection.columns("string_nodes_edges").find { |c| c.name == "parent_id" }
      ancestry_predecessor = connection.columns("string_nodes_ancestries").find do |c|
        c.name == "predecessor_id"
      end
      source_pk = connection.columns("string_nodes").find { |c| c.name == "id" }

      aggregate_failures do
        expect(edge_parent.sql_type).to eq(source_pk.sql_type)
        expect(ancestry_predecessor.sql_type).to eq(source_pk.sql_type)
      end
    end

    it "mirrors an integer primary key onto edge and ancestry columns" do
      run_migration do
        create_table :int_nodes do |t|
          t.string :name
        end
        create_dagable_tables(:int_nodes)
      end

      edge_child = connection.columns("int_nodes_edges").find { |c| c.name == "child_id" }
      source_pk = connection.columns("int_nodes").find { |c| c.name == "id" }

      expect(edge_child.sql_type.downcase).to eq(source_pk.sql_type.downcase)
    end
  end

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
