# Agent recipes. The agent runs in a container only. Keys are BYO and never passed as arguments.

# Install or rotate API keys (KEY=value file, or - for stdin)
agent-key-set file:
  @sudo fristad-agent key-set {{file}}

# Start the agent container (needs AGENT_IMAGE=name@sha256:...)
agent-up:
  @sudo --preserve-env=AGENT_IMAGE fristad-agent up

agent-down:
  @sudo fristad-agent down

agent-logs *args:
  @sudo fristad-agent logs {{args}}

# Show what the agent changed in its workspace
agent-diff:
  @sudo fristad-agent diff

# Clear agent home/state, keep workspace and keys
agent-reset:
  @sudo fristad-agent reset
