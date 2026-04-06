# frozen_string_literal: true

RSpec.describe Dagable::Errors::CyclicAssociation do
  it "raises on self-referential edge" do
    electronics = TestNode.create!(name: "Electronics")

    expect { electronics.add_child(electronics) }.to raise_error(described_class)
  end

  it "raises on simple cycle (parent -> child -> parent)" do
    electronics = TestNode.create!(name: "Electronics")
    phones = TestNode.create!(name: "Phones")

    electronics.add_child(phones)

    expect { phones.add_child(electronics) }.to raise_error(described_class)
  end

  it "raises on transitive cycle (grandparent -> parent -> child -> grandparent)" do
    electronics = TestNode.create!(name: "Electronics")
    phones = TestNode.create!(name: "Phones")
    smartphones = TestNode.create!(name: "Smartphones")

    electronics.add_child(phones)
    phones.add_child(smartphones)

    expect { smartphones.add_child(electronics) }.to raise_error(described_class)
  end

  it "raises on deep cycle (root -> ... -> leaf -> root)" do
    electronics = TestNode.create!(name: "Electronics")
    phones = TestNode.create!(name: "Phones")
    smartphones = TestNode.create!(name: "Smartphones")
    accessories = TestNode.create!(name: "Accessories")

    electronics.add_child(phones)
    phones.add_child(smartphones)
    smartphones.add_child(accessories)

    expect { accessories.add_child(electronics) }.to raise_error(described_class)
  end

  it "does NOT raise for valid diamond DAG" do
    electronics = TestNode.create!(name: "Electronics")
    phones = TestNode.create!(name: "Phones")
    computers = TestNode.create!(name: "Computers")
    chargers = TestNode.create!(name: "Chargers")

    electronics.add_child(phones)
    electronics.add_child(computers)

    aggregate_failures do
      expect { phones.add_child(chargers) }.not_to raise_error
      expect { computers.add_child(chargers) }.not_to raise_error
    end
  end

  it "does NOT raise for convergent paths" do
    phones = TestNode.create!(name: "Phones")
    computers = TestNode.create!(name: "Computers")
    chargers = TestNode.create!(name: "Chargers")

    aggregate_failures do
      expect { phones.add_child(chargers) }.not_to raise_error
      expect { computers.add_child(chargers) }.not_to raise_error
    end
  end
end
