# frozen_string_literal: true

module Dagable
  module Errors
    # Raised when adding an edge would introduce a cycle into the DAG.
    # This includes self-referential edges (A -> A), direct cycles (A -> B -> A),
    # and transitive cycles (A -> B -> C -> A).
    class CyclicAssociation < StandardError
      ERROR_MESSAGE = "Cyclic association detected between %<parent>s and %<child>s"

      def initialize(parent, child)
        super(format(ERROR_MESSAGE, parent: "#{parent.class}##{parent.id}", child: "#{child.class}##{child.id}"))
      end
    end
  end
end
