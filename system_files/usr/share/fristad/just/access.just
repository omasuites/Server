# Access and network recipes. Non-interactive; each prints OK:/FAIL:.

# List authorized SSH keys for the current user
ssh-keys:
  @fristad-ssh-key list

# Authorize an SSH public key (file path, or - for stdin)
ssh-key-add file:
  @fristad-ssh-key add {{file}}

# Revoke an SSH key by fingerprint (SHA256:...)
ssh-key-remove fingerprint:
  @fristad-ssh-key remove {{fingerprint}}

# Join Tailscale (auth key from a file or - for stdin; never an argument)
tailscale-up keyfile:
  @sudo fristad-overlay up tailscale {{keyfile}}

tailscale-down:
  @sudo fristad-overlay down tailscale

# Join NetBird (setup key from a file or - for stdin; never an argument)
netbird-up keyfile:
  @sudo fristad-overlay up netbird {{keyfile}}

netbird-down:
  @sudo fristad-overlay down netbird
