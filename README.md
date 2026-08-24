# 🖥️ Server Stats

A lightweight Bash-based Linux server monitoring and health-check tool.

`server-stats.sh` collects basic performance, system, process, disk, and security information from a Linux server using standard Linux utilities and interfaces.

The project is designed to be simple, portable, dependency-light, and easy to understand.

---

## ✨ Features

- 🧠 CPU usage
- 💾 Memory usage
- 💿 Disk usage
- ⚙️ Top 5 processes by CPU usage
- 🧮 Top 5 processes by memory usage
- 🐧 Operating system information
- 🖥️ Hostname
- 🔧 Kernel version
- ⏱️ System uptime
- 📊 Load average
- 👤 Logged-in users
- 🔐 Failed login attempts
- ⚙️ Failed systemd services
- 🚨 Configurable WARNING / CRITICAL thresholds
- 📦 JSON output
- 🔢 Monitoring-friendly exit codes
- 🧪 Automated tests
- 🔍 ShellCheck support

---

# 🚀 Quick Start

## Clone the repository

```bash
git clone https://github.com/MaxMukhtarov/server-stats.git
cd server-stats
```

## Make the script executable

```bash
chmod +x server-stats.sh
```

## Run the script

```bash
./server-stats.sh
```

Running the script without arguments displays all available statistics.

---

# 📋 What Does It Monitor?

## 🧠 CPU

The script calculates current CPU utilization using:

```text
/proc/stat
```

Two CPU measurements are taken approximately one second apart. The difference between the measurements is used to calculate the percentage of time the CPU was busy.

Example:

```text
========================================
 CPU
========================================

Usage                : 23.42%
Status               : OK
Cores                : 8
Load Average         : 0.32 0.28 0.25
```

### CPU thresholds

```text
< 80%       OK
80–89.99%   WARNING
>= 90%      CRITICAL
```

---

## 💾 Memory

Memory statistics are collected from:

```text
/proc/meminfo
```

The script reports:

- Total memory
- Used memory
- Available memory
- Usage percentage
- Status

Example:

```text
========================================
 MEMORY
========================================

Total                : 15.62 GB
Used                 : 5.21 GB
Available            : 10.41 GB
Usage                : 33.36%
Status               : OK
```

The script uses `MemAvailable` to determine available memory instead of simply using `MemFree`.

---

## 💿 Disk

Disk usage is collected using:

```bash
df
```

The script reports:

- Filesystem
- Total space
- Used space
- Available space
- Usage percentage
- Status

Temporary filesystems such as `tmpfs` and `devtmpfs` are excluded from the main disk report.

Example:

```text
========================================
 DISK
========================================

Filesystem                           Used       Free      Total    Usage
/dev/sda1                         50000000   50000000  100000000      50% OK
```

---

## ⚙️ Processes

Process information is collected using:

```bash
ps
```

The script identifies the processes consuming the most system resources.

It displays:

- Top 5 processes by CPU usage
- Top 5 processes by memory usage

Run:

```bash
./server-stats.sh --processes
```

Example:

```text
PID     USER      COMMAND       %CPU    %MEM
1234    root      java          45.2     8.4
8321    app       python        21.7     3.2
```

---

## 🐧 System Information

The system section provides:

- Hostname
- Operating system
- Kernel version
- Uptime
- CPU core count
- Load average

Example:

```text
========================================
 SYSTEM
========================================

Hostname             : production-server
OS                   : Ubuntu 24.04 LTS
Kernel               : 6.8.0
Uptime               : up 12 days
CPU Cores            : 8
Load Average         : 0.32 0.28 0.25
```

---

## 👤 Logged-in Users

The script uses:

```bash
who
```

to display currently logged-in users.

Run:

```bash
./server-stats.sh --users
```

Example:

```text
========================================
 LOGGED-IN USERS
========================================

developer    pts/0    2026-08-24 14:32
admin        pts/1    2026-08-24 15:17
```

---

## 🔐 Security

The security section attempts to identify failed authentication attempts.

Depending on the Linux distribution, information may come from:

```text
journalctl
/var/log/auth.log
/var/log/secure
```

Run:

```bash
./server-stats.sh --security
```

Example:

```text
========================================
 SECURITY
========================================

Failed login attempts       : 7
```

> Access to authentication logs may require elevated privileges.

---

## ⚙️ Failed Services

On systemd-based systems, the script checks:

```bash
systemctl --failed
```

Run:

```bash
./server-stats.sh --services
```

This helps identify services that are currently in a failed state.

Example:

```text
========================================
 FAILED SYSTEMD SERVICES
========================================

docker.service
nginx.service
```

