# Server recipes. Non-interactive; each prints OK:/FAIL: and sets the exit code.

# List compose stacks and whether they start on boot
stacks:
  @fristad-stack list

# Create a stack from a template (default: example)
stack-new name template="example":
  @fristad-stack new {{name}} {{template}}

# Start a stack and wait until healthy
stack-up name:
  @fristad-stack up {{name}}

# Stop and remove a stack's containers
stack-down name:
  @fristad-stack down {{name}}

# Show a stack's containers
stack-ps name:
  @fristad-stack ps {{name}}

# Show recent logs for a stack
stack-logs name *args:
  @fristad-stack logs {{name}} {{args}}

# Pull and recreate a stack, recording the previous images first
stack-update name:
  @fristad-stack update {{name}}

# Start a stack on boot
stack-enable name:
  @fristad-stack enable {{name}}

# Do not start a stack on boot
stack-disable name:
  @fristad-stack disable {{name}}

# Back up stack definitions and bind-mounted data (.env excluded unless --include-secrets)
stack-backup file *args:
  @fristad-stack backup {{file}} {{args}}

# Restore a stack backup
stack-restore file:
  @fristad-stack restore {{file}}

# Check docker, compose, sshd, stacks and disk
server-doctor:
  @fristad-server-doctor

# Stage the next host image (reboot separately)
server-update:
  sudo bootc upgrade
