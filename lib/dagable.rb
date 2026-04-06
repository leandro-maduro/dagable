# frozen_string_literal: true

require "active_record"

require_relative "dagable/version"
require_relative "dagable/errors/cyclic_association"
require_relative "dagable/edge"
require_relative "dagable/ancestry"
require_relative "dagable/associations"
require_relative "dagable/instance_methods"
require_relative "dagable/model"
require_relative "dagable/migration_helpers"
require_relative "dagable/migrations/helper"

# Dagable provides directed acyclic graph (DAG) composition for ActiveRecord
# models using the closure table pattern. It materializes the full transitive
# closure in a dedicated ancestry table, enabling O(1) ancestor/descendant
# lookups without recursive CTEs at query time.
#
# == Quick start
#
#   class Category < ActiveRecord::Base
#     extend Dagable::Model
#
#     dagable
#   end
#
# This gives the model +add_child+, +add_parent+, +remove_child+,
# +remove_parent+, and traversal methods (+self_and_successors+,
# +self_and_predecessors+, +successors+, +predecessors+).
#
# == Database tables
#
# Each dagable model requires two supporting tables that can be created with
# +Dagable::MigrationHelpers#create_dagable_tables+:
#
# - +{table}_edges+ — stores direct parent-child relationships
# - +{table}_ancestries+ — stores the full transitive closure with depth
module Dagable; end
