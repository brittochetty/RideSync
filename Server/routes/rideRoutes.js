const crypto = require('crypto');
const express = require('express');
const mongoose = require('mongoose');
const router = express.Router();
const Ride = require('../models/Ride');
const Vehicle = require('../models/Vehicle');
const { protect } = require('../middleware/authMiddleware');

const RIDE_CODE_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/**
 * Generates a unique 6-character alphanumeric ride code (excluding ambiguous 0/O/1/I).
 */
async function generateUniqueRideCode() {
  for (let attempt = 0; attempt < 5; attempt++) {
    const bytes = crypto.randomBytes(6);
    let code = '';
    for (let i = 0; i < 6; i++) {
      code += RIDE_CODE_CHARS[bytes[i] % RIDE_CODE_CHARS.length];
    }
    const exists = await Ride.exists({ rideCode: code });
    if (!exists) return code;
  }
  throw new Error('Failed to generate a unique ride code');
}

/**
 * Resolves a user-owned vehicle by ID for attaching to a convoy rider entry.
 */
async function resolveUserVehicle(vehicleId, userId) {
  if (!vehicleId || !mongoose.isValidObjectId(vehicleId)) {
    return { vehicle: null, vehicleLabel: '' };
  }
  const vehicle = await Vehicle.findOne({ _id: vehicleId, user: userId });
  if (!vehicle) {
    return { vehicle: null, vehicleLabel: '' };
  }
  const plate = vehicle.registrationNumber ? ` (${vehicle.registrationNumber})` : '';
  return {
    vehicle: vehicle._id,
    vehicleLabel: `${vehicle.make} ${vehicle.model}${plate}`
  };
}

// ==========================================
// MODULE 3 & 6: RIDE & CONVOY MANAGEMENT
// ==========================================

