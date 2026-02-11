# Server Provisioner

A **flexible, project-agnostic** Ansible tool for configuring servers. Just define your target server IP and the services you need — the tool handles the rest.

---

## 🎯 Quick Start

### 1. Clone & Setup

```bash
git clone <your-repo-url>
cd server-provisioner
```

### 2. Generate Config (Interactive)

```bash
./scripts/setup.sh
```

This wizard asks for your server IP, SSH credentials, and which services to enable, then generates `configs/server.yml`.

**Or manually:** copy and edit the example config:

```bash
cp configs/server.example.yml configs/server.yml
nano configs/server.yml
```

### 3. Set Secrets

Edit the vault file with your passwords:

```bash
nano ansible/group_vars/all/vault.yml
```

Then encrypt it:

```bash
ansible-vault encrypt ansible/group_vars/all/vault.yml
```

### 4. Deploy

```bash
./scripts/deploy.sh
```

That's it! 🎉

---

## 📂 Project Structure

```
server-provisioner/
├── ansible/
│   ├── ansible.cfg
│   ├── group_vars/all/
│   │   ├── defaults.yml          # Service defaults
│   │   └── vault.yml             # Encrypted secrets
│   ├── playbooks/
│   │   ├── site.yml              # Main provisioning playbook
│   │   └── teardown.yml          # Cleanup playbook
│   └── roles/
│       ├── common/               # Base packages + firewall
│       ├── docker/               # Docker CE install
│       ├── nginx/                # Nginx + SSL
│       ├── postgresql/           # PostgreSQL (Docker)
│       ├── mysql/                # MySQL (Docker)
│       ├── redis/                # Redis (Docker)
│       ├── rabbitmq/             # RabbitMQ (Docker)
│       └── mongodb/              # MongoDB (Docker)
├── configs/
│   ├── server.example.yml       # Example config (copy this)
│   └── server.yml               # Your config (gitignored)
├── scripts/
│   ├── setup.sh                 # Interactive config wizard
│   ├── deploy.sh                # Deploy to server
│   └── status.sh                # Check service status
└── README.md
```

---

## ⚙️ Configuration

### `server.yml` — Your Only Input

```yaml
server:
  host: 192.168.1.100
  user: deploy
  ssh_key: ~/.ssh/id_rsa

project:
  name: my-app
  domain: myapp.example.com

services:
  nginx: true
  postgresql:
    enabled: true
    version: "15"
    databases: [app_db, auth_db]
  redis:
    enabled: true
  rabbitmq:
    enabled: true
  mysql:
    enabled: false
  mongodb:
    enabled: false

ssl:
  enabled: true
  email: admin@example.com
```

### Available Services

| Service    | Type   | Default Port | Notes                         |
|------------|--------|--------------|-------------------------------|
| Nginx      | Native | 80/443       | Reverse proxy + SSL           |
| PostgreSQL | Docker | 5432         | Auto-creates databases        |
| MySQL      | Docker | 3306         | Auto-creates databases        |
| Redis      | Docker | 6379         | Password authentication       |
| RabbitMQ   | Docker | 5672/15672   | Management UI included        |
| MongoDB    | Docker | 27017        | Root user authentication      |

---

## 🚀 CLI Commands

### Deploy

```bash
./scripts/deploy.sh                       # Deploy with configs/server.yml
./scripts/deploy.sh -c configs/staging.yml  # Deploy with custom config
./scripts/deploy.sh --check                # Dry run (no changes)
./scripts/deploy.sh -v                     # Verbose output
./scripts/deploy.sh --vault-file .vault_pass  # Use vault password file
```

### Teardown

```bash
./scripts/deploy.sh -t                    # Stop & remove containers (keep data)
./scripts/deploy.sh -t -e remove_volumes=true  # Stop & remove everything
```

### Status

```bash
./scripts/status.sh                 # Check services on default config
./scripts/status.sh configs/staging.yml  # Check specific server
```

---

## 🔐 Secrets Management

All credentials are stored in `ansible/group_vars/all/vault.yml` and encrypted with **Ansible Vault**.

```bash
# Edit secrets
ansible-vault edit ansible/group_vars/all/vault.yml

# Encrypt
ansible-vault encrypt ansible/group_vars/all/vault.yml

# Decrypt (for editing)
ansible-vault decrypt ansible/group_vars/all/vault.yml
```

Available secrets:

| Variable                    | Service    |
|-----------------------------|------------|
| `vault_postgres_user`       | PostgreSQL |
| `vault_postgres_password`   | PostgreSQL |
| `vault_mysql_root_password` | MySQL      |
| `vault_mysql_user`          | MySQL      |
| `vault_mysql_password`      | MySQL      |
| `vault_redis_password`      | Redis      |
| `vault_rabbitmq_user`       | RabbitMQ   |
| `vault_rabbitmq_password`   | RabbitMQ   |
| `vault_mongodb_root_user`   | MongoDB    |
| `vault_mongodb_root_password`| MongoDB   |

---

## 📋 Prerequisites

- **Ansible** 2.10+ on your local machine
- **Python 3** with `pyyaml` (`pip install pyyaml`)
- **SSH access** to the target server
- Target server running **Ubuntu 20.04+**

---

## 🔄 Multi-Server / Multi-Environment

Create separate config files for different environments:

```bash
configs/
├── production.yml
├── staging.yml
└── dev.yml
```

Deploy to each:

```bash
./scripts/deploy.sh -c configs/production.yml
./scripts/deploy.sh -c configs/staging.yml
```

---

## 📌 Adding New Services

To add a new service role:

1. Create `ansible/roles/<service>/tasks/main.yml`
2. Add templates in `ansible/roles/<service>/templates/` if needed
3. Add the role conditionally in `ansible/playbooks/site.yml`
4. Add default variables in `ansible/group_vars/all/defaults.yml`
5. Add vault secrets in `ansible/group_vars/all/vault.yml`
6. Update `server.example.yml` and `scripts/setup.sh`

---
