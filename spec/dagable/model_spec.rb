# frozen_string_literal: true

RSpec.describe Dagable::Model do
  describe "associations" do
    specify do
      aggregate_failures do
        expect(TestNode.reflect_on_association(:parent_edges)).to be_present
        expect(TestNode.reflect_on_association(:child_edges)).to be_present
        expect(TestNode.reflect_on_association(:parents)).to be_present
        expect(TestNode.reflect_on_association(:children)).to be_present
        expect(TestNode.reflect_on_association(:predecessor_connections)).to be_present
        expect(TestNode.reflect_on_association(:successor_connections)).to be_present
      end
    end
  end

  describe "nested constants" do
    specify do
      aggregate_failures do
        expect(TestNode.const_get("Edge").table_name).to eq("test_nodes_edges")
        expect(TestNode.const_get("Ancestry").table_name).to eq("test_nodes_ancestries")
        expect(TestNode.const_get("Edge").superclass).to eq(Dagable::Edge)
        expect(TestNode.const_get("Ancestry").superclass).to eq(Dagable::Ancestry)
      end
    end
  end

  describe "self-referential ancestry row" do
    it "creates a depth-0 ancestry row on node creation" do
      node = TestNode.create!(name: "Electronics")
      ancestry = TestNode.const_get("Ancestry")

      row = ancestry.find_by(predecessor_id: node.id, successor_id: node.id)

      aggregate_failures do
        expect(row).to be_present
        expect(row.depth).to eq(0)
      end
    end
  end

  describe "#children and #parents" do
    it "returns direct children and parents via edge associations" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      computers = TestNode.create!(name: "Computers")

      electronics.add_child(phones)
      electronics.add_child(computers)

      aggregate_failures do
        expect(electronics.children.pluck(:name)).to contain_exactly("Phones", "Computers")
        expect(phones.parents.pluck(:name)).to contain_exactly("Electronics")
        expect(computers.parents.pluck(:name)).to contain_exactly("Electronics")
      end
    end
  end

  describe "#add_parent" do
    it "adds a parent relationship" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")

      phones.add_parent(electronics)

      aggregate_failures do
        expect(electronics.children.pluck(:name)).to eq(["Phones"])
        expect(phones.parents.pluck(:name)).to eq(["Electronics"])
      end
    end
  end

  describe "node destruction" do
    let(:ancestry_class) { TestNode.const_get("Ancestry") }

    it "cleans up transitive ancestry rows when a middle node is destroyed" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      smartphones = TestNode.create!(name: "Smartphones")

      electronics.add_child(phones)
      phones.add_child(smartphones)

      phones.destroy!

      aggregate_failures do
        expect(ancestry_class).not_to exist(predecessor_id: electronics.id, successor_id: smartphones.id)
        expect(ancestry_class).to exist(predecessor_id: electronics.id, successor_id: electronics.id, depth: 0)
        expect(ancestry_class).to exist(predecessor_id: smartphones.id, successor_id: smartphones.id, depth: 0)
      end
    end

    it "preserves unrelated ancestry rows" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      computers = TestNode.create!(name: "Computers")
      chargers = TestNode.create!(name: "Chargers")

      electronics.add_child(phones)
      computers.add_child(chargers)

      phones.destroy!

      expect(ancestry_class).to exist(predecessor_id: computers.id, successor_id: chargers.id, depth: 1)
    end
  end
end