// 1. LIST AVAILABLE & USER RIDES
router.get('/', protect, async (req, res) => {
  try {
    const rides = await Ride.find({
      status: { $in: ['waiting', 'active'] }
    })
      .sort({ createdAt: -1 })
      .limit(25);

    res.json(rides);
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 2. CREATE A RIDE (CYCLE, BIKE, CAR)
router.post('/create', protect, async (req, res) => {
  try {
    const { destination, title, mode, vehicleId } = req.body;

    if (!destination || typeof destination !== 'object' || !String(destination.name || '').trim()) {
      return res.status(400).json({ message: 'Destination name is required' });
    }

    const { vehicle, vehicleLabel } = await resolveUserVehicle(vehicleId, req.user._id);

    // Determine mode from request or attached vehicle, defaulting to bike
    const allowedModes = ['cycle', 'bike', 'car'];
    const rawMode = mode ? String(mode).trim().toLowerCase() : 'bike';
    const selectedMode = allowedModes.includes(rawMode) ? rawMode : 'bike';

    // Mode-specific straggler thresholds: Cycle: 1 km | Bike: 5 km | Car: 8 km
    let threshold = 5.0;
    if (selectedMode === 'cycle') threshold = 1.0;
    if (selectedMode === 'car') threshold = 8.0;

    const rideCode = await generateUniqueRideCode();
    const cleanDest = {
      name: String(destination.name).trim(),
      latitude: Number(destination.latitude) || 0,
      longitude: Number(destination.longitude) || 0
    };

    const ride = await Ride.create({
      rideCode,
      title: String(title || '').trim() || `${selectedMode.toUpperCase()} Convoy Tour`,
      createdBy: req.user._id,
      mode: selectedMode,
      stragglerThresholdKm: threshold,
      destination: cleanDest,
      riders: [
        {
          user: req.user._id,
          name: req.user.name,
          role: 'leader',
          vehicle,
          vehicleLabel,
          location: { latitude: 0, longitude: 0 }
        }
      ]
    });

    res.status(201).json({
      message: 'Ride created successfully',
      rideCode: ride.rideCode,
      ride
    });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 3. JOIN A RIDE BY 6-DIGIT CODE
router.post('/join', protect, async (req, res) => {
  try {
    const rawCode = req.body?.rideCode;
    if (!rawCode || !String(rawCode).trim()) {
      return res.status(400).json({ message: '6-digit ride code is required' });
    }

    const code = String(rawCode).trim().toUpperCase();
    const ride = await Ride.findOne({ rideCode: code });
    if (!ride) {
      return res.status(404).json({ message: 'Ride not found. Check your 6-digit code.' });
    }

    if (ride.status === 'completed') {
      return res.status(400).json({ message: 'This convoy has already completed.' });
    }

    const alreadyJoined = ride.riders.find(
      r => r.user && r.user.toString() === req.user._id.toString()
    );
    if (alreadyJoined) {
      return res.json({ message: 'Already in this ride', ride });
    }

    const { vehicle, vehicleLabel } = await resolveUserVehicle(
      req.body?.vehicleId,
      req.user._id
    );

    ride.riders.push({
      user: req.user._id,
      name: req.user.name,
      role: 'member',
      vehicle,
      vehicleLabel,
      location: { latitude: 0, longitude: 0 }
    });

    await ride.save();
    res.json({ message: 'Joined ride successfully', ride });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 4. UPDATE RIDE STATUS (LEADER ONLY: waiting -> active -> completed)
router.patch('/:rideCode/status', protect, async (req, res) => {
  try {
    const { status } = req.body;
    if (!['waiting', 'active', 'completed'].includes(status)) {
      return res.status(400).json({ message: 'Invalid status' });
    }

    const ride = await Ride.findOne({
      rideCode: String(req.params.rideCode).trim().toUpperCase()
    });
    if (!ride) {
      return res.status(404).json({ message: 'Ride not found' });
    }
    if (ride.createdBy.toString() !== req.user._id.toString()) {
      return res.status(403).json({ message: 'Only the convoy leader can update ride status' });
    }

    ride.status = status;
    await ride.save();
    res.json({ message: `Ride marked as ${status}`, ride });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 4B. HTTP FALLBACK: UPDATE RIDER LOCATION (used automatically if WebSocket drops in tunnels)
router.post('/:rideCode/location', protect, async (req, res) => {
  try {
    const rideCode = String(req.params.rideCode).trim().toUpperCase();
    const lat = Number(req.body?.latitude);
    const lng = Number(req.body?.longitude);
    const speed = Number(req.body?.speed) || 0;

    if (Number.isNaN(lat) || Number.isNaN(lng)) {
      return res.status(400).json({ message: 'Valid latitude and longitude required' });
    }

    await Ride.updateOne(
      { rideCode, 'riders.user': req.user._id },
      {
        $set: {
          'riders.$.location.latitude': lat,
          'riders.$.location.longitude': lng,
          'riders.$.speed': speed,
          'riders.$.lastActive': new Date()
        }
      }
    );

    res.json({ ok: true });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 4C. HTTP FALLBACK: FETCH LIVE RIDER POSITIONS (for patchy highway signal)
router.get('/:rideCode/live', protect, async (req, res) => {
  try {
    const rideCode = String(req.params.rideCode).trim().toUpperCase();
    const ride = await Ride.findOne({ rideCode }).select('rideCode status riders');
    if (!ride) {
      return res.status(404).json({ message: 'Ride not found' });
    }

    res.json({
      rideCode: ride.rideCode,
      status: ride.status,
      riders: ride.riders.map((r) => ({
        userId: r.user ? r.user.toString() : '',
        name: r.name || 'Rider',
        role: r.role || 'member',
        latitude: r.location?.latitude || 0,
        longitude: r.location?.longitude || 0,
        speed: r.speed || 0,
        lastActive: r.lastActive
      }))
    });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 5. FAMILY WATCH ROUTE — No auth required (Zero-login guest tracking)
router.get('/watch/:rideCode', async (req, res) => {
  try {
    const ride = await Ride.findOne({
      rideCode: String(req.params.rideCode).trim().toUpperCase()
    }).populate('riders.user', 'name');

    if (!ride) {
      return res.status(404).json({ message: 'Ride not found' });
    }

    res.json({
      rideCode: ride.rideCode,
      title: ride.title,
      mode: ride.mode,
      stragglerThresholdKm: ride.stragglerThresholdKm,
      destination: ride.destination,
      status: ride.status,
      riders: ride.riders.map(r => ({
        name: r.name || r.user?.name || 'Rider',
        role: r.role || 'member',
        vehicleLabel: r.vehicleLabel || '',
        location: r.location,
        speed: r.speed || 0,
        batteryLevel: r.batteryLevel || 100
      }))
    });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 6. GET RIDE DETAILS
router.get('/:rideCode', protect, async (req, res) => {
  try {
    const ride = await Ride.findOne({
      rideCode: String(req.params.rideCode).trim().toUpperCase()
    }).populate('riders.user', 'name email phone bloodGroup');

    if (!ride) {
      return res.status(404).json({ message: 'Ride not found' });
    }

    res.json(ride);
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

module.exports = router;
