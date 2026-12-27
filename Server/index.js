const express = require('express');
const http = require('http');
const { WebSocketServer, WebSocket } = require('ws');
const cors = require('cors');
require('dotenv').config();

const connectDB = require('./config/db');
const Ride = require('./models/Ride');
const authRoutes = require('./routes/authRoutes');
const rideRoutes = require('./routes/rideRoutes');
const assistRoutes = require('./routes/assistRoutes');
const vehicleRoutes = require('./routes/vehicleRoutes');
const mapRoutes = require('./routes/mapRoutes');

const app = express();
const server = http.createServer(app);

// Connect to database
connectDB();

// Middleware
app.use(cors());
app.use(express.json());

// Routes
app.use('/api/auth', authRoutes);
app.use('/api/rides', rideRoutes);
app.use('/api/assist', assistRoutes);
app.use('/api/vehicles', vehicleRoutes);
app.use('/api/maps', mapRoutes);

// Native WebSocket Server (Lighter & more resilient than Socket.IO on mobile/Render)
const wss = new WebSocketServer({ server, path: '/ws' });
const rooms = new Map(); // rideCode -> Set<WebSocket>
const lastPersistedAt = new Map();

function broadcastToRoom(rideCode, messageObj, excludeWs = null) {
  const room = rooms.get(rideCode);
  if (!room) return;
  const serialized = JSON.stringify(messageObj);
  for (const client of room) {
    if (client !== excludeWs && client.readyState === WebSocket.OPEN) {
      client.send(serialized);
    }
  }
}

function broadcastRoomCount(rideCode) {
  const count = rooms.get(rideCode)?.size || 0;
  broadcastToRoom(rideCode, { type: 'rider-count-update', count });
}

wss.on('connection', (ws) => {
  ws.isAlive = true;
  ws.rideCode = null;

  ws.on('pong', () => {
    ws.isAlive = true;
  });

  ws.on('message', async (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch (_) {
      return;
    }

    const type = msg?.type;
    if (type === 'ping') {
      if (ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify({ type: 'pong' }));
      }
      return;
    }

    if (type === 'join-ride' && msg.rideCode) {
      const code = String(msg.rideCode).trim().toUpperCase();
      if (ws.rideCode && rooms.has(ws.rideCode)) {
        rooms.get(ws.rideCode).delete(ws);
        broadcastRoomCount(ws.rideCode);
      }
      ws.rideCode = code;
      if (!rooms.has(code)) rooms.set(code, new Set());
      rooms.get(code).add(ws);
      broadcastRoomCount(code);
      return;
    }

    if (type === 'send-location' && msg.rideCode) {
      const rideCode = String(msg.rideCode).trim().toUpperCase();
      const lat = Number(msg.latitude);
      const lng = Number(msg.longitude);
      if (Number.isNaN(lat) || Number.isNaN(lng)) return;

      const payload = {
        type: 'receive-location',
        rideCode,
        userId: String(msg.userId || ''),
        name: String(msg.name || 'Rider'),
        role: String(msg.role || 'member'),
        latitude: lat,
        longitude: lng,
        speed: Number(msg.speed) || 0,
        updatedAt: Date.now()
      };

      broadcastToRoom(rideCode, payload, ws);

      // Throttled MongoDB persistence (every 10s) for Family Watch & HTTP fallback
      if (msg.userId) {
        const key = `${rideCode}:${msg.userId}`;
        const now = Date.now();
        if (now - (lastPersistedAt.get(key) || 0) >= 10000) {
          lastPersistedAt.set(key, now);
          try {
            await Ride.updateOne(
              { rideCode, 'riders.user': msg.userId },
              {
                $set: {
                  'riders.$.location.latitude': lat,
                  'riders.$.location.longitude': lng,
                  'riders.$.speed': payload.speed,
                  'riders.$.lastActive': new Date()
                }
              }
            );
          } catch (_) {
            // Non-fatal
          }
        }
      }
      return;
    }

    if (type === 'send-reaction' && msg.rideCode && msg.reaction) {
      const rideCode = String(msg.rideCode).trim().toUpperCase();
      broadcastToRoom(rideCode, {
        type: 'receive-reaction',
        rideCode,
        userId: String(msg.userId || ''),
        name: String(msg.name || 'Rider'),
        reaction: String(msg.reaction),
        timestamp: Date.now()
      });
    }
  });

  ws.on('close', () => {
    if (ws.rideCode && rooms.has(ws.rideCode)) {
      const room = rooms.get(ws.rideCode);
      room.delete(ws);
      if (room.size === 0) {
        rooms.delete(ws.rideCode);
      } else {
        broadcastRoomCount(ws.rideCode);
      }
    }
  });
});

// 25s server heartbeat to clean up dead mobile connections
const heartbeatInterval = setInterval(() => {
  for (const ws of wss.clients) {
    if (ws.isAlive === false) {
      ws.terminate();
      continue;
    }
    ws.isAlive = false;
    ws.ping();
  }
}, 25000);

wss.on('close', () => clearInterval(heartbeatInterval));

app.get('/', (req, res) => {
  res.send('RideSync Enterprise Backend is running!');
});

const PORT = process.env.PORT || 5000;
server.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
