#!/bin/bash
# ============================================================
# status.sh — Show status of provisioned services
# ============================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="${1:-$PROJECT_ROOT/configs/server.yml}"

# Colors
BOLD='\033[1m'
CYAN='\033[0;36m'
NC='\033[0m'

if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "Error: Config file not found: $CONFIG_FILE"
  exit 1
fi

SERVER_HOST=$(python3 -c "
import yaml
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('server', {}).get('host', ''))
")

SERVER_USER=$(python3 -c "
import yaml
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('server', {}).get('user', 'deploy'))
")

SSH_KEY=$(python3 -c "
import yaml
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('server', {}).get('ssh_key', '~/.ssh/id_rsa'))
")

PROJECT_NAME=$(python3 -c "
import yaml
with open('$CONFIG_FILE') as f:
    c = yaml.safe_load(f)
print(c.get('project', {}).get('name', 'my-app'))
")

echo -e "${BOLD}"
echo "╔══════════════════════════════════════════════╗"
echo "║     📊 Server Status — ${PROJECT_NAME}"
echo "╠══════════════════════════════════════════════╣"
echo -e "║  Host: ${SERVER_HOST}"
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}"

echo -e "${CYAN}── Docker Containers ──${NC}"
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no "$SERVER_USER@$SERVER_HOST" \
  "docker ps --filter name=${PROJECT_NAME} --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'" 2>/dev/null || \
  echo "  Could not connect to $SERVER_HOST"

echo ""
echo -e "${CYAN}── Nginx Status ──${NC}"
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no "$SERVER_USER@$SERVER_HOST" \
  "systemctl is-active nginx 2>/dev/null || echo 'not installed'" 2>/dev/null || \
  echo "  Could not connect to $SERVER_HOST"
echo ""
