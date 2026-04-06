# frozen_string_literal: true

module Dagable
  # Schema helpers for creating the two supporting tables that every dagable
  # model requires. Include this module in your migration class.
  #
  # == Usage
  #
  #   class CreateCategoryDag < ActiveRecord::Migration[8.1]
  #     include Dagable::MigrationHelpers
  #
  #     def change
  #       create_dagable_tables(:categories)
  #     end
  #   end
  #
  # This creates:
  # - +categories_edges+ with +parent_id+ and +child_id+ columns, a unique
  #   composite index, and foreign keys back to the source table
  # - +categories_ancestries+ with +predecessor_id+, +successor_id+, and
  #   +depth+ columns, a unique composite index, individual indexes on each
  #   foreign key, and foreign keys back to the source table
  module MigrationHelpers
    # Creates the edge and ancestry tables for the given +source_table_name+.
    #
    # @param source_table_name [Symbol, String] the table name of the dagable
    #   model (e.g. +:categories+)
    def create_dagable_tables(source_table_name)
      create_dagable_edges_table(source_table_name)
      create_dagable_ancestries_table(source_table_name)
    end

    private

    def create_dagable_edges_table(source_table_name)
      edges_table = "#{source_table_name}_edges"

      create_table edges_table do |t|
        t.bigint :parent_id, null: false
        t.bigint :child_id, null: false
      end

      add_index edges_table, %i[parent_id child_id], unique: true
      add_foreign_key edges_table, source_table_name, column: :parent_id
      add_foreign_key edges_table, source_table_name, column: :child_id
    end

    def create_dagable_ancestries_table(source_table_name)
      ancestries_table = "#{source_table_name}_ancestries"

      create_table ancestries_table do |t|
        t.bigint :predecessor_id, null: false
        t.bigint :successor_id, null: false
        t.integer :depth, null: false, default: 0
      end

      add_index ancestries_table, %i[predecessor_id successor_id], unique: true
      add_index ancestries_table, :predecessor_id
      add_index ancestries_table, :successor_id
      add_foreign_key ancestries_table, source_table_name, column: :predecessor_id
      add_foreign_key ancestries_table, source_table_name, column: :successor_id
    end
  end
end
