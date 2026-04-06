# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(
  adapter: "sqlite3",
  database: ":memory:"
)

ActiveRecord::Schema.define do
  create_table :test_nodes, force: true do |t|
    t.string :name
  end

  create_table :test_nodes_edges, force: true do |t|
    t.bigint :parent_id, null: false
    t.bigint :child_id, null: false
  end

  add_index :test_nodes_edges, %i[parent_id child_id], unique: true

  create_table :test_nodes_ancestries, force: true do |t|
    t.bigint :predecessor_id, null: false
    t.bigint :successor_id, null: false
    t.integer :depth, null: false, default: 0
  end

  add_index :test_nodes_ancestries, %i[predecessor_id successor_id], unique: true
  add_index :test_nodes_ancestries, :predecessor_id
  add_index :test_nodes_ancestries, :successor_id
end

class TestNode < ActiveRecord::Base
  extend Dagable::Model

  dagable
end