---

# 🛠️ Usage

## Show everything

Running the script without arguments:

```bash
./server-stats.sh
```

is equivalent to:

```bash
./server-stats.sh --all
```

---

## CPU only

```bash
./server-stats.sh --cpu
```

---

## Memory only

```bash
./server-stats.sh --memory
```

---

## Disk only

```bash
./server-stats.sh --disk
```

---

## Processes

```bash
./server-stats.sh --processes
```

Shows:

- Top 5 processes by CPU
- Top 5 processes by memory

---

## System information

```bash
./server-stats.sh --system
```

---

## Logged-in users

```bash
./server-stats.sh --users
```

---

## Security information

```bash
./server-stats.sh --security
```

---

## Failed systemd services

```bash
./server-stats.sh --services
```

---

# 🔀 Combining Options

Options can be combined.

For example:

```bash
./server-stats.sh --cpu --memory --disk
```

Another example:

```bash
./server-stats.sh --cpu --memory --processes
```

You can also combine several sections:

```bash
./server-stats.sh \
    --system \
    --cpu \
    --memory \
    --disk \
    --processes
```

This allows you to request only the information you need.

---

# 📦 JSON Output

Server Stats supports machine-readable JSON output.

Run:

```bash
./server-stats.sh --json
```

Example:

```json
{
  "version": "2.0.0",
  "system": {
    "hostname": "server01",
    "os": "Ubuntu 24.04 LTS",
    "kernel": "6.8.0",
    "uptime": "up 3 days",
    "cpu_cores": 8,
    "load_average": "0.20 0.15 0.10"
  },
  "cpu": {
    "usage_percent": 18.42,
    "status": "OK"
  },
  "memory": {
    "total_kb": 16384000,
    "used_kb": 5242880,
    "available_kb": 11141120,
    "usage_percent": 32,
    "status": "OK"
  },
  "disk": [
    {
      "filesystem": "/dev/sda1",
      "total_kb": 100000000,
      "used_kb": 50000000,
      "available_kb": 50000000,
      "usage_percent": 50,
      "status": "OK"
    }
  ],
  "processes": {
    "top_cpu": [],
    "top_memory": []
  },
  "security": {
    "failed_login_attempts": 3
  }
}
```

JSON output can be useful for:

- Monitoring systems
- Automation
- Scripts
- APIs
- Dashboards
- Log processing

---

# 🚨 Thresholds

Server Stats supports configurable WARNING and CRITICAL thresholds.

## Default thresholds

| Metric | WARNING | CRITICAL |
|---|---:|---:|
| CPU | 80% | 90% |
| Memory | 80% | 90% |
| Disk | 80% | 90% |

---

## CPU thresholds

```bash
./server-stats.sh \
    --cpu \
    --cpu-warning 70 \
    --cpu-critical 90
```

This changes the CPU thresholds to:

```text
WARNING  = 70%
CRITICAL = 90%
```

---

## Memory thresholds

```bash
./server-stats.sh \
    --memory \
    --memory-warning 75 \
    --memory-critical 90
```

---

## Disk thresholds

```bash
./server-stats.sh \
    --disk \
    --disk-warning 70 \
    --disk-critical 90
```

---

## Combining thresholds with multiple metrics

For example:

```bash
./server-stats.sh \
    --cpu \
    --memory \
    --disk \
    --cpu-warning 70 \
    --cpu-critical 90 \
    --memory-warning 75 \
    --memory-critical 90 \
    --disk-warning 80 \
    --disk-critical 95
```

---

# 🔢 Exit Codes

The script returns an exit code that can be used by monitoring and automation systems.

| Exit Code | Status | Meaning |
|---:|---|---|
| `0` | OK | All checked metrics are within limits |
| `1` | WARNING | At least one metric exceeded its warning threshold |
| `2` | CRITICAL | At least one metric exceeded its critical threshold |

Example:

```bash
./server-stats.sh --cpu

echo $?
```

Possible result:

```text
0
```

This means the CPU is within the configured limits.

---

## Using Exit Codes in Scripts

Example:

```bash
./server-stats.sh --all

STATUS=$?

if [ "$STATUS" -eq 0 ]; then
    echo "Server is healthy"
elif [ "$STATUS" -eq 1 ]; then
    echo "Server has warnings"
elif [ "$STATUS" -eq 2 ]; then
    echo "Server is in a critical state"
fi
```

This makes Server Stats suitable for integration with monitoring and automation tools.

---

# 🧪 Testing

The project includes an automated test script.

Run:

```bash
./tests/test-server-stats.sh
```

The tests verify:

