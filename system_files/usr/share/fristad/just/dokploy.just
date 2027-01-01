# Optional Dokploy. Not installed or running by default.

# Install pinned Dokploy (initializes a Docker swarm; read docs/dokploy.md)
dokploy-install:
  @sudo fristad-dokploy install --yes

dokploy-status:
  @sudo fristad-dokploy status

# Remove Dokploy; add --purge to delete its data. Compose stacks are untouched.
dokploy-uninstall *args:
  @sudo fristad-dokploy uninstall {{args}}
