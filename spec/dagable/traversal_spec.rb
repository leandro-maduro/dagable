# frozen_string_literal: true

RSpec.describe Dagable::InstanceMethods do
  describe "#self_and_successors" do
    it "returns only self for a single node" do
      electronics = TestNode.create!(name: "Electronics")

      expect(electronics.self_and_successors.pluck(:name)).to eq(["Electronics"])
    end

    it "returns all transitive descendants for a linear chain" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      smartphones = TestNode.create!(name: "Smartphones")
      android = TestNode.create!(name: "Android")
      samsung = TestNode.create!(name: "Samsung")
      galaxy = TestNode.create!(name: "Galaxy")

      electronics.add_child(phones)
      phones.add_child(smartphones)
      smartphones.add_child(android)
      android.add_child(samsung)
      samsung.add_child(galaxy)

      aggregate_failures do
        expect(electronics.self_and_successors.pluck(:name)).to contain_exactly(
          "Electronics", "Phones", "Smartphones", "Android", "Samsung", "Galaxy"
        )
        expect(smartphones.self_and_successors.pluck(:name)).to contain_exactly(
          "Smartphones", "Android", "Samsung", "Galaxy"
        )
        expect(galaxy.self_and_successors.pluck(:name)).to eq(["Galaxy"])
      end
    end

    it "returns correct unique set for diamond DAG" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      computers = TestNode.create!(name: "Computers")
      chargers = TestNode.create!(name: "Chargers")

      electronics.add_child(phones)
      electronics.add_child(computers)
      phones.add_child(chargers)
      computers.add_child(chargers)

      expect(electronics.self_and_successors.distinct.pluck(:name)).to contain_exactly(
        "Electronics", "Phones", "Computers", "Chargers"
      )
    end
  end

  describe "#self_and_predecessors" do
    it "returns only self for a root node" do
      electronics = TestNode.create!(name: "Electronics")

      expect(electronics.self_and_predecessors.pluck(:name)).to eq(["Electronics"])
    end

    it "returns all transitive ancestors" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      smartphones = TestNode.create!(name: "Smartphones")
      android = TestNode.create!(name: "Android")

      electronics.add_child(phones)
      phones.add_child(smartphones)
      smartphones.add_child(android)

      aggregate_failures do
        expect(android.self_and_predecessors.pluck(:name)).to contain_exactly(
          "Electronics", "Phones", "Smartphones", "Android"
        )
        expect(smartphones.self_and_predecessors.pluck(:name)).to contain_exactly(
          "Electronics", "Phones", "Smartphones"
        )
        expect(electronics.self_and_predecessors.pluck(:name)).to eq(["Electronics"])
      end
    end
  end

  describe "#successors" do
    it "excludes self" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")

      electronics.add_child(phones)

      expect(electronics.successors.pluck(:name)).to eq(["Phones"])
    end
  end

  describe "#predecessors" do
    it "excludes self" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")

      electronics.add_child(phones)

      expect(phones.predecessors.pluck(:name)).to eq(["Electronics"])
    end
  end

  describe "returns ActiveRecord::Relation" do
    it "all traversal methods return relations" do
      electronics = TestNode.create!(name: "Electronics")

      aggregate_failures do
        expect(electronics.self_and_successors).to be_a(ActiveRecord::Relation)
        expect(electronics.self_and_predecessors).to be_a(ActiveRecord::Relation)
        expect(electronics.successors).to be_a(ActiveRecord::Relation)
        expect(electronics.predecessors).to be_a(ActiveRecord::Relation)
      end
    end
  end

  describe "query efficiency" do
    it "executes self_and_successors in a single query for depth 5+ DAG" do
      nodes = (1..6).map { |i| TestNode.create!(name: "Level #{i}") }
      nodes.each_cons(2) { |parent, child| parent.add_child(child) }

      query_count = 0
      counter = ->(*, _) { query_count += 1 }

      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
        nodes.first.self_and_successors.to_a
      end

      expect(query_count).to eq(1)
    end
  end
end
