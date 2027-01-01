# Draft agent stack. Uses the stack tooling from the services recipes (fristad-stack).

# Create an agent stack from the draft template, in /srv/stacks/<name>
agent-new name="agent":
  @sudo fristad-stack new {{name}} agent
