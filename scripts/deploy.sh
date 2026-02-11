#!/bin/bash
# ============================================================
# deploy.sh — Deploy infrastructure to target server
# ============================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ANSIBLE_DIR="$PROJECT_ROOT/ansible"
INVENTORY_FILE="$ANSIBLE_DIR/inventory/hosts.ini"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

# --- Parse arguments ---
CONFIG_FILE="$PROJECT_ROOT/configs/server.yml"
VAULT_OPTS="--ask-vault-pass"
PLAYBOOK="site.yml"
EXTRA_ARGS=""

usage() {
  echo -e "${BOLD}Usage:${NC} $0 [OPTIONS]"
  echo ""
  echo "Options:"
  echo "  -c, --config FILE       Config file (default: configs/server.yml)"
  echo "  -t, --teardown          Run teardown instead of provisioning"
  echo "  --vault-file FILE       Vault password file (instead of prompt)"
  echo "  --check                 Dry run (Ansible check mode)"
  echo "  -v, --verbose           Verbose output"
  echo "  -h, --help              Show this help"
  echo ""
  echo "Examples:"
  echo "  $0                          # Deploy using configs/server.yml"
  echo "  $0 -c staging.yml           # Deploy using custom config"
  echo "  $0 -t                       # Teardown all services"
  echo "  $0 --check                  # Dry run"
  exit 0
}

while [[ $# -gt 0 ]]; do
  case $1 in
    -c|--config)
      CONFIG_FILE="$2"
      shift 2
      ;;
    -t|--teardown)
      PLAYBOOK="teardown.yml"
      shift
      ;;
    --vault-file)
      VAULT_OPTS="--vault-password-file $2"
      shift 2
      ;;
    --check)
      EXTRA_ARGS="$EXTRA_ARGS --check"
      shift
      ;;
    -v|--verbose)
      EXTRA_ARGS="$EXTRA_ARGS -v"
      shift
      ;;
    -h|--help)
      usage
      ;;
    *)
      echo -e "${RED}Unknown option: $1${NC}"
      usage
      ;;
  esac
done

# --- Validate config ---
if [[ ! -f "$CONFIG_FILE" ]]; then
  echo -e "${RED}Error: Config file not found: $CONFIG_FILE${NC}"
  echo -e "  Run ${BOLD}./scripts/setup.sh${NC} to create one, or copy the example:"
  echo -e "  ${BOLD}cp configs/server.example.yml configs/server.yml${NC}"
  exit 1
fi

# --- Extract server info from config using Python (portable YAML parsing) ---
SERVER_HOST=$(python3 -c "
import yaml, sys
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('server', {}).get('host', ''))
")

SERVER_USER=$(python3 -c "
import yaml, sys
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('server', {}).get('user', 'deploy'))
")

SSH_KEY=$(python3 -c "
import yaml, sys
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('server', {}).get('ssh_key', '~/.ssh/id_rsa'))
")

SSH_PORT=$(python3 -c "
import yaml, sys
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('server', {}).get('port', 22))
")

if [[ -z "$SERVER_HOST" ]]; then
  echo -e "${RED}Error: server.host not found in config${NC}"
  exit 1
fi

# --- Generate dynamic inventory ---
mkdir -p "$(dirname "$INVENTORY_FILE")"
cat > "$INVENTORY_FILE" <<EOF
[servers]
${SERVER_HOST} ansible_user=${SERVER_USER} ansible_ssh_private_key_file=${SSH_KEY} ansible_port=${SSH_PORT}
EOF

# --- Display summary ---
echo -e "${BOLD}"
echo "╔══════════════════════════════════════════════╗"
echo "║     🚀 Server Provisioner — Deploying        ║"
echo "╠══════════════════════════════════════════════╣"
echo -e "║  Target:   ${SERVER_HOST}"
echo -e "║  User:     ${SERVER_USER}"
echo -e "║  Playbook: ${PLAYBOOK}"
echo -e "║  Config:   $(basename "$CONFIG_FILE")"
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}"

# --- Run Ansible ---
export ANSIBLE_CONFIG="$ANSIBLE_DIR/ansible.cfg"

ansible-playbook \
  -i "$INVENTORY_FILE" \
  "$ANSIBLE_DIR/playbooks/$PLAYBOOK" \
  -e "@$CONFIG_FILE" \
  $VAULT_OPTS \
  $EXTRA_ARGS

echo ""
echo -e "${GREEN}✅ Deployment complete!${NC}"
