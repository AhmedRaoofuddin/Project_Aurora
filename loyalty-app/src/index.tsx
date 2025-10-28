import React from 'react'
import ReactDOM from 'react-dom'
import './index.css'
import App from './App'
import * as serviceWorker from './serviceWorker'
import { startSubscribeTask } from "./modules/pushNotifications"

ReactDOM.render(
  <React.StrictMode>
    <App/>
  </React.StrictMode>,
  document.getElementById('root')
)

// Unregister service worker in development to avoid stale cache issues
if (process.env.NODE_ENV === 'development') {
  serviceWorker.unregister()
  console.log('[DEV] Service Worker unregistered. API URL:', process.env.REACT_APP_API_URL)
} else {
  serviceWorker.register()
}
startSubscribeTask()
