const mongoose = require('mongoose');

const rideSchema = new mongoose.Schema({
  rideCode: {
    type: String,
    required: true,
    unique: true
  },
  title: {
    type: String,
    default: 'Convoy Tour'
  },
  createdBy: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },
  // Module 3: Mode Selection (Cycles, Bikes, Cars)
  mode: {
    type: String,
    enum: ['cycle', 'bike', 'car'],
    default: 'bike'
  },
  // Dynamic threshold for straggler separation warning (in kilometers)
  // Cycle: 1.0 km | Bike: 5.0 km | Car: 8.0 km
  stragglerThresholdKm: {
    type: Number,
    default: 5.0
  },
  riders: [{
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User'
    },
    name: String,
    role: {
      type: String,
      enum: ['leader', 'sweeper', 'member'],
      default: 'member'
    },
    vehicle: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vehicle'
    },
    vehicleLabel: {
      type: String,
      default: ''
    },
    location: {
      latitude: Number,
      longitude: Number
    },
    speed: {
      type: Number,
      default: 0 // Speed in km/h
    },
    batteryLevel: {
      type: Number,
      default: 100 // Battery percentage
    },
    lastActive: {
      type: Date,
      default: Date.now
    }
  }],
  destination: {
    name: String,
    latitude: Number,
    longitude: Number
  },
  // Module 3: Embedded In-App Navigation Route Cache
  route: {
    totalDistanceKm: Number,
    estimatedDurationMinutes: Number,
    turnInstructions: [{
      instruction: String,
      distanceMeters: Number,
      point: {
        latitude: Number,
        longitude: Number
      }
    }]
  },
  status: {
    type: String,
    enum: ['waiting', 'active', 'completed'],
    default: 'waiting'
  },
  createdAt: {
    type: Date,
    default: Date.now
  }
});

module.exports = mongoose.model('Ride', rideSchema);
