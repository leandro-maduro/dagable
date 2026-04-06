# frozen_string_literal: true

require_relative "lib/dagable/version"

Gem::Specification.new do |spec|
  spec.name = "dagable"
  spec.version = Dagable::VERSION
  spec.authors = ["Leandro Maduro"]
  spec.email = ["leandromaduro1@gmail.com"]
  spec.summary = "Closure table DAG infrastructure for ActiveRecord models"
  spec.description = "Provides reusable directed acyclic graph (DAG) composition " \
                     "via the closure table pattern for any ActiveRecord model."
  spec.homepage = "https://github.com/leandro-maduro/dagable"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.files = Dir["lib/**/*", "LICENSE", "README.md"]
  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", "~> 8.1", ">= 8.1.3"

  spec.add_development_dependency "rake", "~> 13.3"
  spec.add_development_dependency "rspec", "~> 3.13"
  spec.add_development_dependency "rubocop", "~> 1.75"
  spec.add_development_dependency "rubocop-rspec", "~> 3.6"
  spec.add_development_dependency "sqlite3", "~> 2.9"
  spec.metadata["rubygems_mfa_required"] = "true"
end
