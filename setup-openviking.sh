#!/bin/bash

##############################################################################
# OpenViking - Automated Setup & Deployment Script
# This script automates the complete deployment and execution of OpenViking
##############################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
PYTHON_MIN_VERSION="3.10"
VENV_DIR="venv"
CONFIG_DIR="$HOME/.openviking"
CONFIG_FILE="$CONFIG_DIR/ov.conf"
LOG_DIR="$CONFIG_DIR"
LOG_FILE="$LOG_DIR/setup.log"

##############################################################################
# Utility Functions
##############################################################################

print_header() {
    echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

##############################################################################
# Dependency Checks
##############################################################################

check_python() {
    print_info "Checking Python version..."
    
    if ! command -v python3 &> /dev/null; then
        print_error "Python 3 is not installed"
        return 1
    fi
    
    PYTHON_VERSION=$(python3 -c 'import sys; print(".".join(map(str, sys.version_info[:2])))')
    
    if (( $(echo "$PYTHON_VERSION < $PYTHON_MIN_VERSION" | bc -l) )); then
        print_error "Python $PYTHON_MIN_VERSION+ required, found $PYTHON_VERSION"
        return 1
    fi
    
    print_success "Python $PYTHON_VERSION found"
    log "Python version: $PYTHON_VERSION"
    return 0
}

check_rust() {
    print_info "Checking Rust toolchain..."
    
    if ! command -v rustc &> /dev/null; then
        print_error "Rust is not installed"
        print_info "Install Rust from https://rustup.rs/"
        return 1
    fi
    
    RUST_VERSION=$(rustc --version | awk '{print $2}')
    print_success "Rust $RUST_VERSION found"
    log "Rust version: $RUST_VERSION"
    return 0
}

check_cmake() {
    print_info "Checking CMake..."
    
    if ! command -v cmake &> /dev/null; then
        print_error "CMake is not installed"
        return 1
    fi
    
    CMAKE_VERSION=$(cmake --version | head -1 | awk '{print $3}')
    print_success "CMake $CMAKE_VERSION found"
    log "CMake version: $CMAKE_VERSION"
    return 0
}

check_compiler() {
    print_info "Checking C++ compiler..."
    
    if command -v g++ &> /dev/null; then
        GCC_VERSION=$(g++ --version | head -1)
        print_success "$GCC_VERSION found"
        log "Compiler: $GCC_VERSION"
        return 0
    elif command -v clang++ &> /dev/null; then
        CLANG_VERSION=$(clang++ --version | head -1)
        print_success "$CLANG_VERSION found"
        log "Compiler: $CLANG_VERSION"
        return 0
    else
        print_error "No C++ compiler found (GCC or Clang required)"
        return 1
    fi
}

check_dependencies() {
    print_header "Dependency Check"
    
    local all_ok=true
    
    check_python || all_ok=false
    check_rust || all_ok=false
    check_cmake || all_ok=false
    check_compiler || all_ok=false
    
    if [ "$all_ok" = false ]; then
        print_error "Some dependencies are missing. Please install them and try again."
        return 1
    fi
    
    print_success "All dependencies are installed"
    return 0
}

##############################################################################
# Virtual Environment Setup
##############################################################################

setup_venv() {
    print_header "Virtual Environment Setup"
    
    if [ -d "$VENV_DIR" ]; then
        print_warning "Virtual environment already exists at $VENV_DIR"
        read -p "Do you want to recreate it? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            print_info "Removing existing virtual environment..."
            rm -rf "$VENV_DIR"
        else
            print_info "Using existing virtual environment"
            return 0
        fi
    fi
    
    print_info "Creating virtual environment..."
    python3 -m venv "$VENV_DIR"
    
    # Activate virtual environment
    source "$VENV_DIR/bin/activate" 2>/dev/null || source "$VENV_DIR/Scripts/activate"
    
    print_success "Virtual environment created and activated"
    log "Virtual environment: $VENV_DIR"
    
    # Upgrade pip
    print_info "Upgrading pip..."
    pip install --upgrade pip setuptools wheel
    
    print_success "pip upgraded"
    return 0
}

##############################################################################
# Build & Install
##############################################################################

build_openviking() {
    print_header "Building OpenViking"
    
    # Activate virtual environment if not already activated
    if [ -z "$VIRTUAL_ENV" ]; then
        source "$VENV_DIR/bin/activate" 2>/dev/null || source "$VENV_DIR/Scripts/activate"
    fi
    
    print_info "Running dependency check via Makefile..."
    if ! make check-deps 2>&1 | tee -a "$LOG_FILE"; then
        print_error "Dependency check failed"
        return 1
    fi
    
    print_info "Building OpenViking (this may take 5-10 minutes)..."
    if ! make build 2>&1 | tee -a "$LOG_FILE"; then
        print_error "Build failed. Check $LOG_FILE for details"
        return 1
    fi
    
    print_success "OpenViking built successfully"
    log "Build completed"
    return 0
}

verify_installation() {
    print_header "Verifying Installation"
    
    print_info "Checking OpenViking Python module..."
    if python3 -c "import openviking; print(openviking.__version__)" 2>/dev/null; then
        print_success "OpenViking Python module loaded"
    else
        print_warning "Could not load OpenViking Python module (may need pip install -e .)"
    fi
    
    print_info "Checking CLI tools..."
    if command -v openviking-server &> /dev/null; then
        print_success "openviking-server command available"
    else
        print_warning "openviking-server command not found (reinstall may be needed)"
    fi
    
    if command -v ov &> /dev/null; then
        print_success "ov CLI command available"
    else
        print_warning "ov CLI command not found"
    fi
    
    return 0
}

##############################################################################
# Configuration Setup
##############################################################################

setup_config() {
    print_header "Configuration Setup"
    
    mkdir -p "$CONFIG_DIR"
    
    if [ -f "$CONFIG_FILE" ]; then
        print_warning "Configuration file already exists at $CONFIG_FILE"
        read -p "Do you want to reconfigure? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Keeping existing configuration"
            return 0
        fi
    fi
    
    print_info "Starting interactive configuration..."
    
    # Activate venv if needed
    if [ -z "$VIRTUAL_ENV" ]; then
        source "$VENV_DIR/bin/activate" 2>/dev/null || source "$VENV_DIR/Scripts/activate"
    fi
    
    # Try interactive setup
    if command -v openviking-server &> /dev/null; then
        read -p "Run interactive setup? (Y/n): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Nn]$ ]]; then
            openviking-server init
            print_success "Configuration created"
            log "Configuration file: $CONFIG_FILE"
            return 0
        fi
    fi
    
    # Create minimal config
    print_info "Creating minimal configuration..."
    
    cat > "$CONFIG_FILE" << 'EOF'
{
  "storage": {
    "workspace": "~/.openviking/data"
  },
  "log": {
    "level": "INFO",
    "output": "stdout"
  },
  "embedding": {
    "dense": {
      "provider": "ollama",
      "api_base": "http://localhost:11434",
      "model": "nomic-embed-text",
      "dimension": 384
    },
    "max_concurrent": 10
  },
  "vlm": {
    "provider": "ollama",
    "api_base": "http://localhost:11434",
    "model": "neural-chat",
    "max_concurrent": 64
  }
}
EOF
    
    print_warning "Created minimal configuration (using Ollama, no API keys needed)"
    print_info "To use OpenAI or other providers, edit: $CONFIG_FILE"
    log "Configuration created: $CONFIG_FILE"
    
    return 0
}

##############################################################################
# Doctor Check
##############################################################################

run_doctor() {
    print_header "Configuration Doctor Check"
    
    if [ -z "$VIRTUAL_ENV" ]; then
        source "$VENV_DIR/bin/activate" 2>/dev/null || source "$VENV_DIR/Scripts/activate"
    fi
    
    if command -v openviking-server &> /dev/null; then
        openviking-server doctor 2>&1 | tee -a "$LOG_FILE"
        return $?
    else
        print_warning "openviking-server not available for doctor check"
        return 1
    fi
}

##############################################################################
# Server Execution
##############################################################################

start_server() {
    print_header "Starting OpenViking Server"
    
    if [ -z "$VIRTUAL_ENV" ]; then
        source "$VENV_DIR/bin/activate" 2>/dev/null || source "$VENV_DIR/Scripts/activate"
    fi
    
    print_info "Starting server on http://127.0.0.1:1933"
    print_info "Web Studio: http://127.0.0.1:1933/studio"
    print_info "Press Ctrl+C to stop"
    echo
    
    log "Server started"
    openviking-server
}

##############################################################################
# Main Menu
##############################################################################

show_menu() {
    echo
    echo "OpenViking Setup & Deployment Menu:"
    echo "1. Check dependencies"
    echo "2. Setup virtual environment"
    echo "3. Build OpenViking"
    echo "4. Setup configuration"
    echo "5. Verify installation"
    echo "6. Run doctor check"
    echo "7. Start server"
    echo "8. Full automatic setup (1-6)"
    echo "9. Full setup + start server (1-7)"
    echo "0. Exit"
    echo
}

##############################################################################
# Main Execution
##############################################################################

main() {
    print_header "OpenViking - Setup & Deployment Tool"
    
    # Initialize log file
    mkdir -p "$LOG_DIR"
    touch "$LOG_FILE"
    log "=== Setup started at $(date) ==="
    
    # If running with arguments, execute non-interactively
    if [ $# -gt 0 ]; then
        case "$1" in
            "full")
                check_dependencies || exit 1
                setup_venv || exit 1
                build_openviking || exit 1
                setup_config || exit 1
                verify_installation || exit 1
                run_doctor || print_warning "Doctor check had warnings"
                print_header "Setup Complete!"
                print_success "OpenViking is ready to use"
                print_info "Start the server with: source $VENV_DIR/bin/activate && openviking-server"
                exit 0
                ;;
            "start")
                if [ -z "$VIRTUAL_ENV" ]; then
                    source "$VENV_DIR/bin/activate" 2>/dev/null || source "$VENV_DIR/Scripts/activate" || {
                        print_error "Virtual environment not found. Run 'setup-openviking.sh full' first"
                        exit 1
                    }
                fi
                start_server
                exit 0
                ;;
            *)
                print_error "Unknown argument: $1"
                echo "Usage: $0 [full|start]"
                exit 1
                ;;
        esac
    fi
    
    # Interactive menu
    while true; do
        show_menu
        read -p "Select option (0-9): " choice
        
        case $choice in
            1) check_dependencies ;;
            2) setup_venv ;;
            3) build_openviking ;;
            4) setup_config ;;
            5) verify_installation ;;
            6) run_doctor ;;
            7) start_server ;;
            8)
                check_dependencies || break
                setup_venv || break
                build_openviking || break
                setup_config || break
                verify_installation || break
                run_doctor || print_warning "Doctor check had warnings"
                print_header "Setup Complete!"
                print_success "OpenViking is ready to use"
                print_info "Start the server with: source $VENV_DIR/bin/activate && openviking-server"
                ;;
            9)
                check_dependencies || break
                setup_venv || break
                build_openviking || break
                setup_config || break
                verify_installation || break
                run_doctor || print_warning "Doctor check had warnings"
                print_header "Starting Server..."
                start_server
                ;;
            0)
                print_info "Exiting..."
                log "Setup exited"
                exit 0
                ;;
            *)
                print_error "Invalid option"
                ;;
        esac
    done
}

# Run main function
main "$@"