- Script execution
- `--help`
- `--version`
- CPU option
- Memory option
- Disk option
- Process option
- System option
- Multiple options
- JSON output

Example:

```text
Running server-stats tests...

PASS: Script executes
PASS: Help works
PASS: Version works
PASS: CPU option works
PASS: Memory option works
PASS: Disk option works
PASS: Process option works
PASS: System option works
PASS: Multiple flags work
PASS: JSON output works

========================================
Tests completed
Passed: 10
Failed: 0
========================================
```

---

# 🔍 ShellCheck

[ShellCheck](https://www.shellcheck.net/) is used to identify common Bash scripting problems and improve script quality.

## Install ShellCheck

### Debian / Ubuntu

```bash
sudo apt update
sudo apt install shellcheck
```

### RHEL / CentOS / Fedora

```bash
sudo dnf install ShellCheck
```

## Run ShellCheck

```bash
shellcheck server-stats.sh
```

Or check both the main script and tests:

```bash
shellcheck server-stats.sh tests/test-server-stats.sh
```

The goal is to have ShellCheck complete without warnings or errors.

---

# 📦 Requirements

Server Stats is designed for common Linux distributions.

The main script relies on standard Linux utilities such as:

- Bash
- `awk`
- `grep`
- `head`
- `ps`
- `df`
- `hostname`
- `uname`
- `uptime`
- `who`

Some features depend on additional system components:

- `systemctl` for failed systemd services
- `journalctl` for authentication logs
- `/var/log/auth.log` on some Debian-based systems
- `/var/log/secure` on some RHEL-based systems

Most of these are available by default on common Linux distributions.

---

# 🔐 Permissions

The script does not normally require root privileges.

Most functionality works as a regular user.

However, some information may require elevated permissions.

For example:

```bash
sudo ./server-stats.sh --security
```

may provide more complete authentication information depending on the system's logging configuration.

---

# 📁 Project Structure

```text
server-stats/
│
├── server-stats.sh
│
├── tests/
│   └── test-server-stats.sh
│
├── .shellcheckrc
│
├── .gitignore
│
├── README.md
│
└── LICENSE
```

### `server-stats.sh`

The main monitoring and health-check script.

### `tests/test-server-stats.sh`

Automated tests for the main script.

### `.shellcheckrc`

ShellCheck configuration.

### `.gitignore`

Files and directories that should not be committed to Git.

### `README.md`

Project documentation.

### `LICENSE`

Project license.

---

# ⚙️ How It Works

The project intentionally uses standard Linux interfaces and command-line utilities instead of external monitoring agents.

| Component | Source / Tool | Purpose |
|---|---|---|
| CPU | `/proc/stat` | Calculate CPU utilization |
| Memory | `/proc/meminfo` | Calculate memory usage |
| Disk | `df` | Filesystem usage |
| Processes | `ps` | Find resource-heavy processes |
| OS | `/etc/os-release` | Detect Linux distribution |
| Kernel | `uname` | Kernel information |
| Uptime | `uptime` | Server uptime |
| Load | `/proc/loadavg` | System load |
| Users | `who` | Logged-in users |
| Security | `journalctl` / log files | Failed authentication attempts |
| Services | `systemctl` | Failed systemd services |
| JSON | Bash + `printf` | Machine-readable output |
| Validation | ShellCheck | Bash static analysis |
| Tests | Bash | Automated validation |

The goal is to understand the fundamentals of Linux monitoring rather than hiding everything behind a third-party monitoring platform.

---

# 💡 Why This Project?

Server Stats started as a practical Linux and DevOps learning project.

Instead of learning individual Linux commands separately, the goal is to combine them into a real operational tool.

The project provides hands-on experience with:

- Linux administration
- Bash scripting
- Linux `/proc` filesystem
- Process management
- CPU monitoring
- Memory monitoring
- Disk monitoring
- Systemd
- Authentication logs
- CLI design
- Command-line arguments
- JSON
- Exit codes
- ShellCheck
- Automated testing
- Git
- GitHub

The long-term goal is to evolve the project from a simple Bash script into a small but useful Linux monitoring toolkit.

---

# ❓ FAQ

### Does it work on every Linux distribution?

The project is designed for common Linux distributions such as Ubuntu, Debian, Fedora, RHEL, CentOS, and similar systems.

Some features depend on the distribution, installed utilities, logging configuration, and init system.

For example, systemd-specific information will not be available on systems that do not use systemd.

---

### Does it require root?

No.

Most functionality works as a regular user.

However, authentication logs may require elevated permissions.

---

### Does it install anything?

No.

The main script does not install packages, create users, modify configuration files, or make persistent system changes.

It reads system information and exits.

---

### Does it run continuously?

No.

The current version performs a health check and exits.

For periodic execution, it can be used with:

```bash
cron
```

or:

```bash
systemd timer
```

Continuous monitoring is planned for a future version.

---

### Is this a replacement for Prometheus, Grafana, Zabbix, or Netdata?

No.

Server Stats is intentionally lightweight.

Large monitoring platforms provide:

- Long-term metrics
- Alerting
- Dashboards
- Historical data
- Distributed monitoring
- Service discovery
- Advanced visualization

Server Stats focuses on understanding the Linux fundamentals behind those systems.

---

### Why use `/proc`?

Linux exposes a large amount of kernel and system information through the `/proc` virtual filesystem.

For example:

```text
/proc/stat
/proc/meminfo
/proc/loadavg
```

Reading `/proc` provides a direct way to understand how Linux exposes system statistics.

---

### Why does CPU usage take approximately one second?

CPU usage is calculated from changes in CPU counters.

A single `/proc/stat` reading tells us how much CPU time has been accumulated, but not the current utilization percentage.

Therefore the script:

1. Reads CPU counters.
2. Waits approximately one second.
3. Reads them again.
4. Calculates the difference.
5. Determines the percentage of busy CPU time.

---

### Can I use the JSON output in another application?

Yes.

For example:

```bash
./server-stats.sh --json
```

can be consumed by another script, monitoring service, API, or automation pipeline.

---

### Why not just use `top` or `htop`?

Tools such as `top` and `htop` are excellent for interactive monitoring.

Server Stats has a different goal:

- Scriptable output
- Exit codes
- JSON
- Configurable thresholds
- Automation
- Simple health checks

It is intended to be usable by both humans and other programs.

---

### Can I contribute?

Absolutely.

Bug fixes, improvements, documentation, tests, and new monitoring features are welcome.

Please open an issue or submit a pull request.

---

# 🗺️ Future Plans

The project will gradually evolve into a more complete Linux server health-check toolkit.

## 📊 Monitoring

- [ ] Network bandwidth statistics
- [ ] Network interface information
- [ ] TCP connection statistics
- [ ] Swap usage
- [ ] Inode usage
- [ ] Disk I/O statistics
- [ ] Network connectivity checks
- [ ] CPU temperature where supported
- [ ] Memory pressure
- [ ] Load monitoring

## 📤 Output

- [ ] Improved JSON validation
- [ ] CSV output
- [ ] Compact output mode
- [ ] Verbose/debug mode
- [ ] Custom output templates
- [ ] Machine-readable Prometheus format

## ⚙️ Configuration

- [ ] Configuration file
- [ ] Persistent custom thresholds
- [ ] Per-filesystem thresholds
- [ ] Environment variable configuration
- [ ] Configuration validation

## 🚨 Alerting

- [ ] Email notifications
- [ ] Telegram notifications
- [ ] Slack notifications
- [ ] Webhook support
- [ ] Alert cooldowns
- [ ] Alert history

## 🔄 Automation

- [ ] Cron integration
- [ ] systemd timer
- [ ] Automatic periodic health checks
- [ ] Installation script
- [ ] Uninstallation script

## 📈 Observability

- [ ] Prometheus-compatible metrics
- [ ] Prometheus exporter mode
- [ ] Grafana dashboard
- [ ] HTTP metrics endpoint
- [ ] Historical metrics

## 🐳 DevOps

- [ ] Docker image
- [ ] GitHub Actions
- [ ] Automated releases
- [ ] Debian package
- [ ] RPM package
- [ ] Multi-distribution testing

---

# 🤝 Contributing

Contributions are welcome.

## Development Workflow

1. Fork the repository.
2. Create a feature branch.
3. Make your changes.
4. Add or update tests.
5. Run the test suite.
6. Run ShellCheck.
7. Commit your changes.
8. Push your branch.
9. Open a pull request.

Example:

```bash
git checkout -b feature/network-stats
```

Run tests:

```bash
./tests/test-server-stats.sh
```

Run ShellCheck:

```bash
shellcheck server-stats.sh tests/test-server-stats.sh
```

---

# 📬 Contact

If you find a bug, have a feature request, or want to discuss the project:

- Open an issue on GitHub
- Submit a pull request
- Contact me through my GitHub profile

**GitHub:**  
https://github.com/MaxMukhtarov

**Telegram:**  
https://t.me/Legion010

---

# 📄 License

MIT License

Copyright © 2026 Max Mukhtarov

See the `LICENSE` file for the full license text.

Inspired By
https://roadmap.sh/projects/server-stats