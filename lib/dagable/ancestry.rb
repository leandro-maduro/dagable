# frozen_string_literal: true

module Dagable
  # Abstract base class for ancestry (closure table) records. Each dagable
  # model gets a concrete subclass (e.g. +Category::Ancestry+) backed by
  # +{table}_ancestries+.
  #
  # Each row represents a path between a predecessor and successor with a
  # given depth:
  #
  # - +depth 0+ — self-referential row (every node has one)
  # - +depth 1+ — direct parent-child relationship
  # - +depth N+ — transitive relationship N edges apart
  class Ancestry < ActiveRecord::Base
    self.abstract_class = true
  end
end
