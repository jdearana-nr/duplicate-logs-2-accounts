# FluentBit → Dual New Relic Account Log Forwarding

A proof-of-concept showing how to use [Fluent Bit](https://fluentbit.io/) to read logs from files and **fan them out simultaneously to two separate New Relic accounts** using different ingest license keys.

## How it works

Fluent Bit delivers every record to **all** matching outputs. By defining two `[OUTPUT]` sections that match the same tag, each log line is forwarded to both New Relic accounts with zero duplication logic required in application code.

```
logs/*.log
    │
    ▼
[INPUT: tail]          reads log files, tags records as "app.logs"
    │
    ▼
[FILTER: record_modifier]   stamps each record with the hostname
    │
    ├──────────────────────────────────────┐
    ▼                                      ▼
[OUTPUT: newrelic]                  [OUTPUT: newrelic]
  NR_LICENSE_KEY_1                    NR_LICENSE_KEY_2
  (Account 1)                         (Account 2)
```

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) + [Docker Compose](https://docs.docker.com/compose/install/)
- Two New Relic accounts, each with an **Ingest - License** API key
  - NR UI → *(select account)* → **API Keys** → **Create a key** → type: *Ingest - License*

## Quick start

### 1. Clone the repo

```bash
git clone <repo-url>
cd duplicate-logs-2-accounts
```

### 2. Configure license keys

```bash
cp .env.example .env
```

Edit `.env` and replace the placeholders with your real keys:

```dotenv
NR_LICENSE_KEY_1=<account-1-ingest-license-key>
NR_LICENSE_KEY_2=<account-2-ingest-license-key>
```

> **Never commit `.env` to version control.** It is already listed in `.gitignore`.

### 3. Start the stack

```bash
docker compose up
```

This starts two containers:

| Container | Role |
|---|---|
| `flb-dual-account` | Fluent Bit — tails `/logs/*.log` and forwards to both NR accounts |
| `flb-log-generator` | Writes a JSON log line to `logs/app.log` every 2 seconds |

### 4. Verify in New Relic

Run the following NRQL query in **both** accounts. You should see identical records arriving in each.

```sql
SELECT * FROM Log WHERE fluentbit_host IS NOT NULL SINCE 5 minutes ago
```

## Using your own log files

Instead of (or alongside) the built-in log generator, drop any `.log` files into the `logs/` directory. Fluent Bit tails all files matching `/logs/*.log` and will pick up new files automatically within 5 seconds.

```bash
echo '{"level":"ERROR","message":"something went wrong","service":"my-app"}' >> logs/my-app.log
```

### Local log generator (no Docker)

If you want to run Fluent Bit directly on the host (without Docker), use the included script to generate sample logs:

```bash
./generate-logs.sh   # writes to logs/app.log, Ctrl-C to stop
```

## Project structure

```
.
├── docker-compose.yml          # Orchestrates FluentBit + log generator
├── .env.example                # License key template — copy to .env
├── .gitignore
├── generate-logs.sh            # Local log generator (no Docker required)
├── logs/
│   └── .gitkeep                # Mount point; drop .log files here
└── fluent-bit/
    ├── fluent-bit.conf         # Main Fluent Bit config
    └── parsers.conf            # JSON + plain-text parsers
```

## Configuration reference

### `fluent-bit/fluent-bit.conf`

| Section | Key setting | Description |
|---|---|---|
| `[SERVICE]` | `Flush 1` | Flush buffer to outputs every 1 second |
| `[INPUT]` | `Path /logs/*.log` | Glob of files to tail |
| `[INPUT]` | `Parser json` | Parses structured JSON lines |
| `[INPUT]` | `DB /tmp/flb-tail.db` | Persists read offsets across restarts |
| `[FILTER]` | `record_modifier` | Adds `fluentbit_host` field to every record |
| `[OUTPUT]` × 2 | `Name newrelic` | Sends to NR Log API using the respective license key |

### Environment variables

| Variable | Description |
|---|---|
| `NR_LICENSE_KEY_1` | Ingest license key for New Relic Account 1 |
| `NR_LICENSE_KEY_2` | Ingest license key for New Relic Account 2 |

## Extending

**Add more accounts:** Add another `[OUTPUT]` block in `fluent-bit.conf` with a new license key env var. Update `.env.example` and `docker-compose.yml` accordingly.

**Add log parsing:** Edit `fluent-bit/parsers.conf` to add regex or JSON parsers for your specific log format, then reference the parser name in the `[INPUT]` block.

**Filter before forwarding:** Use a `[FILTER]` with `Name grep` or `Name modify` to drop or transform records before they reach the outputs.

## License

MIT
