#!/usr/bin/env bash
# Project Aurora - Service Manager

PROJECT_DIR="/Users/pradeepvallat/Desktop/Project Aurora"
cd "$PROJECT_DIR"

case "${1:-help}" in
  start)
    echo "Starting all services..."
    
    # Start MongoDB
    brew services start mongodb-community@6.0
    sleep 3
    
    # Start Backend
    cd backend && nohup ./start-dev.sh > ../logs/backend.log 2>&1 & echo $! > ../logs/backend.pid
    echo "✓ Backend starting (PID: $(cat logs/backend.pid))"
    
    # Start Panel
    cd "$PROJECT_DIR/panel" && NODE_OPTIONS=--openssl-legacy-provider nohup yarn start > ../logs/panel.log 2>&1 & echo $! > ../logs/panel.pid
    echo "✓ Panel starting (PID: $(cat ../logs/panel.pid))"
    
    # Start PWA
    cd "$PROJECT_DIR/loyalty-app" && NODE_OPTIONS=--openssl-legacy-provider nohup yarn start > ../logs/pwa.log 2>&1 & echo $! > ../logs/pwa.pid
    echo "✓ PWA starting (PID: $(cat ../logs/pwa.pid))"
    
    echo ""
    echo "Services starting... wait 30-60 seconds for compilation"
    echo "Backend: http://localhost:3001"
    echo "Panel:   http://localhost:3002"
    echo "PWA:     http://localhost:3000"
    ;;
    
  stop)
    echo "Stopping all services..."
    
    # Stop Node services
    [ -f logs/backend.pid ] && kill $(cat logs/backend.pid) 2>/dev/null
    [ -f logs/panel.pid ] && kill $(cat logs/panel.pid) 2>/dev/null
    [ -f logs/pwa.pid ] && kill $(cat logs/pwa.pid) 2>/dev/null
    
    # Kill by port as backup
    lsof -ti:3001 | xargs kill -9 2>/dev/null || true
    lsof -ti:3002 | xargs kill -9 2>/dev/null || true
    lsof -ti:3000 | xargs kill -9 2>/dev/null || true
    
    # Stop MongoDB
    brew services stop mongodb-community@6.0
    
    # Clean PID files
    rm -f logs/*.pid
    
    echo "✓ All services stopped"
    ;;
    
  restart)
    $0 stop
    sleep 3
    $0 start
    ;;
    
  status)
    echo "=== Service Status ==="
    echo ""
    
    # MongoDB
    if brew services list | grep mongodb-community | grep -q started; then
      echo "✓ MongoDB: Running"
    else
      echo "✗ MongoDB: Stopped"
    fi
    
    # Backend
    if curl -fsS http://localhost:3001/status > /dev/null 2>&1; then
      echo "✓ Backend (3001): Running"
    else
      echo "✗ Backend (3001): Not responding"
    fi
    
    # Panel
    if curl -fsS http://localhost:3002 > /dev/null 2>&1; then
      echo "✓ Panel (3002): Running"
    else
      echo "✗ Panel (3002): Not responding"
    fi
    
    # PWA
    if curl -fsS http://localhost:3000 > /dev/null 2>&1; then
      echo "✓ PWA (3000): Running"
    else
      echo "✗ PWA (3000): Not responding"
    fi
    ;;
    
  logs)
    SERVICE="${2:-all}"
    case "$SERVICE" in
      backend)
        tail -f logs/backend.log
        ;;
      panel)
        tail -f logs/panel.log
        ;;
      pwa)
        tail -f logs/pwa.log
        ;;
      *)
        echo "Showing all logs (Ctrl+C to stop):"
        tail -f logs/*.log
        ;;
    esac
    ;;
    
  *)
    cat <<EOF
Project Aurora - Service Manager

Usage: ./manage.sh [command]

Commands:
  start    - Start all services (MongoDB, Backend, Panel, PWA)
  stop     - Stop all services
  restart  - Restart all services
  status   - Check status of all services
  logs     - View logs (optional: backend, panel, pwa)
  
Examples:
  ./manage.sh start           # Start everything
  ./manage.sh status          # Check what's running
  ./manage.sh logs backend    # View backend logs only
  ./manage.sh stop            # Stop everything

Login credentials:
  Email:    owner@example.com
  Password: changeme123

URLs:
  Panel: http://localhost:3002
  PWA:   http://localhost:3000
  API:   http://localhost:3001

See SETUP_COMPLETE.md for detailed documentation.
EOF
    ;;
esac

