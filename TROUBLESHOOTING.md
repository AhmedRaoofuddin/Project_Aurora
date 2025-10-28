# 🔧 TROUBLESHOOTING BLANK PAGES

## The apps ARE running - here's how to fix blank pages:

### ✅ All Services Confirmed Running:
- Backend: http://localhost:3001/status ✓
- Panel: http://localhost:3002 (HTML loading ✓, JS loading ✓)
- PWA: http://localhost:3000 (HTML loading ✓, JS loading ✓)

---

## 🎯 SOLUTION - Try These Steps:

### 1. **Hard Refresh Your Browser** (Most Common Fix)
```
Chrome/Edge: Cmd+Shift+R (Mac) or Ctrl+Shift+F5 (Windows)
Safari: Cmd+Option+R
Firefox: Cmd+Shift+R
```

### 2. **Clear Browser Cache & Reload**
- Open Developer Tools (F12 or Cmd+Option+I)
- Right-click the refresh button
- Select "Empty Cache and Hard Reload"

### 3. **Check Browser Console for Errors**
- Press F12 to open Developer Tools
- Go to "Console" tab
- Look for RED errors
- Common errors and fixes:

**Error: "Failed to fetch" or "Network Error"**
→ Backend not running. Restart with: `./manage.sh restart`

**Error: "Unexpected token" or "SyntaxError"**
→ JS bundle corrupt. Kill all and restart:
```bash
killall node
./manage.sh start
```

**Error: "CORS policy"**
→ Check backend allows localhost:3000 and localhost:3002

### 4. **Try Incognito/Private Window**
This bypasses all cache and extensions:
- Chrome: Cmd+Shift+N
- Safari: Cmd+Shift+N  
- Firefox: Cmd+Shift+P

### 5. **Check if JavaScript is Enabled**
- Some browser security settings disable JavaScript
- Verify in browser settings

### 6. **Try Different Browser**
- If Chrome shows blank, try Safari or Firefox
- This rules out browser-specific issues

### 7. **Verify Services are Actually Running**
```bash
cd "/Users/pradeepvallat/Desktop/Project Aurora"
./check-all.sh
```

Should show all ✓ RUNNING

### 8. **Check Logs for Compile Errors**
```bash
# Check panel compilation
tail -50 logs/panel.log

# Check PWA compilation  
tail -50 logs/pwa.log

# Look for "Compiled successfully!" at the end
```

### 9. **Complete Restart** (Nuclear Option)
```bash
cd "/Users/pradeepvallat/Desktop/Project Aurora"

# Kill everything
killall node
brew services stop mongodb-community@6.0
sleep 3

# Start fresh
./manage.sh start

# Wait 90 seconds for compilation
sleep 90

# Check status
./check-all.sh
```

### 10. **Test Backend API Directly**
```bash
curl http://localhost:3001/status
```
Should return: `{"status":"online",...}`

If this fails, backend isn't running properly.

---

## 🔍 DIAGNOSTIC COMMANDS

```bash
# Check what's on each port
lsof -i:3000  # PWA
lsof -i:3001  # Backend
lsof -i:3002  # Panel

# Test each service
curl http://localhost:3001/status      # Should return JSON
curl -I http://localhost:3002          # Should return 200 OK
curl -I http://localhost:3000          # Should return 200 OK

# Check processes
ps aux | grep node | grep -E "backend|panel|loyalty-app"

# View all logs
tail -f logs/*.log
```

---

## 🎨 What You SHOULD See:

### Panel (localhost:3002):
- Login form with email/password fields
- "Loyalty App - Control Panel" title
- Sign in button

### PWA (localhost:3000):
- Clean landing page
- Navigation menu
- Option to sign up/register

### If Still Blank:
1. Open browser DevTools (F12)
2. Go to Network tab
3. Refresh page
4. Look for failed requests (red)
5. Share the error messages

---

## 📱 Mobile/Different Computer Access

If testing from phone or another computer:

```bash
# Find your local IP
ifconfig | grep "inet " | grep -v 127.0.0.1

# Access from other devices:
# Replace YOUR_IP with the IP from above
http://YOUR_IP:3002  # Panel
http://YOUR_IP:3000  # PWA
```

Note: Backend CORS needs to allow your IP.

---

## ⚡ Quick Test Script

```bash
cd "/Users/pradeepvallat/Desktop/Project Aurora"

echo "Testing all endpoints..."
echo ""
echo "Backend Status:"
curl -s http://localhost:3001/status | jq .
echo ""
echo "Panel HTML (should show DOCTYPE):"
curl -s http://localhost:3002 | head -5
echo ""
echo "PWA HTML (should show DOCTYPE):"
curl -s http://localhost:3000 | head -5
echo ""
echo "If all above work, the issue is in your BROWSER, not the services!"
```

---

## 🚨 Still Not Working?

Share these outputs:
```bash
./check-all.sh
tail -50 logs/panel.log
tail -50 logs/pwa.log
```

And:
- What browser are you using?
- What do you see in browser console (F12)?
- Any error messages?
