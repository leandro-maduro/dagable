# frozen_string_literal: true

RSpec.describe Dagable::Edge do
  let(:ancestry_class) { TestNode.const_get("Ancestry") }

  describe "#link_ancestries" do
    it "creates ancestry rows for a direct edge" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")

      electronics.add_child(phones)

      aggregate_failures do
        expect(ancestry_class).to exist(
          predecessor_id: electronics.id,
          successor_id: electronics.id,
          depth: 0
        )
        expect(ancestry_class).to exist(predecessor_id: phones.id, successor_id: phones.id, depth: 0)
        expect(ancestry_class).to exist(predecessor_id: electronics.id, successor_id: phones.id, depth: 1)
      end
    end

    it "creates transitive ancestry rows for a chain" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      smartphones = TestNode.create!(name: "Smartphones")

      electronics.add_child(phones)
      phones.add_child(smartphones)

      aggregate_failures do
        expect(ancestry_class).to exist(predecessor_id: electronics.id, successor_id: phones.id, depth: 1)
        expect(ancestry_class).to exist(predecessor_id: phones.id, successor_id: smartphones.id, depth: 1)
        expect(ancestry_class).to exist(
          predecessor_id: electronics.id,
          successor_id: smartphones.id,
          depth: 2
        )
      end
    end
  end

  describe "edge removal" do
    it "removes direct and transitive ancestry rows" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      smartphones = TestNode.create!(name: "Smartphones")

      electronics.add_child(phones)
      phones.add_child(smartphones)

      phones.remove_child(smartphones)

      aggregate_failures do
        expect(ancestry_class).not_to exist(predecessor_id: phones.id, successor_id: smartphones.id)
        expect(ancestry_class).not_to exist(predecessor_id: electronics.id, successor_id: smartphones.id)
        expect(ancestry_class).to exist(predecessor_id: electronics.id, successor_id: phones.id, depth: 1)
        expect(ancestry_class).to exist(
          predecessor_id: smartphones.id,
          successor_id: smartphones.id,
          depth: 0
        )
      end
    end

    it "preserves ancestry rows for remaining edges" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      computers = TestNode.create!(name: "Computers")
      chargers = TestNode.create!(name: "Chargers")

      electronics.add_child(phones)
      electronics.add_child(computers)
      phones.add_child(chargers)
      computers.add_child(chargers)

      phones.remove_child(chargers)

      aggregate_failures do
        expect(ancestry_class).to exist(predecessor_id: computers.id, successor_id: chargers.id)
        expect(ancestry_class).to exist(predecessor_id: electronics.id, successor_id: chargers.id)
        expect(ancestry_class).not_to exist(predecessor_id: phones.id, successor_id: chargers.id)
      end
    end

    it "allows re-adding an edge after removal" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")

      electronics.add_child(phones)
      electronics.remove_child(phones)

      aggregate_failures do
        expect { electronics.add_child(phones) }.not_to raise_error
        expect(electronics.self_and_successors.pluck(:name)).to contain_exactly("Electronics", "Phones")
      end
    end

    it "removes parent via remove_parent" do
      electronics = TestNode.create!(name: "Electronics")
      phones = TestNode.create!(name: "Phones")
      smartphones = TestNode.create!(name: "Smartphones")

      electronics.add_child(phones)
      phones.add_child(smartphones)

      smartphones.remove_parent(phones)

      aggregate_failures do
        expect(ancestry_class).not_to exist(predecessor_id: phones.id, successor_id: smartphones.id)
        expect(ancestry_class).not_to exist(predecessor_id: electronics.id, successor_id: smartphones.id)
        expect(ancestry_class).to exist(predecessor_id: electronics.id, successor_id: phones.id, depth: 1)
      end
    end
  end
end
