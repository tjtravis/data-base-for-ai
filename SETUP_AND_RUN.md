# OpenViking - Complete Setup & Execution Guide

This guide walks you through setting up and running **OpenViking**, a context database for AI agents.

## 📋 Prerequisites Checklist

Before starting, verify you have these installed:

```bash
# Check Python version (3.10+)
python3 --version

# Check Rust/Cargo
rustc --version
cargo --version

# Check CMake (3.12+)
cmake --version

# Check C++ compiler (GCC 9+ or Clang 11+)
g++ --version  # or clang++ --version
```

If any are missing, install them first:

### macOS
```bash
# Install Homebrew (if needed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install dependencies
brew install python@3.12 rust cmake gcc
```

### Linux (Ubuntu/Debian)
```bash
sudo apt-get update
sudo apt-get install -y python3.12 python3.12-dev python3.12-venv
sudo apt-get install -y rustc cargo cmake build-essential
```

### Windows
- Download Python 3.12+ from [python.org](https://www.python.org)
- Install Rust from [rustup.rs](https://rustup.rs/)
- Install CMake from [cmake.org](https://cmake.org/download/)
- Install MinGW or Visual Studio Build Tools

---

## 🚀 Step-by-Step Setup

### Step 1: Check Dependencies

```bash
cd data-base-for-ai

# Run the comprehensive dependency check
make check-deps
```

Expected output:
```
Checking dependencies...
  [OK] Python 3.12.0
  [OK] CMake 3.28.0
  [OK] Rust 1.75.0
  [OK] GCC 11.4.0
```

### Step 2: Create Virtual Environment (Recommended)

```bash
# Using Python venv
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Or using uv (faster, optional)
uv venv --python 3.12
source .venv/bin/activate
```

### Step 3: Build OpenViking

```bash
# Full build (includes web-studio, ragfs-python, and CLI)
make build

# Or if you prefer step-by-step:
# Build just the core extensions
python3 setup.py build_ext --inplace

# Install in development mode
pip install -e .
```

**⏱️ Note**: First build may take 5-10 minutes (compiling Rust + C++ components)

### Step 4: Verify Installation

```bash
# Check OpenViking installation
python3 -c "import openviking; print(f'OpenViking {openviking.__version__} installed ✓')"

# Check CLI
openviking-server --version
ov --version
```

---

## ⚙️ Configuration (Required for Server)

### Step 1: Create Configuration Directory

```bash
mkdir -p ~/.openviking
```

### Step 2: Interactive Setup (Recommended)

```bash
openviking-server init
```

This will guide you through:
- Model provider selection (OpenAI, Volcengine, Ollama, etc.)
- Workspace location
- Embedding and VLM configuration

### Step 3: Minimal Configuration (Manual)

If interactive setup doesn't work, create `~/.openviking/ov.conf`:

#### Example 1: Using OpenAI
```json
{
  "storage": {
    "workspace": "/home/your-username/openviking_workspace"
  },
  "embedding": {
    "dense": {
      "provider": "openai",
      "api_key": "your-openai-api-key",
      "model": "text-embedding-3-large",
      "dimension": 3072
    }
  },
  "vlm": {
    "provider": "openai",
    "api_key": "your-openai-api-key",
    "model": "gpt-4-vision-preview"
  }
}
```

#### Example 2: Using Ollama (Local, No API Keys)
```json
{
  "storage": {
    "workspace": "~/.openviking/data"
  },
  "embedding": {
    "dense": {
      "provider": "ollama",
      "api_base": "http://localhost:11434",
      "model": "nomic-embed-text",
      "dimension": 384
    }
  },
  "vlm": {
    "provider": "ollama",
    "api_base": "http://localhost:11434",
    "model": "neural-chat"
  }
}
```

### Step 4: Validate Configuration

```bash
openviking-server doctor
```

Expected output:
```
✓ Config file found
✓ Python version OK
✓ Embedding provider: OK
✓ VLM provider: OK
✓ Workspace: OK (created if missing)
```

---

## ▶️ Running OpenViking

### Option 1: Start the Server (Recommended)

```bash
# In terminal 1 - Start the server
openviking-server

# Expected output:
# INFO: OpenViking server listening on http://127.0.0.1:1933
# INFO: Web Studio available at http://127.0.0.1:1933/studio
```

### Option 2: Run in Background

```bash
# macOS/Linux
nohup openviking-server > ~/.openviking/server.log 2>&1 &

# Windows (PowerShell)
Start-Process -NoNewWindow -FilePath python -ArgumentList "-m openviking_cli.server_bootstrap"
```

---

## 🎮 Interactive Usage (In Another Terminal)

### Check Server Status

```bash
ov status
```

### Add a Resource

```bash
# Add a GitHub repository
ov add-resource https://github.com/volcengine/OpenViking

# Or add local files
ov add-resource ./docs --target-uri viking://resources/my_docs
```

### List Resources

```bash
# List all resources
ov ls viking://resources/

# Browse with tree view
ov tree viking://resources/ -L 2
```

### Semantic Search

```bash
# Search for information
ov find "what is openviking"

# Search within specific URI
ov find "configuration setup" --uri viking://resources/docs
```

### Interactive Chat

```bash
# Single message
ov chat -m "What is OpenViking?"

# Interactive conversation
ov chat
# Type your messages, Ctrl+D to exit
```

---

## 📊 Quick Demo Workflow

Run this complete example:

```bash
#!/bin/bash

echo "=== OpenViking Demo Workflow ==="

# 1. Check status
echo -e "\n✓ Checking server..."
ov status

# 2. Add a resource
echo -e "\n✓ Adding documentation..."
ov add-resource https://github.com/volcengine/OpenViking/tree/main/docs

# 3. List resources
echo -e "\n✓ Listing resources..."
ov ls viking://resources/

# 4. Semantic search
echo -e "\n✓ Searching for 'context management'..."
ov find "context management"

# 5. Show overview
echo -e "\n✓ Getting overview of resources..."
ov tree viking://resources/ -L 1

echo -e "\n✅ Demo completed!"
```

Save as `demo.sh` and run:
```bash
chmod +x demo.sh
./demo.sh
```

---

## 🐛 Troubleshooting

### Issue: "Python 3.10+ required"
```bash
# Install correct Python version
python3.12 -m venv venv
source venv/bin/activate
pip install --upgrade pip
```

### Issue: "Cargo not found"
```bash
# Install Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source $HOME/.cargo/env
```

### Issue: "CMake not found"
```bash
# macOS
brew install cmake

# Linux
sudo apt-get install cmake

# Windows: Download from cmake.org
```

### Issue: "Build fails with C++ compiler error"
```bash
# Install GCC
# macOS
brew install gcc

# Linux
sudo apt-get install build-essential

# Then retry
make clean && make build
```

### Issue: "openviking-server: command not found"
```bash
# Reinstall in development mode
pip install -e .

# Or manually run
python -m openviking_cli.server_bootstrap
```

### Issue: "Config file not found"
```bash
# Create directory and init config
mkdir -p ~/.openviking
openviking-server init

# Or manually create config
mkdir -p ~/.openviking
cp examples/ov.conf.example ~/.openviking/ov.conf
# Edit the config with your API keys
```

---

## 📚 Next Steps

1. **Explore Documentation**: `./docs/en/` directory
2. **Run Tests**: `pytest tests/ -v`
3. **Try Examples**: `./examples/` directory
4. **Deploy to Cloud**: See `./deploy/` directory
5. **Integrate with Agents**: Check `./bot/` for VikingBot integration

---

## 🆘 Getting Help

- **Documentation**: https://openviking.ai/docs
- **GitHub Issues**: https://github.com/volcengine/OpenViking/issues
- **Discord**: https://discord.com/invite/eHvx8E9XF3
- **Live Demo**: https://openviking.ai/studio

---

## ✅ Success Checklist

After setup, you should be able to:

- [ ] Run `make check-deps` successfully
- [ ] Run `openviking-server --version`
- [ ] Run `openviking-server doctor` with all checks passing
- [ ] Start the server: `openviking-server`
- [ ] Access web UI: http://localhost:1933
- [ ] Run `ov status` and see server info
- [ ] Add a resource: `ov add-resource <url>`
- [ ] Search resources: `ov find "test query"`
- [ ] Chat interactively: `ov chat`

**Congratulations! 🎉 OpenViking is ready to use!**
